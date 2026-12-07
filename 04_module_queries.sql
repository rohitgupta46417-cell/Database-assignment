-- =====================================================================
-- File   : 04_module_queries.sql
-- Purpose: Every task from SRS Sections 3-12, grouped by module.
-- Run    : After files 01, 02 and 03. The script is re-runnable: all test
--          rows it creates are removed in the CLEANUP block at the end.
-- =====================================================================
USE ott_platform;

-- =====================================================================
-- 3. USER MANAGEMENT MODULE
-- =====================================================================

-- 3.1 Add new user (stored procedure)
CALL sp_register_user('Test User', 'test.user@example.com', SHA2('Test@1234', 256), '9000000001');
SELECT user_id INTO @test_user_id FROM users WHERE email = 'test.user@example.com';

-- 3.2 Update user details
UPDATE users
SET full_name = 'Test User Updated', phone = '9000000002'
WHERE user_id = @test_user_id;

-- 3.3 Delete user (a throw-away user that has no subscriptions/payments)
CALL sp_register_user('Delete Me', 'delete.me@example.com', SHA2('Delete@1234', 256), '9000000003');
DELETE FROM users WHERE email = 'delete.me@example.com';

-- 3.4 Fetch all users (password column intentionally not selected)
SELECT user_id, full_name, email, phone, status, created_at
FROM users
ORDER BY user_id;

-- 3.5 Check duplicate email
SELECT COUNT(*) > 0 AS email_already_exists
FROM users
WHERE email = 'aarav.sharma@example.com';
-- Unique key + procedure validation in action (uncomment to see the error):
-- CALL sp_register_user('Dup User', 'aarav.sharma@example.com', SHA2('Dup@12345', 256), '9000000099');
--   -> ERROR 1644 (45000): Email is already registered

-- 3.6 Count total users
SELECT COUNT(*) AS total_users FROM users;


-- =====================================================================
-- 4. CONTENT MANAGEMENT MODULE
-- =====================================================================

-- 4.1 Add new content (stored procedure)
CALL sp_add_content('Test Movie', 'A movie used for testing.', 2026, 'Movie', 'U', 'English', 100, 7.5);

-- 4.2 Update content
UPDATE content
SET title = 'Test Movie (Updated)', rating = 8.3
WHERE title = 'Test Movie';

-- 4.3 Delete content (its genre links and watch history are removed by ON DELETE CASCADE)
DELETE FROM content WHERE title = 'Test Movie (Updated)';

-- 4.4 Fetch content sorted by rating (highest first)
SELECT content_id, title, content_type, release_year, rating
FROM content
ORDER BY rating DESC, title ASC;

-- 4.5 Get high-rated content (simple view)
SELECT * FROM vw_high_rated_content;

-- 4.6 Content released after a specific year (subquery)
--     (a) after the release year of a named title
SELECT content_id, title, release_year
FROM content
WHERE release_year > (SELECT release_year FROM content WHERE title = 'Monsoon Melodies')
ORDER BY release_year;
--     (b) after a fixed year (2020), using IN with a subquery
SELECT content_id, title, release_year
FROM content
WHERE content_id IN (SELECT content_id FROM content WHERE release_year > 2020)
ORDER BY release_year;


-- =====================================================================
-- 5. SUBSCRIPTION PLAN MODULE
-- =====================================================================

-- 5.1 Add subscription plan (stored procedure)
CALL sp_add_plan('Family Pack', 999.00, 30, '4K');

-- 5.2 Update plan details
UPDATE subscription_plans
SET price = 899.00, video_quality = '4K HDR'
WHERE plan_name = 'Family Pack';

-- 5.3 Count number of plans
SELECT COUNT(*) AS total_plans FROM subscription_plans;

-- 5.4 Plan name must be unique (uncomment to see the error)
-- CALL sp_add_plan('Basic', 199.00, 30, '720p');
--   -> ERROR 1644 (45000): Plan name already exists
-- INSERT INTO subscription_plans (plan_name, price, duration_days, video_quality)
-- VALUES ('Basic', 199.00, 30, '720p');
--   -> ERROR 1062 (23000): Duplicate entry 'Basic' for key 'uq_plan_name'


-- =====================================================================
-- 6. SUBSCRIPTION MANAGEMENT MODULE
-- =====================================================================

