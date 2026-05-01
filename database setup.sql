-- ============================================================
-- SkyFly Airlines - Complete Database Setup
-- Author: Sona Mariyam
-- Course: DLBCSPJWD01 - Project Java and Web Development
-- Run this entire file ONCE in MySQL Workbench
-- ============================================================

CREATE DATABASE IF NOT EXISTS AirlineReservation_01;
USE AirlineReservation_01;

-- drop everything first so we always start fresh
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS Passengers;
DROP TABLE IF EXISTS Payments;
DROP TABLE IF EXISTS Bookings;
DROP TABLE IF EXISTS Flights;
DROP TABLE IF EXISTS Airlines;
DROP TABLE IF EXISTS Airports;
DROP TABLE IF EXISTS Users;
SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================
-- USERS
-- ============================================================
CREATE TABLE Users (
    user_id      INT AUTO_INCREMENT PRIMARY KEY,
    first_name   VARCHAR(100),
    last_name    VARCHAR(100),
    email        VARCHAR(100) UNIQUE,
    phone_number VARCHAR(20),
    address      TEXT,
    password     VARCHAR(255)
);

-- ============================================================
-- AIRLINES
-- ============================================================
CREATE TABLE Airlines (
    airline_id   INT AUTO_INCREMENT PRIMARY KEY,
    airline_name VARCHAR(100),
    country      VARCHAR(100)
);

-- ============================================================
-- AIRPORTS
-- ============================================================
CREATE TABLE Airports (
    airport_id   INT AUTO_INCREMENT PRIMARY KEY,
    airport_name VARCHAR(100),
    city         VARCHAR(100),
    country      VARCHAR(100)
);

-- ============================================================
-- FLIGHTS
-- ============================================================
CREATE TABLE Flights (
    flight_id         INT AUTO_INCREMENT PRIMARY KEY,
    airline_id        INT,
    departure_airport INT,
    arrival_airport   INT,
    departure_time    DATETIME,
    arrival_time      DATETIME,
    price             DECIMAL(10, 2),
    FOREIGN KEY (airline_id)        REFERENCES Airlines(airline_id),
    FOREIGN KEY (departure_airport) REFERENCES Airports(airport_id),
    FOREIGN KEY (arrival_airport)   REFERENCES Airports(airport_id)
);

-- ============================================================
-- BOOKINGS
-- extra columns added: return_date, passenger_name,
-- passenger_age, travel_class, baggage, meal
-- these are all needed by the Flask app
-- ============================================================
CREATE TABLE Bookings (
    booking_id     INT AUTO_INCREMENT PRIMARY KEY,
    user_id        INT,
    flight_id      INT,
    booking_date   DATE,
    return_date    DATE,
    seat_number    VARCHAR(10),
    status         ENUM('Pending', 'Confirmed', 'Cancelled') DEFAULT 'Pending',
    passenger_name VARCHAR(150),
    passenger_age  INT,
    travel_class   VARCHAR(20) DEFAULT 'Economy',
    baggage        VARCHAR(20) DEFAULT '0',
    meal           VARCHAR(30) DEFAULT 'Standard',
    FOREIGN KEY (user_id)   REFERENCES Users(user_id),
    FOREIGN KEY (flight_id) REFERENCES Flights(flight_id)
);

-- ============================================================
-- PAYMENTS
-- ============================================================
CREATE TABLE Payments (
    payment_id     INT AUTO_INCREMENT PRIMARY KEY,
    booking_id     INT,
    payment_date   DATE,
    amount         DECIMAL(10, 2),
    payment_method ENUM('Credit Card', 'PayPal', 'Debit Card') DEFAULT 'Credit Card',
    payment_status ENUM('Pending', 'Completed')                DEFAULT 'Pending',
    FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id)
);

-- ============================================================
-- PASSENGERS
-- stores each passenger separately linked to a booking
-- age column added for the boarding pass display
-- ============================================================
CREATE TABLE Passengers (
    passenger_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id   INT NOT NULL,
    name         VARCHAR(150),
    age          INT,
    FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id) ON DELETE CASCADE
);

-- ============================================================
-- INSERT AIRLINES (same 20 from your original file)
-- ============================================================
INSERT INTO Airlines (airline_name, country) VALUES
('Lufthansa',          'Germany'),
('Emirates',           'UAE'),
('Qatar Airways',      'Qatar'),
('Air France',         'France'),
('KLM',                'Netherlands'),
('British Airways',    'UK'),
('Turkish Airlines',   'Turkey'),
('Singapore Airlines', 'Singapore'),
('Delta Airlines',     'USA'),
('United Airlines',    'USA'),
('Ryanair',            'Ireland'),
('EasyJet',            'UK'),
('Air Canada',         'Canada'),
('Etihad Airways',     'UAE'),
('IndiGo',             'India'),
('SpiceJet',           'India'),
('ANA',                'Japan'),
('JAL',                'Japan'),
('Southwest',          'USA'),
('JetBlue',            'USA');

