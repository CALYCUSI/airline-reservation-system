# airline-reservation-system
# SkyFly Airlines — Web Reservation System

# What this app does
SkyFly is a full flight reservation web application built with 
Python Flask and MySQL. Users can register, log in, search 
flights by route and date, choose a travel class, pick a seat, 
add baggage, and confirm a booking. A boarding pass style 
ticket is generated after every booking.

# Technologies used
- Python 3.8 / Flask — backend and routing
- MySQL — database for users, flights, bookings, payments
- HTML, CSS, JavaScript — frontend (no frameworks)
- Werkzeug — password hashing

# How to install and run

1. Install Python 3.8 or higher
2. Install the required packages:
   pip install flask mysql-connector-python werkzeug
3. Open MySQL Workbench and run these SQL files in order:
   - fix_tables.sql
   - fix_all.sql
4. Start the app:
   flask --app app run
5. Open your browser at:
   http://127.0.0.1:5000

# Test login credentials
Email: lukas.meyer@gmail.com
Password: pass1

# Features
- User registration and login with hashed passwords
- Flight search by origin, destination and date
- Seat map with class zones (First rows 1-2, Business 3-5, Economy 6-15)
- Weekend surcharge pricing (+€20 on Fri/Sat/Sun)
- Multi-passenger booking support
- Overnight flight detection (correct next-day arrival date)
- Boarding pass style ticket with barcode
- All routes page with region filters
