-- =====================================================================
-- File   : 03_functions_procedures_views.sql
-- Purpose: SRS Sections 9, 10, 11
--          Part A: Functions (4)   Part B: Stored procedures (8)
--          Part C: Views (3)
-- Order  : Functions first, because a view calls one of them.
-- =====================================================================
USE ott_platform;

DROP FUNCTION  IF EXISTS fn_get_total_revenue;
DROP FUNCTION  IF EXISTS fn_count_user_subscriptions;
DROP FUNCTION  IF EXISTS fn_check_subscription_status;
DROP FUNCTION  IF EXISTS fn_get_total_views;
DROP PROCEDURE IF EXISTS sp_register_user;
DROP PROCEDURE IF EXISTS sp_add_content;
DROP PROCEDURE IF EXISTS sp_add_plan;
DROP PROCEDURE IF EXISTS sp_add_subscription;
DROP PROCEDURE IF EXISTS sp_add_watch_history;
DROP PROCEDURE IF EXISTS sp_record_payment;
DROP PROCEDURE IF EXISTS sp_cancel_subscription;
DROP VIEW      IF EXISTS vw_high_rated_content;
DROP VIEW      IF EXISTS vw_user_subscription_details;
DROP VIEW      IF EXISTS vw_revenue_summary;

DELIMITER $$

-- =====================================================================
-- PART A : FUNCTIONS  (SRS Section 11)
-- =====================================================================

-- 11.1 Get total revenue (only successful payments count)
CREATE FUNCTION fn_get_total_revenue()
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(12,2);
    SELECT COALESCE(SUM(amount), 0) INTO v_total
    FROM payments
    WHERE payment_status = 'SUCCESS';
    RETURN v_total;
END$$

