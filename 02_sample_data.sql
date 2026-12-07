-- =====================================================================
-- File   : 02_sample_data.sql
-- Purpose: Sample data for testing every module.
-- Notes  : Dates are relative to today (CURDATE()/NOW()) so that
--          "active" subscriptions stay active whenever you run this.
--          Sample passwords are SHA-256 hashes of 'Password@123'.
--          (A real app should hash with bcrypt/argon2 in the app layer.)
-- =====================================================================
USE ott_platform;

-- ---------------------------------------------------------------------
-- Users (12)
-- ---------------------------------------------------------------------
INSERT INTO users (user_id, full_name, email, password, phone) VALUES
(1,  'Aarav Sharma',  'aarav.sharma@example.com',  SHA2('Password@123', 256), '9876500001'),
(2,  'Priya Patel',   'priya.patel@example.com',   SHA2('Password@123', 256), '9876500002'),
(3,  'Rohan Mehta',   'rohan.mehta@example.com',   SHA2('Password@123', 256), '9876500003'),
(4,  'Ananya Iyer',   'ananya.iyer@example.com',   SHA2('Password@123', 256), '9876500004'),
(5,  'Vikram Singh',  'vikram.singh@example.com',  SHA2('Password@123', 256), '9876500005'),
(6,  'Neha Gupta',    'neha.gupta@example.com',    SHA2('Password@123', 256), '9876500006'),
(7,  'Karan Malhotra','karan.malhotra@example.com',SHA2('Password@123', 256), '9876500007'),
(8,  'Sneha Reddy',   'sneha.reddy@example.com',   SHA2('Password@123', 256), '9876500008'),
(9,  'Arjun Nair',    'arjun.nair@example.com',    SHA2('Password@123', 256), '9876500009'),
(10, 'Divya Joshi',   'divya.joshi@example.com',   SHA2('Password@123', 256), '9876500010'),
(11, 'Rahul Verma',   'rahul.verma@example.com',   SHA2('Password@123', 256), '9876500011'),
(12, 'Meera Kapoor',  'meera.kapoor@example.com',  SHA2('Password@123', 256), '9876500012');

-- ---------------------------------------------------------------------
-- Subscription plans (4)
-- ---------------------------------------------------------------------
INSERT INTO subscription_plans (plan_id, plan_name, price, duration_days, video_quality) VALUES
(1, 'Mobile',   149.00, 30, '480p'),
(2, 'Basic',    199.00, 30, '720p'),
(3, 'Standard', 499.00, 30, '1080p'),
(4, 'Premium',  799.00, 30, '4K');

-- ---------------------------------------------------------------------
-- Genres (7)
-- ---------------------------------------------------------------------
INSERT INTO genres (genre_id, genre_name) VALUES
(1, 'Action'), (2, 'Drama'), (3, 'Comedy'), (4, 'Thriller'),
(5, 'Sci-Fi'), (6, 'Romance'), (7, 'Documentary');

-- ---------------------------------------------------------------------
-- Content (10)
-- ---------------------------------------------------------------------
INSERT INTO content
    (content_id, title, description, release_year, content_type, age_rating, language, duration_minutes, rating)
VALUES
(1,  'The Last Horizon',        'An astronaut races to save Earth.',          2023, 'Movie',  'U/A 13+', 'English', 142, 8.6),
(2,  'Midnight Express Murders','A detective investigates train killings.',    2022, 'Series', 'A',       'English',  45, 7.4),
(3,  'Laugh Riot',              'Three friends start a comedy club.',         2019, 'Movie',  'U',       'Hindi',   125, 7.1),
(4,  'Code Breakers',           'Hackers fight a global cyber conspiracy.',   2022, 'Series', 'U/A 16+', 'English',  48, 8.9),
(5,  'Monsoon Melodies',        'A musician finds love during the rains.',    2018, 'Movie',  'U',       'Hindi',   135, 7.8),
(6,  'Galaxy Wars: Origins',    'The beginning of an interstellar war.',      2024, 'Movie',  'U/A 13+', 'English', 150, 8.2),
(7,  'Kitchen Chronicles',      'Chefs compete in a family-run restaurant.',  2021, 'Series', 'U',       'Hindi',    35, 6.9),
(8,  'The Silent Valley',       'A mystery set in a remote hill village.',    2020, 'Movie',  'U/A 16+', 'Tamil',   128, 8.0),
(9,  'Royal Legacy',            'A dynasty fights over its throne.',          2017, 'Series', 'U/A 13+', 'Hindi',    55, 7.5),
(10, 'Ocean Deep',              'Exploring the least known parts of the sea.',2025, 'Movie',  'U',       'English', 110, 7.9);

