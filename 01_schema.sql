-- =====================================================================
-- OTT Streaming Platform - Backend System
-- File   : 01_schema.sql
-- Purpose: Creates the database and all 8 tables (SRS Section 2)
-- Engine : MySQL 8.0.16+ (CHECK constraints are enforced from 8.0.16)
-- =====================================================================

DROP DATABASE IF EXISTS ott_platform;
CREATE DATABASE ott_platform
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE ott_platform;

-- ---------------------------------------------------------------------
-- 2.1 USERS
-- ---------------------------------------------------------------------
CREATE TABLE users (
    user_id     INT AUTO_INCREMENT PRIMARY KEY,
    full_name   VARCHAR(100) NOT NULL,
    email       VARCHAR(150) NOT NULL,
    password    VARCHAR(255) NOT NULL,              -- store a HASH, never plain text
    phone       VARCHAR(15),
    created_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
    status      VARCHAR(20) DEFAULT 'ACTIVE',
    CONSTRAINT uq_users_email  UNIQUE (email),
    CONSTRAINT uq_users_phone  UNIQUE (phone),
    CONSTRAINT chk_users_status CHECK (status IN ('ACTIVE', 'INACTIVE', 'SUSPENDED'))
);

-- ---------------------------------------------------------------------
-- 2.2 SUBSCRIPTION_PLANS
-- ---------------------------------------------------------------------
CREATE TABLE subscription_plans (
    plan_id        INT AUTO_INCREMENT PRIMARY KEY,
    plan_name      VARCHAR(50)   NOT NULL,
    price          DECIMAL(8,2)  NOT NULL,
    duration_days  INT           NOT NULL,
    video_quality  VARCHAR(20)   NOT NULL,
    CONSTRAINT uq_plan_name       UNIQUE (plan_name),
    CONSTRAINT chk_plan_price     CHECK (price > 0),
    CONSTRAINT chk_plan_duration  CHECK (duration_days > 0)
);

-- ---------------------------------------------------------------------
-- 2.3 USER_SUBSCRIPTIONS
-- ---------------------------------------------------------------------
CREATE TABLE user_subscriptions (
    subscription_id  INT AUTO_INCREMENT PRIMARY KEY,
    user_id          INT         NOT NULL,
    plan_id          INT         NOT NULL,
    start_date       DATE        NOT NULL,
    end_date         DATE        NOT NULL,
    status           VARCHAR(20) DEFAULT 'ACTIVE',
    CONSTRAINT fk_subs_user FOREIGN KEY (user_id)
        REFERENCES users (user_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_subs_plan FOREIGN KEY (plan_id)
        REFERENCES subscription_plans (plan_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_subs_dates  CHECK (end_date >= start_date),
    CONSTRAINT chk_subs_status CHECK (status IN ('ACTIVE', 'EXPIRED', 'CANCELLED'))
);

-- ---------------------------------------------------------------------
-- 2.4 CONTENT
-- NOTE: `rating` is not in the SRS table design, but the SRS requires
--       "sort by rating" and a "high rated content" view, so it is added.
-- ---------------------------------------------------------------------
CREATE TABLE content (
    content_id        INT AUTO_INCREMENT PRIMARY KEY,
    title             VARCHAR(200) NOT NULL,
    description       TEXT,
    release_year      INT,
    content_type      VARCHAR(20)  NOT NULL,        -- 'Movie' / 'Series'
    age_rating        VARCHAR(10),
    language          VARCHAR(50),
    duration_minutes  INT,
    rating            DECIMAL(3,1) DEFAULT NULL,    -- 0.0 to 10.0
    created_at        DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_content_type   CHECK (content_type IN ('Movie', 'Series')),
    CONSTRAINT chk_content_rating CHECK (rating IS NULL OR rating BETWEEN 0 AND 10),
    CONSTRAINT chk_content_year   CHECK (release_year IS NULL OR release_year BETWEEN 1888 AND 2100)
);

-- ---------------------------------------------------------------------
-- 2.5 GENRES
-- ---------------------------------------------------------------------
CREATE TABLE genres (
    genre_id    INT AUTO_INCREMENT PRIMARY KEY,
    genre_name  VARCHAR(50) NOT NULL,
    CONSTRAINT uq_genre_name UNIQUE (genre_name)
);

-- ---------------------------------------------------------------------
-- 2.6 CONTENT_GENRE  (many-to-many link table)
-- ---------------------------------------------------------------------
CREATE TABLE content_genre (
    content_id  INT NOT NULL,
    genre_id    INT NOT NULL,
    PRIMARY KEY (content_id, genre_id),
    CONSTRAINT fk_cg_content FOREIGN KEY (content_id)
        REFERENCES content (content_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_cg_genre FOREIGN KEY (genre_id)
        REFERENCES genres (genre_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ---------------------------------------------------------------------
-- 2.7 WATCH_HISTORY   (watch_time is stored in minutes)
-- ---------------------------------------------------------------------
CREATE TABLE watch_history (
    history_id  INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT NOT NULL,
    content_id  INT NOT NULL,
    watch_time  INT,
    watched_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_wh_user FOREIGN KEY (user_id)
        REFERENCES users (user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_wh_content FOREIGN KEY (content_id)
        REFERENCES content (content_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_watch_time CHECK (watch_time IS NULL OR watch_time >= 0)
);

-- ---------------------------------------------------------------------
-- 2.8 PAYMENTS
-- ---------------------------------------------------------------------
CREATE TABLE payments (
    payment_id       INT AUTO_INCREMENT PRIMARY KEY,
    user_id          INT          NOT NULL,
    subscription_id  INT          NOT NULL,
    amount           DECIMAL(8,2) NOT NULL,
    payment_method   VARCHAR(50)  NOT NULL,
    payment_status   VARCHAR(20)  DEFAULT 'SUCCESS',
    payment_date     DATETIME     DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_pay_user FOREIGN KEY (user_id)
        REFERENCES users (user_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_pay_subscription FOREIGN KEY (subscription_id)
        REFERENCES user_subscriptions (subscription_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_pay_amount CHECK (amount > 0),
    CONSTRAINT chk_pay_status CHECK (payment_status IN ('SUCCESS', 'FAILED', 'PENDING', 'REFUNDED'))
);

-- ---------------------------------------------------------------------
-- Helpful indexes for the reporting queries
-- ---------------------------------------------------------------------
CREATE INDEX idx_subs_status_end   ON user_subscriptions (status, end_date);
CREATE INDEX idx_wh_content        ON watch_history (content_id);
CREATE INDEX idx_pay_subscription  ON payments (subscription_id);
CREATE INDEX idx_content_rating    ON content (rating);