-- ============================================================
-- INSERT AIRPORTS (same 20 from your original file)
-- ============================================================
INSERT INTO Airports (airport_name, city, country) VALUES
('Frankfurt Airport',   'Frankfurt',   'Germany'),      -- id 1
('Munich Airport',      'Munich',      'Germany'),      -- id 2
('Berlin Airport',      'Berlin',      'Germany'),      -- id 3
('Hamburg Airport',     'Hamburg',     'Germany'),      -- id 4
('Cologne Airport',     'Cologne',     'Germany'),      -- id 5
('Dubai Airport',       'Dubai',       'UAE'),          -- id 6
('Doha Airport',        'Doha',        'Qatar'),        -- id 7
('Paris Airport',       'Paris',       'France'),       -- id 8
('London Heathrow',     'London',      'UK'),           -- id 9
('Amsterdam Airport',   'Amsterdam',   'Netherlands'),  -- id 10
('Istanbul Airport',    'Istanbul',    'Turkey'),       -- id 11
('Singapore Airport',   'Singapore',   'Singapore'),   -- id 12
('New York JFK',        'New York',    'USA'),          -- id 13
('Los Angeles Airport', 'Los Angeles', 'USA'),          -- id 14
('Toronto Airport',     'Toronto',     'Canada'),       -- id 15
('Delhi Airport',       'Delhi',       'India'),        -- id 16
('Mumbai Airport',      'Mumbai',      'India'),        -- id 17
('Tokyo Airport',       'Tokyo',       'Japan'),        -- id 18
('Osaka Airport',       'Osaka',       'Japan'),        -- id 19
('Chicago Airport',     'Chicago',     'USA');          -- id 20

-- ============================================================
-- INSERT FLIGHTS
-- original 20 flights kept exactly as you had them
-- then extra flights added so popular routes show
-- multiple airlines when searched
-- ============================================================

-- your original 20 flights
INSERT INTO Flights (airline_id, departure_airport, arrival_airport, departure_time, arrival_time, price) VALUES
(1,  1,  6,  '2026-10-01 10:00:00', '2026-10-01 18:00:00', 500.00),
(2,  6,  2,  '2026-10-02 09:00:00', '2026-10-02 15:00:00', 450.00),
(3,  7,  3,  '2026-10-03 11:00:00', '2026-10-03 17:00:00', 600.00),
(4,  8,  4,  '2026-10-04 08:30:00', '2026-10-04 12:30:00', 300.00),
(5,  10, 5,  '2026-10-05 07:00:00', '2026-10-05 11:00:00', 350.00),
(6,  9,  1,  '2026-10-06 14:00:00', '2026-10-06 18:00:00', 400.00),
(7,  11, 2,  '2026-10-07 16:00:00', '2026-10-07 20:00:00', 420.00),
(8,  12, 3,  '2026-10-08 18:00:00', '2026-10-09 02:00:00', 700.00),
(9,  13, 4,  '2026-10-09 12:00:00', '2026-10-09 20:00:00', 650.00),
(10, 14, 5,  '2026-10-10 13:00:00', '2026-10-10 21:00:00', 620.00),
(11, 15, 1,  '2026-10-11 06:00:00', '2026-10-11 14:00:00', 480.00),
(12, 3,  6,  '2026-10-12 10:00:00', '2026-10-12 18:00:00', 510.00),
(13, 4,  7,  '2026-10-13 09:00:00', '2026-10-13 15:00:00', 530.00),
(14, 5,  8,  '2026-10-14 11:00:00', '2026-10-14 17:00:00', 550.00),
(15, 16, 9,  '2026-10-15 08:30:00', '2026-10-15 12:30:00', 390.00),
(16, 17, 10, '2026-10-16 07:00:00', '2026-10-16 11:00:00', 370.00),
(17, 18, 11, '2026-10-17 14:00:00', '2026-10-17 18:00:00', 610.00),
(18, 19, 12, '2026-10-18 16:00:00', '2026-10-18 20:00:00', 630.00),
(19, 20, 13, '2026-10-19 18:00:00', '2026-10-20 02:00:00', 720.00),
(20, 1,  14, '2026-10-20 12:00:00', '2026-10-20 20:00:00', 680.00);

-- extra flights added so search results show multiple airlines
-- Frankfurt (1) to Dubai (6) -- 2 more airlines
INSERT INTO Flights (airline_id, departure_airport, arrival_airport, departure_time, arrival_time, price) VALUES
(2,  1, 6, '2026-10-01 13:30:00', '2026-10-01 21:45:00', 420.00),
(7,  1, 6, '2026-10-01 22:00:00', '2026-10-02 06:05:00', 380.00);