-- ---------------------------------------------------------------------
-- Content <-> Genre mapping
-- ---------------------------------------------------------------------
INSERT INTO content_genre (content_id, genre_id) VALUES
(1,1),(1,5),(2,4),(2,2),(3,3),(4,4),(4,2),(5,6),(5,2),
(6,5),(6,1),(7,3),(8,2),(8,4),(9,2),(10,7);

-- ---------------------------------------------------------------------
-- User subscriptions (15)
-- Basic plan (2) has 11 distinct users so "plans with > 10 users" returns a row.
-- ---------------------------------------------------------------------
INSERT INTO user_subscriptions (subscription_id, user_id, plan_id, start_date, end_date, status) VALUES
(1,  1,  2, DATE_ADD(CURDATE(), INTERVAL -10 DAY), DATE_ADD(CURDATE(), INTERVAL  20 DAY), 'ACTIVE'),
(2,  2,  2, DATE_ADD(CURDATE(), INTERVAL  -5 DAY), DATE_ADD(CURDATE(), INTERVAL  25 DAY), 'ACTIVE'),
(3,  3,  2, DATE_ADD(CURDATE(), INTERVAL -20 DAY), DATE_ADD(CURDATE(), INTERVAL  10 DAY), 'ACTIVE'),
(4,  4,  2, DATE_ADD(CURDATE(), INTERVAL -45 DAY), DATE_ADD(CURDATE(), INTERVAL -15 DAY), 'EXPIRED'),
(5,  5,  2, DATE_ADD(CURDATE(), INTERVAL  -3 DAY), DATE_ADD(CURDATE(), INTERVAL  27 DAY), 'ACTIVE'),
(6,  6,  2, DATE_ADD(CURDATE(), INTERVAL -50 DAY), DATE_ADD(CURDATE(), INTERVAL -20 DAY), 'EXPIRED'),
(7,  7,  2, DATE_ADD(CURDATE(), INTERVAL -15 DAY), DATE_ADD(CURDATE(), INTERVAL  15 DAY), 'ACTIVE'),
(8,  8,  2, DATE_ADD(CURDATE(), INTERVAL -12 DAY), DATE_ADD(CURDATE(), INTERVAL  18 DAY), 'CANCELLED'),
(9,  9,  2, DATE_ADD(CURDATE(), INTERVAL  -2 DAY), DATE_ADD(CURDATE(), INTERVAL  28 DAY), 'ACTIVE'),
(10, 10, 2, DATE_ADD(CURDATE(), INTERVAL  -8 DAY), DATE_ADD(CURDATE(), INTERVAL  22 DAY), 'ACTIVE'),
(11, 11, 2, DATE_ADD(CURDATE(), INTERVAL -60 DAY), DATE_ADD(CURDATE(), INTERVAL -30 DAY), 'EXPIRED'),
(12, 12, 3, DATE_ADD(CURDATE(), INTERVAL  -4 DAY), DATE_ADD(CURDATE(), INTERVAL  26 DAY), 'ACTIVE'),
(13, 4,  3, DATE_ADD(CURDATE(), INTERVAL -14 DAY), DATE_ADD(CURDATE(), INTERVAL  16 DAY), 'ACTIVE'),
(14, 6,  4, DATE_ADD(CURDATE(), INTERVAL  -1 DAY), DATE_ADD(CURDATE(), INTERVAL  29 DAY), 'ACTIVE'),
(15, 11, 1, DATE_ADD(CURDATE(), INTERVAL -25 DAY), DATE_ADD(CURDATE(), INTERVAL   5 DAY), 'ACTIVE');

