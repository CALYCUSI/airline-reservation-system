from flask import Flask, render_template, request, redirect, url_for, session, flash
import mysql.connector
from werkzeug.security import check_password_hash, generate_password_hash
from datetime import datetime, timedelta
import random

app = Flask(__name__)
app.secret_key = 'secret123'

db_config = {
    'host': 'localhost',
    'user': 'root',
    'password': '12345',
    'database': 'AirlineReservation_01'
}

def get_connection():
    return mysql.connector.connect(**db_config)


# takes whatever mysql gives back for a time column and returns just HH:MM
def get_time_string(value):
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.strftime('%H:%M')
    if isinstance(value, timedelta):
        total_seconds = int(value.total_seconds())
        hours = (total_seconds // 3600) % 24
        minutes = (total_seconds % 3600) // 60
        return f'{hours:02d}:{minutes:02d}'
    if isinstance(value, str):
        try:
            return datetime.strptime(value, '%Y-%m-%d %H:%M:%S').strftime('%H:%M')
        except ValueError:
            pass
        try:
            return datetime.strptime(value, '%H:%M:%S').strftime('%H:%M')
        except ValueError:
            return value
    return str(value)


# combines a date string like 2026-06-15 with a time like 08:30 into 15 Jun 2026  08:30
def format_display_datetime(date_str, time_str):
    if not date_str or not time_str:
        return ((date_str or '') + ' ' + (time_str or '')).strip()
    try:
        d = datetime.strptime(date_str, '%Y-%m-%d')
        return d.strftime('%d %b %Y') + '  ' + time_str
    except ValueError:
        return date_str + '  ' + time_str


# works out the arrival date - if arrival time is earlier than departure time
# the flight lands the next day, so we add one day to the date
def get_arrival_date(user_date, dep_time_str, arr_time_str):
    if not user_date or not dep_time_str or not arr_time_str:
        return user_date
    try:
        dep_h, dep_m = int(dep_time_str[:2]), int(dep_time_str[3:5])
        arr_h, arr_m = int(arr_time_str[:2]), int(arr_time_str[3:5])
        dep_mins = dep_h * 60 + dep_m
        arr_mins = arr_h * 60 + arr_m
        # if arrival is earlier in the day than departure, the plane lands next day
        if arr_mins <= dep_mins:
            d = datetime.strptime(user_date, '%Y-%m-%d')
            next_day = d + timedelta(days=1)
            return next_day.strftime('%Y-%m-%d')
    except Exception:
        pass
    return user_date


# goes through a list of flight rows and replaces the raw db datetimes
# with nice formatted strings. if the user has already chosen a date,
# that date is used instead of whatever is stored in the db.
# overnight flights automatically get arrival date set to the next day.
def apply_display_times(flight_list, user_date=''):
    formatted = []
    for row in flight_list:
        row = dict(row)
        dep = get_time_string(row.get('departure_time'))
        arr = get_time_string(row.get('arrival_time'))
        if user_date:
            row['departure_time'] = format_display_datetime(user_date, dep)
            # work out if the arrival is next day
            arr_date = get_arrival_date(user_date, dep, arr)
            row['arrival_time'] = format_display_datetime(arr_date, arr)
        else:
            row['departure_time'] = dep or '--'
            row['arrival_time'] = arr or '--'
        formatted.append(row)
    return formatted


# converts a string to int safely, returns None if it is empty or invalid
def safe_int(value):
    if value is None:
        return None
    value = str(value).strip()
    if value == '':
        return None
    try:
        return int(value)
    except (ValueError, TypeError):
        return None


# works out the final price per person based on class, baggage, seat and day of week
def work_out_price(base, travel_class, baggage_option, seat_upgrade, departure_date):
    price = float(base)

    if travel_class == 'Business':
        price = price * 1.5
    elif travel_class == 'First':
        price = price * 2.0

    baggage_cost = safe_int(baggage_option)
    if baggage_cost:
        price = price + baggage_cost

    try:
        price = price + float(seat_upgrade)
    except (ValueError, TypeError):
        pass

    # add £20 surcharge if the departure falls on a friday, saturday or sunday
    if departure_date:
        try:
            d = datetime.strptime(departure_date, '%Y-%m-%d')
            if d.weekday() in [4, 5, 6]:
                price = price + 20
        except ValueError:
            pass

    return round(price, 2)


# this is the base query we use every time we need flight data
FLIGHT_QUERY = """
    SELECT
        f.flight_id,
        f.price,
        f.departure_time,
        f.arrival_time,
        a.airline_name,
        ap1.city AS origin,
        ap1.airport_name AS origin_airport,
        ap2.city AS destination,
        ap2.airport_name AS destination_airport
    FROM Flights f
    JOIN Airlines a ON f.airline_id = a.airline_id
    JOIN Airports ap1 ON f.departure_airport = ap1.airport_id
    JOIN Airports ap2 ON f.arrival_airport = ap2.airport_id
"""


@app.route('/')
def home():
    return redirect(url_for('login'))


@app.route('/login', methods=['GET', 'POST'])
def login():
    if request.method == 'POST':
        email = request.form['email'].strip().lower()
        password = request.form['password'].strip()

        conn = get_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM Users WHERE LOWER(email) = %s", (email,))
        user = cursor.fetchone()
        cursor.close()
        conn.close()

        if user:
            stored = user['password']
            # check if password is hashed or plain text (plain text for the demo users)
            if stored.startswith('pbkdf2:') or stored.startswith('scrypt:'):
                password_matches = check_password_hash(stored, password)
            else:
                password_matches = (stored == password)

            if password_matches:
                session['user_id'] = user['user_id']
                session['user_name'] = user['first_name']
                return redirect(url_for('booking'))

        flash('Incorrect email or password. Please try again.')
        return redirect(url_for('login'))

    return render_template('login.html')


@app.route('/register', methods=['GET', 'POST'])
def register():
    if request.method == 'POST':
        try:
            conn = get_connection()
            cursor = conn.cursor()
            cursor.execute("""
                INSERT INTO Users (first_name, last_name, email, phone_number, address, password)
                VALUES (%s, %s, %s, %s, %s, %s)
            """, (
                request.form['first_name'],
                request.form['last_name'],
                request.form['email'],
                request.form['phone_number'],
                request.form['address'],
                generate_password_hash(request.form['password'])
            ))
            conn.commit()
            cursor.close()
            conn.close()
            flash('Account created successfully. You can now log in.')
            return redirect(url_for('login'))
        except Exception:
            flash('That email address is already registered. Try logging in.')
            return redirect(url_for('register'))

    return render_template('register.html')


@app.route('/booking', methods=['GET', 'POST'])
def booking():
    if 'user_id' not in session:
        return redirect(url_for('login'))

    conn = get_connection()
    cursor = conn.cursor(dictionary=True)

    # load all flights to populate the route table at the bottom of the page
    cursor.execute(FLIGHT_QUERY + " ORDER BY ap1.city, ap2.city, f.price ASC")
    all_routes = apply_display_times(cursor.fetchall(), user_date='')

    origin_cities = sorted(set(r['origin'] for r in all_routes))

    # build a lookup dict so the JS knows which destinations belong to each origin
    destinations_by_origin = {}
    for route in all_routes:
        origin = route['origin']
        dest = route['destination']
        if origin not in destinations_by_origin:
            destinations_by_origin[origin] = []
        if dest not in destinations_by_origin[origin]:
            destinations_by_origin[origin].append(dest)

    all_dest_cities = sorted(set(r['destination'] for r in all_routes))

    # default empty values
    found_flights = []
    chosen_origin = ''
    chosen_dest = ''
    chosen_date = ''
    chosen_return = ''

    if request.method == 'POST':
        chosen_origin = request.form.get('origin', '')
        chosen_dest = request.form.get('destination', '')
        chosen_date = request.form.get('departure_date', '')
        chosen_return = request.form.get('return_date', '')

        if chosen_origin and chosen_dest:
            cursor.execute(
                FLIGHT_QUERY + " WHERE ap1.city = %s AND ap2.city = %s ORDER BY f.price ASC",
                (chosen_origin, chosen_dest)
            )
            found_flights = apply_display_times(cursor.fetchall(), user_date=chosen_date)

    cursor.close()
    conn.close()

    return render_template('booking.html',
        all_routes=all_routes,
        origin_cities=origin_cities,
        all_dest_cities=all_dest_cities,
        dest_map=destinations_by_origin,
        flights=found_flights,
        selected_origin=chosen_origin,
        selected_destination=chosen_dest,
        selected_date=chosen_date,
        selected_return_date=chosen_return
    )


@app.route('/confirm_booking', methods=['POST'])
def confirm_booking():
    if 'user_id' not in session:
        return redirect(url_for('login'))

    conn = get_connection()
    cursor = conn.cursor(dictionary=True)

    user_id = session['user_id']
    flight_id = request.form['flight_id']
    travel_class = request.form.get('travel_class', 'Economy')
    payment_method = request.form.get('payment_method', 'Credit Card')
    seat_number = request.form.get('seat_number', '').strip()
    seat_upgrade_cost = request.form.get('seat_surcharge', '0')
    baggage = request.form.get('baggage', '0')
    meal = request.form.get('meal', 'Standard')
    departure_date = request.form.get('departure_date', '').strip()
    return_date = request.form.get('return_date', '').strip() or None
    num_passengers = safe_int(request.form.get('num_passengers', '1')) or 1

    # collect each passenger's details from the form fields
    passenger_list = []
    for i in range(1, num_passengers + 1):
        name = request.form.get(f'pax_name_{i}', '').strip()
        age = safe_int(request.form.get(f'pax_age_{i}', ''))
        if not name:
            name = session.get('user_name', 'Passenger')
        passenger_list.append({'name': name, 'age': age})

    if not passenger_list:
        passenger_list = [{'name': session.get('user_name', 'Passenger'), 'age': None}]

    lead = passenger_list[0]

    # if the user did not pick a seat manually, assign one in the right zone
    # also set the correct seat surcharge that goes with that class
    if not seat_number:
        col = random.choice(['A', 'B', 'C', 'D', 'E', 'F'])
        if travel_class == 'First':
            seat_number = str(random.randint(1, 2)) + col
            if float(seat_upgrade_cost) == 0:
                seat_upgrade_cost = '80'
        elif travel_class == 'Business':
            seat_number = str(random.randint(3, 5)) + col
            if float(seat_upgrade_cost) == 0:
                seat_upgrade_cost = '40'
        else:
            seat_number = str(random.randint(6, 15)) + col
            seat_upgrade_cost = '0'

    # pull base price from db and calculate what the user actually owes
    cursor.execute("SELECT price FROM Flights WHERE flight_id = %s", (flight_id,))
    base_price = float(cursor.fetchone()['price'])
    price_per_person = work_out_price(base_price, travel_class, baggage, seat_upgrade_cost, departure_date)
    total_charge = round(price_per_person * len(passenger_list), 2)

    # paypal stays as pending until confirmed, card payments are instant
    if payment_method == 'PayPal':
        pay_status = 'Pending'
        book_status = 'Pending'
    else:
        pay_status = 'Completed'
        book_status = 'Confirmed'

    # store the user's chosen departure date as the official booking date
    booking_date = departure_date if departure_date else None

    cursor.execute("""
        INSERT INTO Bookings
            (user_id, flight_id, booking_date, return_date, seat_number, status,
             passenger_name, passenger_age, travel_class, baggage, meal)
        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
    """, (
        user_id, flight_id, booking_date, return_date,
        seat_number, book_status,
        lead['name'], lead['age'],
        travel_class, baggage, meal
    ))
    conn.commit()
    booking_id = cursor.lastrowid

    # save all passengers to the passengers table
    for passenger in passenger_list:
        cursor.execute(
            "INSERT INTO Passengers (booking_id, name, age) VALUES (%s, %s, %s)",
            (booking_id, passenger['name'], passenger['age'])
        )

    cursor.execute("""
        INSERT INTO Payments (booking_id, payment_date, amount, payment_method, payment_status)
        VALUES (%s, CURDATE(), %s, %s, %s)
    """, (booking_id, total_charge, payment_method, pay_status))

    conn.commit()
    cursor.close()
    conn.close()

    return redirect(url_for('ticket', booking_id=booking_id))


@app.route('/reservations')
def reservations():
    if 'user_id' not in session:
        return redirect(url_for('login'))

    conn = get_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute("""
        SELECT
            b.booking_id, b.booking_date, b.return_date, b.seat_number,
            b.status, b.passenger_name, b.travel_class, b.baggage, b.meal,
            f.flight_id, f.departure_time,
            a.airline_name,
            ap1.city AS origin,
            ap2.city AS destination,
            p.amount, p.payment_status, p.payment_method
        FROM Bookings b
        JOIN Flights f ON b.flight_id = f.flight_id
        JOIN Airlines a ON f.airline_id = a.airline_id
        JOIN Airports ap1 ON f.departure_airport = ap1.airport_id
        JOIN Airports ap2 ON f.arrival_airport = ap2.airport_id
        LEFT JOIN Payments p ON b.booking_id = p.booking_id
        WHERE b.user_id = %s
        ORDER BY b.booking_id DESC
    """, (session['user_id'],))

    bookings = cursor.fetchall()
    cursor.close()
    conn.close()

    # replace raw flight time with user's chosen date + departure time
    for booking in bookings:
        time_only = get_time_string(booking.get('departure_time'))
        travel_date = booking.get('booking_date')
        if travel_date:
            date_str = travel_date.strftime('%Y-%m-%d') if hasattr(travel_date, 'strftime') else str(travel_date)
            booking['departure_time'] = format_display_datetime(date_str, time_only)
        else:
            booking['departure_time'] = time_only or '--'

    return render_template('reservations.html', bookings=bookings)


@app.route('/ticket/<int:booking_id>')
def ticket(booking_id):
    if 'user_id' not in session:
        return redirect(url_for('login'))

    conn = get_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute("""
        SELECT
            b.*,
            f.departure_time AS raw_dep_time,
            f.arrival_time AS raw_arr_time,
            f.price,
            a.airline_name,
            ap1.city AS origin,
            ap1.airport_name AS origin_airport,
            ap2.city AS destination,
            ap2.airport_name AS destination_airport
        FROM Bookings b
        JOIN Flights f ON b.flight_id = f.flight_id
        JOIN Airlines a ON f.airline_id = a.airline_id
        JOIN Airports ap1 ON f.departure_airport = ap1.airport_id
        JOIN Airports ap2 ON f.arrival_airport = ap2.airport_id
        WHERE b.booking_id = %s
    """, (booking_id,))

    booking = cursor.fetchone()

    if booking:
        dep_time = get_time_string(booking.get('raw_dep_time'))
        arr_time = get_time_string(booking.get('raw_arr_time'))
        travel_date = booking.get('booking_date')

        if travel_date:
            date_str = travel_date.strftime('%Y-%m-%d') if hasattr(travel_date, 'strftime') else str(travel_date)
            arr_date_str = get_arrival_date(date_str, dep_time, arr_time)
            booking['departure_time'] = format_display_datetime(date_str, dep_time)
            booking['arrival_time'] = format_display_datetime(arr_date_str, arr_time)
            booking['booking_date_display'] = travel_date.strftime('%d %b %Y') if hasattr(travel_date, 'strftime') else str(travel_date)
        else:
            booking['departure_time'] = dep_time or '--'
            booking['arrival_time'] = arr_time or '--'
            booking['booking_date_display'] = '--'

    cursor.execute(
        "SELECT * FROM Passengers WHERE booking_id = %s ORDER BY passenger_id",
        (booking_id,)
    )
    passengers = cursor.fetchall()

    cursor.execute("SELECT * FROM Payments WHERE booking_id = %s", (booking_id,))
    payment = cursor.fetchone()

    cursor.close()
    conn.close()

    return render_template('ticket.html', booking=booking, passengers=passengers, payment=payment)


@app.route('/routes')
def routes():
    if 'user_id' not in session:
        return redirect(url_for('login'))

    conn = get_connection()
    cursor = conn.cursor(dictionary=True)

    cursor.execute(FLIGHT_QUERY + " ORDER BY ap1.city, ap2.city, f.price ASC")
    all_flights = apply_display_times(cursor.fetchall(), user_date='')

    cursor.execute("SELECT DISTINCT airline_name FROM Airlines ORDER BY airline_name")
    airlines = cursor.fetchall()

    cursor.execute("SELECT DISTINCT city, airport_name FROM Airports ORDER BY city")
    airports = cursor.fetchall()

    cursor.close()
    conn.close()

    city_regions = {
        'Frankfurt': 'Europe', 'Munich': 'Europe', 'Berlin': 'Europe',
        'Hamburg': 'Europe', 'Cologne': 'Europe', 'Paris': 'Europe',
        'London': 'Europe', 'Amsterdam': 'Europe',
        'Dubai': 'Middle East', 'Doha': 'Middle East', 'Istanbul': 'Middle East',
        'Delhi': 'Asia', 'Mumbai': 'Asia', 'Singapore': 'Asia',
        'Tokyo': 'Asia', 'Osaka': 'Asia',
        'New York': 'Americas', 'Los Angeles': 'Americas',
        'Toronto': 'Americas', 'Chicago': 'Americas'
    }

    prices = [float(f['price']) for f in all_flights]
    for f in all_flights:
        f['region'] = city_regions.get(f['destination'], 'Other')
        f['origin_region'] = city_regions.get(f['origin'], 'Other')

    return render_template('routes.html',
        routes=all_flights,
        airlines=airlines,
        airports=airports,
        min_price=int(min(prices)) if prices else 0
    )


@app.route('/forgot_password', methods=['GET', 'POST'])
def forgot_password():
    if request.method == 'POST':
        flash('If that email exists in our system, a reset link has been sent.')
        return redirect(url_for('login'))
    return render_template('forgot_password.html')


@app.route('/logout')
def logout():
    session.clear()
    return redirect(url_for('login'))


if __name__ == '__main__':
    app.run(debug=True)