-- 11.2 Count subscriptions of a user
CREATE FUNCTION fn_count_user_subscriptions(p_user_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_count INT;
    SELECT COUNT(*) INTO v_count
    FROM user_subscriptions
    WHERE user_id = p_user_id;
    RETURN v_count;
END$$

-- 11.3 Check subscription status
-- Returns: ACTIVE | EXPIRED | CANCELLED | NOT FOUND
CREATE FUNCTION fn_check_subscription_status(p_subscription_id INT)
RETURNS VARCHAR(20)
READS SQL DATA
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_end    DATE;
    DECLARE v_result VARCHAR(20);

    SELECT status, end_date INTO v_status, v_end
    FROM user_subscriptions
    WHERE subscription_id = p_subscription_id;

    IF v_status IS NULL THEN
        SET v_result = 'NOT FOUND';
    ELSEIF v_status = 'CANCELLED' THEN
        SET v_result = 'CANCELLED';
    ELSEIF v_end < CURDATE() THEN
        SET v_result = 'EXPIRED';
    ELSE
        SET v_result = 'ACTIVE';
    END IF;

    RETURN v_result;
END$$

-- 11.4 Get total views of a content item
CREATE FUNCTION fn_get_total_views(p_content_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_views INT;
    SELECT COUNT(*) INTO v_views
    FROM watch_history
    WHERE content_id = p_content_id;
    RETURN v_views;
END$$

-- =====================================================================
-- PART B : STORED PROCEDURES  (SRS Section 10 + modules 4 and 5)
-- Validation errors are raised with SIGNAL SQLSTATE '45000'.
-- =====================================================================

-- 10.1 Register new user
CREATE PROCEDURE sp_register_user(
    IN p_full_name VARCHAR(100),
    IN p_email     VARCHAR(150),
    IN p_password  VARCHAR(255),   -- pass an already-hashed password
    IN p_phone     VARCHAR(15)
)
BEGIN
    IF p_full_name IS NULL OR TRIM(p_full_name) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Full name is required';
    END IF;

    IF p_email IS NULL OR p_email NOT LIKE '%_@_%._%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A valid email address is required';
    END IF;

    IF p_password IS NULL OR CHAR_LENGTH(p_password) < 8 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Password is required (minimum 8 characters)';
    END IF;

    IF EXISTS (SELECT 1 FROM users WHERE email = p_email) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email is already registered';
    END IF;

    IF p_phone IS NOT NULL AND EXISTS (SELECT 1 FROM users WHERE phone = p_phone) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Phone number is already registered';
    END IF;

    INSERT INTO users (full_name, email, password, phone)
    VALUES (TRIM(p_full_name), p_email, p_password, p_phone);

    SELECT LAST_INSERT_ID() AS user_id;
END$$

-- 4.1 Add new content
CREATE PROCEDURE sp_add_content(
    IN p_title            VARCHAR(200),
    IN p_description      TEXT,
    IN p_release_year     INT,
    IN p_content_type     VARCHAR(20),
    IN p_age_rating       VARCHAR(10),
    IN p_language         VARCHAR(50),
    IN p_duration_minutes INT,
    IN p_rating           DECIMAL(3,1)
)
BEGIN
    IF p_title IS NULL OR TRIM(p_title) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Title is required';
    END IF;

    IF p_content_type IS NULL OR p_content_type NOT IN ('Movie', 'Series') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Content type must be Movie or Series';
    END IF;

    IF p_rating IS NOT NULL AND (p_rating < 0 OR p_rating > 10) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Rating must be between 0 and 10';
    END IF;

    IF p_duration_minutes IS NOT NULL AND p_duration_minutes <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Duration must be greater than 0';
    END IF;

    INSERT INTO content
        (title, description, release_year, content_type, age_rating, language, duration_minutes, rating)
    VALUES
        (TRIM(p_title), p_description, p_release_year, p_content_type, p_age_rating,
         p_language, p_duration_minutes, p_rating);

    SELECT LAST_INSERT_ID() AS content_id;
END$$

-- 5.1 Add subscription plan
CREATE PROCEDURE sp_add_plan(
    IN p_plan_name     VARCHAR(50),
    IN p_price         DECIMAL(8,2),
    IN p_duration_days INT,
    IN p_video_quality VARCHAR(20)
)
BEGIN
    IF p_plan_name IS NULL OR TRIM(p_plan_name) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Plan name is required';
    END IF;

    IF p_price IS NULL OR p_price <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Price must be greater than 0';
    END IF;

    IF p_duration_days IS NULL OR p_duration_days <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Duration must be greater than 0 days';
    END IF;

    IF p_video_quality IS NULL OR TRIM(p_video_quality) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Video quality is required';
    END IF;

    IF EXISTS (SELECT 1 FROM subscription_plans WHERE plan_name = p_plan_name) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Plan name already exists';
    END IF;

    INSERT INTO subscription_plans (plan_name, price, duration_days, video_quality)
    VALUES (TRIM(p_plan_name), p_price, p_duration_days, p_video_quality);

    SELECT LAST_INSERT_ID() AS plan_id;
END$$

-- 10.2 Add subscription (end_date is calculated from the plan's duration)
CREATE PROCEDURE sp_add_subscription(
    IN p_user_id INT,
    IN p_plan_id INT
)
BEGIN
    DECLARE v_duration INT;
    DECLARE v_new_id   INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id AND status = 'ACTIVE') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User does not exist or is not active';
    END IF;

    SELECT duration_days INTO v_duration
    FROM subscription_plans
    WHERE plan_id = p_plan_id;

    IF v_duration IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Subscription plan does not exist';
    END IF;

    IF EXISTS (SELECT 1 FROM user_subscriptions
               WHERE user_id = p_user_id
                 AND status = 'ACTIVE'
                 AND end_date >= CURDATE()) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User already has an active subscription';
    END IF;

    INSERT INTO user_subscriptions (user_id, plan_id, start_date, end_date, status)
    VALUES (p_user_id, p_plan_id, CURDATE(), DATE_ADD(CURDATE(), INTERVAL v_duration DAY), 'ACTIVE');

    SET v_new_id = LAST_INSERT_ID();
    COMMIT;

    SELECT * FROM user_subscriptions WHERE subscription_id = v_new_id;
END$$

-- 10.3 Add watch history
CREATE PROCEDURE sp_add_watch_history(
    IN p_user_id    INT,
    IN p_content_id INT,
    IN p_watch_time INT          -- minutes watched
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User does not exist';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM content WHERE content_id = p_content_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Content does not exist';
    END IF;

    IF p_watch_time IS NULL OR p_watch_time < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Watch time must be 0 or more minutes';
    END IF;

    INSERT INTO watch_history (user_id, content_id, watch_time)
    VALUES (p_user_id, p_content_id, p_watch_time);

    SELECT LAST_INSERT_ID() AS history_id;
END$$

-- 10.4 Record payment
CREATE PROCEDURE sp_record_payment(
    IN p_user_id         INT,
    IN p_subscription_id INT,
    IN p_amount          DECIMAL(8,2),
    IN p_payment_method  VARCHAR(50),
    IN p_payment_status  VARCHAR(20)     -- pass NULL to use the default 'SUCCESS'
)
BEGIN
    DECLARE v_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET v_status = COALESCE(p_payment_status, 'SUCCESS');

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User does not exist';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM user_subscriptions
                   WHERE subscription_id = p_subscription_id AND user_id = p_user_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Subscription does not exist for this user';
    END IF;

    IF p_amount IS NULL OR p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amount must be greater than 0';
    END IF;

    IF p_payment_method IS NULL OR TRIM(p_payment_method) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment method is required';
    END IF;

    IF v_status NOT IN ('SUCCESS', 'FAILED', 'PENDING', 'REFUNDED') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid payment status';
    END IF;

    INSERT INTO payments (user_id, subscription_id, amount, payment_method, payment_status)
    VALUES (p_user_id, p_subscription_id, p_amount, p_payment_method, v_status);

    COMMIT;

    SELECT LAST_INSERT_ID() AS payment_id;
END$$

-- 10.5 Cancel subscription
CREATE PROCEDURE sp_cancel_subscription(
    IN p_subscription_id INT
)
BEGIN
    DECLARE v_status VARCHAR(20);

    SELECT status INTO v_status
    FROM user_subscriptions
    WHERE subscription_id = p_subscription_id;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Subscription does not exist';
    END IF;

    IF v_status = 'CANCELLED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Subscription is already cancelled';
    END IF;

    UPDATE user_subscriptions
    SET status = 'CANCELLED'
    WHERE subscription_id = p_subscription_id;

    SELECT * FROM user_subscriptions WHERE subscription_id = p_subscription_id;
END$$

DELIMITER ;

-- =====================================================================
-- PART C : VIEWS  (SRS Section 9)
-- =====================================================================

-- 9.1 High Rated Content View (simple view)
CREATE VIEW vw_high_rated_content AS
SELECT content_id, title, content_type, release_year, language, rating
FROM content
WHERE rating >= 8.0;

-- 9.2 User Subscription Details View (complex view with JOINs)
CREATE VIEW vw_user_subscription_details AS
SELECT
    u.user_id,
    u.full_name,
    u.email,
    s.subscription_id,
    p.plan_name,
    p.price,
    p.video_quality,
    s.start_date,
    s.end_date,
    s.status                                   AS stored_status,
    fn_check_subscription_status(s.subscription_id) AS current_status
FROM users u
JOIN user_subscriptions s ON s.user_id = u.user_id
JOIN subscription_plans p ON p.plan_id = s.plan_id;

-- 9.3 Revenue Summary View (GROUP BY on payments; successful payments only)
CREATE VIEW vw_revenue_summary AS
SELECT
    payment_method,
    COUNT(*)              AS total_transactions,
    SUM(amount)           AS total_revenue,
    ROUND(AVG(amount), 2) AS average_payment
FROM payments
WHERE payment_status = 'SUCCESS'
GROUP BY payment_method;