-- Dubai (6) to Munich (2) -- 1 more airline
INSERT INTO Flights (airline_id, departure_airport, arrival_airport, departure_time, arrival_time, price) VALUES
(1,  6, 2, '2026-10-02 16:00:00', '2026-10-02 22:00:00', 360.00);

-- Berlin (3) to Dubai (6) -- 2 more airlines
INSERT INTO Flights (airline_id, departure_airport, arrival_airport, departure_time, arrival_time, price) VALUES
(2,  3, 6, '2026-10-12 07:00:00', '2026-10-12 13:20:00', 480.00),
(7,  3, 6, '2026-10-12 18:00:00', '2026-10-13 00:15:00', 440.00);

-- London (9) to Frankfurt (1) -- 1 more airline (budget option)
INSERT INTO Flights (airline_id, departure_airport, arrival_airport, departure_time, arrival_time, price) VALUES
(11, 9, 1, '2026-10-06 18:30:00', '2026-10-06 20:45:00', 180.00);

-- Paris (8) to Hamburg (4) -- 1 more airline (budget option)
INSERT INTO Flights (airline_id, departure_airport, arrival_airport, departure_time, arrival_time, price) VALUES
(11, 8, 4, '2026-10-04 19:00:00', '2026-10-04 21:00:00', 190.00);

-- Hamburg (4) to Doha (7) -- 1 more airline
INSERT INTO Flights (airline_id, departure_airport, arrival_airport, departure_time, arrival_time, price) VALUES
(2,  4, 7, '2026-10-13 15:30:00', '2026-10-13 23:00:00', 520.00);

-- Delhi (16) to London (9) -- 1 more airline
INSERT INTO Flights (airline_id, departure_airport, arrival_airport, departure_time, arrival_time, price) VALUES
(2,  16, 9, '2026-10-15 22:00:00', '2026-10-16 03:30:00', 480.00);

-- Chicago (20) to New York (13) -- 1 more airline
INSERT INTO Flights (airline_id, departure_airport, arrival_airport, departure_time, arrival_time, price) VALUES
(9,  20, 13, '2026-10-19 14:00:00', '2026-10-19 17:10:00', 180.00);

-- ============================================================
-- INSERT USERS (same 20 from your original file)
-- passwords are plain text for demo testing
-- ============================================================
INSERT INTO Users (first_name, last_name, email, phone_number, address, password) VALUES
('Lukas',  'Meyer',      'lukas.meyer@gmail.com',      '+4915112345678', 'Berlin',    'pass1'),
('Anna',   'Schmidt',    'anna.schmidt@yahoo.com',     '+4915223456789', 'Munich',    'pass2'),
('David',  'Klein',      'david.klein@outlook.com',    '+4915334567890', 'Hamburg',   'pass3'),
('Sofia',  'Weber',      'sofia.weber@gmail.com',      '+4915445678901', 'Cologne',   'pass4'),
('Max',    'Fischer',    'max.fischer@gmail.com',      '+4915551111111', 'Frankfurt', 'pass5'),
('Laura',  'Becker',     'laura.becker@yahoo.com',     '+4915662222222', 'Stuttgart', 'pass6'),
('Paul',   'Hoffmann',   'paul.hoffmann@outlook.com',  '+4915773333333', 'Dortmund',  'pass7'),
('Emma',   'Schulz',     'emma.schulz@gmail.com',      '+4915884444444', 'Bremen',    'pass8'),
('Leon',   'Koch',       'leon.koch@gmail.com',        '+4915995555555', 'Leipzig',   'pass9'),
('Mia',    'Bauer',      'mia.bauer@yahoo.com',        '+4915116666666', 'Dresden',   'pass10'),
('Noah',   'Richter',    'noah.richter@gmail.com',     '+4915227777777', 'Hanover',   'pass11'),
('Lena',   'Klein',      'lena.klein@yahoo.com',       '+4915338888888', 'Berlin',    'pass12'),
('Felix',  'Wolf',       'felix.wolf@gmail.com',       '+4915449999999', 'Munich',    'pass13'),
('Clara',  'Neumann',    'clara.neumann@outlook.com',  '+4915550000000', 'Hamburg',   'pass14'),
('Jonas',  'Schwarz',    'jonas.schwarz@gmail.com',    '+4915661111112', 'Cologne',   'pass15'),
('Lea',    'Zimmermann', 'lea.zimmermann@yahoo.com',   '+4915772222223', 'Frankfurt', 'pass16'),
('Tim',    'Braun',      'tim.braun@gmail.com',        '+4915883333334', 'Stuttgart', 'pass17'),
('Nina',   'Kruger',     'nina.kruger@gmail.com',      '+4915994444445', 'Berlin',    'pass18'),
('Tom',    'Hartmann',   'tom.hartmann@yahoo.com',     '+4915115555556', 'Munich',    'pass19'),
('Sara',   'Lang',       'sara.lang@gmail.com',        '+4915226666667', 'Hamburg',   'pass20');