-- ---------------------------------------------------------------------
-- Payments (one per subscription; amount = plan price)
-- ---------------------------------------------------------------------
INSERT INTO payments (payment_id, user_id, subscription_id, amount, payment_method, payment_status, payment_date) VALUES
(1,  1,  1,  199.00, 'UPI',         'SUCCESS',  DATE_SUB(NOW(), INTERVAL 10 DAY)),
(2,  2,  2,  199.00, 'Credit Card', 'SUCCESS',  DATE_SUB(NOW(), INTERVAL  5 DAY)),
(3,  3,  3,  199.00, 'Debit Card',  'SUCCESS',  DATE_SUB(NOW(), INTERVAL 20 DAY)),
(4,  4,  4,  199.00, 'UPI',         'SUCCESS',  DATE_SUB(NOW(), INTERVAL 45 DAY)),
(5,  5,  5,  199.00, 'Net Banking', 'SUCCESS',  DATE_SUB(NOW(), INTERVAL  3 DAY)),
(6,  6,  6,  199.00, 'UPI',         'SUCCESS',  DATE_SUB(NOW(), INTERVAL 50 DAY)),
(7,  7,  7,  199.00, 'Wallet',      'SUCCESS',  DATE_SUB(NOW(), INTERVAL 15 DAY)),
(8,  8,  8,  199.00, 'Credit Card', 'REFUNDED', DATE_SUB(NOW(), INTERVAL 12 DAY)),
(9,  9,  9,  199.00, 'UPI',         'SUCCESS',  DATE_SUB(NOW(), INTERVAL  2 DAY)),
(10, 10, 10, 199.00, 'Debit Card',  'SUCCESS',  DATE_SUB(NOW(), INTERVAL  8 DAY)),
(11, 11, 11, 199.00, 'UPI',         'SUCCESS',  DATE_SUB(NOW(), INTERVAL 60 DAY)),
(12, 12, 12, 499.00, 'Credit Card', 'SUCCESS',  DATE_SUB(NOW(), INTERVAL  4 DAY)),
(13, 4,  13, 499.00, 'UPI',         'SUCCESS',  DATE_SUB(NOW(), INTERVAL 14 DAY)),
(14, 6,  14, 799.00, 'Credit Card', 'SUCCESS',  DATE_SUB(NOW(), INTERVAL  1 DAY)),
(15, 11, 15, 149.00, 'Wallet',      'SUCCESS',  DATE_SUB(NOW(), INTERVAL 25 DAY));

-- ---------------------------------------------------------------------
-- Watch history (20)   watch_time in minutes
-- Content 4 ("Code Breakers") is the most watched.
-- ---------------------------------------------------------------------
INSERT INTO watch_history (user_id, content_id, watch_time, watched_at) VALUES
(1, 1, 142, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(1, 4,  48, DATE_SUB(NOW(), INTERVAL 2 DAY)),
(2, 4,  48, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(2, 6,  95, DATE_SUB(NOW(), INTERVAL 3 DAY)),
(3, 4,  30, DATE_SUB(NOW(), INTERVAL 2 DAY)),
(3, 1, 120, DATE_SUB(NOW(), INTERVAL 5 DAY)),
(4, 2,  45, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(4, 4,  48, DATE_SUB(NOW(), INTERVAL 4 DAY)),
(5, 6, 150, DATE_SUB(NOW(), INTERVAL 2 DAY)),
(5, 3,  60, DATE_SUB(NOW(), INTERVAL 6 DAY)),
(6, 5, 135, DATE_SUB(NOW(), INTERVAL 3 DAY)),
(7, 4,  48, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(7, 8,  90, DATE_SUB(NOW(), INTERVAL 7 DAY)),
(8, 1, 100, DATE_SUB(NOW(), INTERVAL 2 DAY)),
(9, 9,  55, DATE_SUB(NOW(), INTERVAL 3 DAY)),
(10, 4, 20, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(10, 7, 35, DATE_SUB(NOW(), INTERVAL 5 DAY)),
(11, 6,140, DATE_SUB(NOW(), INTERVAL 2 DAY)),
(12, 8,128, DATE_SUB(NOW(), INTERVAL 4 DAY)),
(12, 2, 45, DATE_SUB(NOW(), INTERVAL 6 DAY));

-- Keep AUTO_INCREMENT counters ahead of the manually inserted IDs
ALTER TABLE users              AUTO_INCREMENT = 100;
ALTER TABLE subscription_plans AUTO_INCREMENT = 100;
ALTER TABLE user_subscriptions AUTO_INCREMENT = 100;
ALTER TABLE content            AUTO_INCREMENT = 100;
ALTER TABLE genres             AUTO_INCREMENT = 100;
ALTER TABLE payments           AUTO_INCREMENT = 100;