-- 6.1 Assign subscription to user (FK: users + plans). Plan 3 = Standard.
CALL sp_add_subscription(@test_user_id, 3);
SELECT subscription_id INTO @test_sub_id
FROM user_subscriptions
WHERE user_id = @test_user_id
ORDER BY subscription_id DESC
LIMIT 1;
-- FK check: a non-existent user is rejected (uncomment to see the error)
-- CALL sp_add_subscription(99999, 3);
--   -> ERROR 1644 (45000): User does not exist or is not active

-- 6.2 Subscription details of one user (JOIN)
SELECT u.user_id, u.full_name, s.subscription_id, p.plan_name,
       s.start_date, s.end_date, s.status
FROM users u
JOIN user_subscriptions s ON s.user_id = u.user_id
JOIN subscription_plans p ON p.plan_id = s.plan_id
WHERE u.user_id = 4;

-- 6.3 Active subscribers (JOIN + WHERE)
SELECT DISTINCT u.user_id, u.full_name, u.email, p.plan_name, s.end_date
FROM users u
JOIN user_subscriptions s ON s.user_id = u.user_id
JOIN subscription_plans p ON p.plan_id = s.plan_id
WHERE s.status = 'ACTIVE'
  AND s.end_date >= CURDATE()
ORDER BY u.user_id;

-- 6.4 Count users per plan (GROUP BY). LEFT JOIN keeps plans with 0 users.
SELECT p.plan_id, p.plan_name, COUNT(DISTINCT s.user_id) AS total_users
FROM subscription_plans p
LEFT JOIN user_subscriptions s ON s.plan_id = p.plan_id
GROUP BY p.plan_id, p.plan_name
ORDER BY total_users DESC;

-- 6.5 Plans with more than 10 users (GROUP BY + HAVING)
SELECT p.plan_id, p.plan_name, COUNT(DISTINCT s.user_id) AS total_users
FROM user_subscriptions s
JOIN subscription_plans p ON p.plan_id = s.plan_id
GROUP BY p.plan_id, p.plan_name
HAVING COUNT(DISTINCT s.user_id) > 10;

-- 6.6 Check whether a subscription is active (function)
SELECT fn_check_subscription_status(1)     AS sub_1_status,   -- ACTIVE
       fn_check_subscription_status(4)     AS sub_4_status,   -- EXPIRED
       fn_check_subscription_status(8)     AS sub_8_status,   -- CANCELLED
       fn_check_subscription_status(99999) AS sub_unknown;    -- NOT FOUND
-- Status of every subscription:
SELECT subscription_id, user_id, fn_check_subscription_status(subscription_id) AS current_status
FROM user_subscriptions;


-- =====================================================================
-- 7. WATCH HISTORY MODULE
-- =====================================================================

-- 7.1 Insert watch record (stored procedure)
CALL sp_add_watch_history(@test_user_id, 1, 45);

-- 7.2 Watch history of a user (JOIN users + watch_history)
SELECT u.user_id, u.full_name, w.history_id, w.content_id, w.watch_time, w.watched_at
FROM users u
JOIN watch_history w ON w.user_id = u.user_id
WHERE u.user_id = 1
ORDER BY w.watched_at DESC;

-- 7.3 Total views per content (GROUP BY)
SELECT content_id, COUNT(*) AS total_views
FROM watch_history
GROUP BY content_id
ORDER BY content_id;

-- 7.4 Most watched content (GROUP BY + ORDER BY)
SELECT c.content_id, c.title, COUNT(*) AS total_views
FROM watch_history w
JOIN content c ON c.content_id = w.content_id
GROUP BY c.content_id, c.title
ORDER BY total_views DESC
LIMIT 1;

-- 7.5 Show user and content watched (JOIN watch_history + content, plus users for the name)
SELECT u.full_name, c.title, c.content_type, w.watch_time, w.watched_at
FROM watch_history w
JOIN users   u ON u.user_id    = w.user_id
JOIN content c ON c.content_id = w.content_id
ORDER BY w.watched_at DESC;


-- =====================================================================
-- 8. PAYMENT MANAGEMENT MODULE
-- =====================================================================