-- ============================================================
-- INSERT BOOKINGS (same 20 from your original file)
-- note: missing columns get their DEFAULT values automatically
-- ============================================================
INSERT INTO Bookings (user_id, flight_id, booking_date, seat_number, status) VALUES
(1,  1,  '2025-09-01', '12A', 'Confirmed'),
(2,  2,  '2025-09-02', '14B', 'Pending'),
(3,  3,  '2025-09-03', '10C', 'Cancelled'),
(4,  4,  '2025-09-04', '9D',  'Confirmed'),
(5,  5,  '2025-09-05', '11A', 'Confirmed'),
(6,  6,  '2025-09-06', '15B', 'Pending'),
(7,  7,  '2025-09-07', '16C', 'Confirmed'),
(8,  8,  '2025-09-08', '18D', 'Cancelled'),
(9,  9,  '2025-09-09', '20A', 'Confirmed'),
(10, 10, '2025-09-10', '22B', 'Pending'),
(11, 11, '2025-09-11', '23C', 'Confirmed'),
(12, 12, '2025-09-12', '24D', 'Confirmed'),
(13, 13, '2025-09-13', '25A', 'Pending'),
(14, 14, '2025-09-14', '26B', 'Cancelled'),
(15, 15, '2025-09-15', '27C', 'Confirmed'),
(16, 16, '2025-09-16', '28D', 'Confirmed'),
(17, 17, '2025-09-17', '29A', 'Pending'),
(18, 18, '2025-09-18', '30B', 'Confirmed'),
(19, 19, '2025-09-19', '31C', 'Cancelled'),
(20, 20, '2025-09-20', '32D', 'Confirmed');

-- ============================================================
-- INSERT PAYMENTS (same 20 from your original file)
-- ============================================================
INSERT INTO Payments (booking_id, payment_date, amount, payment_method, payment_status) VALUES
(1,  '2025-09-01', 500.00, 'Credit Card', 'Completed'),
(2,  '2025-09-02', 450.00, 'PayPal',       'Pending'),
(3,  '2025-09-03', 600.00, 'Debit Card',   'Completed'),
(4,  '2025-09-04', 300.00, 'Credit Card',  'Completed'),
(5,  '2025-09-05', 350.00, 'PayPal',       'Completed'),
(6,  '2025-09-06', 400.00, 'Debit Card',   'Pending'),
(7,  '2025-09-07', 420.00, 'Credit Card',  'Completed'),
(8,  '2025-09-08', 700.00, 'PayPal',       'Pending'),
(9,  '2025-09-09', 650.00, 'Debit Card',   'Completed'),
(10, '2025-09-10', 620.00, 'Credit Card',  'Completed'),
(11, '2025-09-11', 480.00, 'PayPal',       'Completed'),
(12, '2025-09-12', 510.00, 'Debit Card',   'Completed'),
(13, '2025-09-13', 530.00, 'Credit Card',  'Pending'),
(14, '2025-09-14', 550.00, 'PayPal',       'Completed'),
(15, '2025-09-15', 390.00, 'Debit Card',   'Completed'),
(16, '2025-09-16', 370.00, 'Credit Card',  'Completed'),
(17, '2025-09-17', 610.00, 'PayPal',       'Pending'),
(18, '2025-09-18', 630.00, 'Debit Card',   'Completed'),
(19, '2025-09-19', 720.00, 'Credit Card',  'Completed'),
(20, '2025-09-20', 680.00, 'PayPal',       'Completed');

-- ============================================================
-- VERIFY everything is set up correctly
-- you should see 7 tables and these counts:
-- users=20, airlines=20, airports=20, flights=30, bookings=20, payments=20
-- ============================================================
SHOW TABLES;

SELECT COUNT(*) AS total_users    FROM Users;
SELECT COUNT(*) AS total_airlines FROM Airlines;
SELECT COUNT(*) AS total_airports FROM Airports;
SELECT COUNT(*) AS total_flights  FROM Flights;
SELECT COUNT(*) AS total_bookings FROM Bookings;
SELECT COUNT(*) AS total_payments FROM Payments;

-- useful queries to double check the data looks right
SELECT f.flight_id, a.airline_name, ap1.city AS origin, ap2.city AS destination,
       f.departure_time, f.arrival_time, f.price
FROM Flights f
JOIN Airlines a  ON f.airline_id        = a.airline_id
JOIN Airports ap1 ON f.departure_airport = ap1.airport_id
JOIN Airports ap2 ON f.arrival_airport   = ap2.airport_id
ORDER BY ap1.city, f.price;

SELECT u.first_name, u.last_name, b.booking_id, b.status
FROM Users u
JOIN Bookings b ON u.user_id = b.user_id;