-- 8.1 Record payment (stored procedure)
CALL sp_record_payment(@test_user_id, @test_sub_id, 499.00, 'UPI', 'SUCCESS');
-- Mismatched user/subscription is rejected (uncomment to see the error):
-- CALL sp_record_payment(1, @test_sub_id, 499.00, 'UPI', 'SUCCESS');
--   -> ERROR 1644 (45000): Subscription does not exist for this user

-- 8.2 Payment history (JOIN subscriptions + payments)
SELECT pay.payment_id, u.full_name, pl.plan_name, pay.amount,
       pay.payment_method, pay.payment_status, pay.payment_date
FROM payments pay
JOIN user_subscriptions s  ON s.subscription_id = pay.subscription_id
JOIN subscription_plans pl ON pl.plan_id        = s.plan_id
JOIN users u               ON u.user_id         = pay.user_id
ORDER BY pay.payment_date DESC;

-- 8.3 Total revenue (function using SUM)
SELECT fn_get_total_revenue() AS total_revenue;

-- 8.4 Revenue per plan (JOIN + GROUP BY)
SELECT pl.plan_id, pl.plan_name, COALESCE(SUM(pay.amount), 0) AS plan_revenue
FROM subscription_plans pl
LEFT JOIN user_subscriptions s ON s.plan_id = pl.plan_id
LEFT JOIN payments pay         ON pay.subscription_id = s.subscription_id
                              AND pay.payment_status = 'SUCCESS'
GROUP BY pl.plan_id, pl.plan_name
ORDER BY plan_revenue DESC;

-- 8.5 Users paying above the average payment (subquery)
SELECT DISTINCT u.user_id, u.full_name, pay.amount
FROM payments pay
JOIN users u ON u.user_id = pay.user_id
WHERE pay.payment_status = 'SUCCESS'
  AND pay.amount > (SELECT AVG(amount) FROM payments WHERE payment_status = 'SUCCESS')
ORDER BY pay.amount DESC;


-- =====================================================================
-- 9. VIEWS
-- =====================================================================
SELECT * FROM vw_high_rated_content;
SELECT * FROM vw_user_subscription_details ORDER BY user_id, subscription_id;
SELECT * FROM vw_revenue_summary;


-- =====================================================================
-- 10 / 11. REMAINING PROCEDURE AND FUNCTION DEMOS
-- =====================================================================

-- 10.5 Cancel subscription
CALL sp_cancel_subscription(@test_sub_id);
-- Cancelling twice is rejected (uncomment to see the error):
-- CALL sp_cancel_subscription(@test_sub_id);
--   -> ERROR 1644 (45000): Subscription is already cancelled

-- 11.2 Count subscriptions of a user
SELECT fn_count_user_subscriptions(4) AS subscriptions_of_user_4;   -- 2

-- 11.4 Get total views of a content item
SELECT fn_get_total_views(4) AS views_of_content_4;                 -- 6


-- =====================================================================
-- 12. DATA INTEGRITY CHECKS  (uncomment one at a time to see the error)
-- =====================================================================
-- Orphan record blocked (FK):
--   INSERT INTO watch_history (user_id, content_id, watch_time) VALUES (99999, 1, 10);
--   -> ERROR 1452: Cannot add or update a child row: a foreign key constraint fails
-- Deleting a user who has subscriptions/payments is blocked (ON DELETE RESTRICT):
--   DELETE FROM users WHERE user_id = 1;
--   -> ERROR 1451: Cannot delete or update a parent row: a foreign key constraint fails
-- Duplicate email blocked (UNIQUE):
--   INSERT INTO users (full_name, email, password) VALUES ('X', 'aarav.sharma@example.com', 'abcdefgh');
--   -> ERROR 1062: Duplicate entry ... for key 'uq_users_email'
-- Invalid value blocked (CHECK):
--   UPDATE content SET rating = 15 WHERE content_id = 1;
--   -> ERROR 3819: Check constraint 'chk_content_rating' is violated


-- =====================================================================
-- CLEANUP: remove the test rows so this script can be run again
-- =====================================================================
DELETE FROM payments           WHERE user_id = @test_user_id;
DELETE FROM user_subscriptions WHERE user_id = @test_user_id;
DELETE FROM users              WHERE user_id = @test_user_id;   -- watch_history cascades
DELETE FROM subscription_plans WHERE plan_name = 'Family Pack';
