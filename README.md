# OTT Streaming Platform - Backend (MySQL)

A SQL backend for an OTT streaming platform: schema, sample data, stored procedures, functions, views and every query required by the SRS.

## Tech
- MySQL 8.0.16 or newer (CHECK constraints are enforced from this version)
- Works in MySQL Workbench, DBeaver or the `mysql` command-line client

## Project structure
| File | What it contains |
|------|------------------|
| `01_schema.sql` | Database and all 8 tables, keys, constraints, indexes |
| `02_sample_data.sql` | 12 users, 4 plans, 10 titles, 15 subscriptions, 15 payments, 20 watch records |
| `03_functions_procedures_views.sql` | 4 functions, 8 stored procedures, 3 views |
| `04_module_queries.sql` | All module tasks (SRS sections 3 to 12) with comments |

## How to run
Run the files in order.

```bash
mysql -u root -p < 01_schema.sql
mysql -u root -p < 02_sample_data.sql
mysql -u root -p < 03_functions_procedures_views.sql
mysql -u root -p < 04_module_queries.sql
```

In MySQL Workbench: open each file and run it with the lightning-bolt button, in the same order.
`04_module_queries.sql` is re-runnable because it deletes its own test rows at the end.

## ER diagram
```mermaid
erDiagram
    USERS ||--o{ USER_SUBSCRIPTIONS : has
    SUBSCRIPTION_PLANS ||--o{ USER_SUBSCRIPTIONS : defines
    USERS ||--o{ WATCH_HISTORY : watches
    CONTENT ||--o{ WATCH_HISTORY : "is watched in"
    CONTENT ||--o{ CONTENT_GENRE : "is tagged"
    GENRES ||--o{ CONTENT_GENRE : categorizes
    USERS ||--o{ PAYMENTS : makes
    USER_SUBSCRIPTIONS ||--o{ PAYMENTS : "is paid by"
```

## SRS coverage
| SRS section | Requirement | Where |
|-------------|-------------|-------|
| 3 | Add / update / delete / fetch users, duplicate email, count | `sp_register_user`, queries 3.1 to 3.6 |
| 4 | Add / update / delete content, sort by rating, high-rated view, subquery by year | `sp_add_content`, `vw_high_rated_content`, queries 4.1 to 4.6 |
| 5 | Add / update plan, count plans, unique plan name | `sp_add_plan`, `uq_plan_name`, queries 5.1 to 5.4 |
| 6 | Assign subscription, JOINs, GROUP BY, HAVING, status function | `sp_add_subscription`, `fn_check_subscription_status`, queries 6.1 to 6.6 |
| 7 | Insert watch record, history JOINs, views per content, most watched | `sp_add_watch_history`, `fn_get_total_views`, queries 7.1 to 7.5 |
| 8 | Record payment, history, total revenue, revenue per plan, above-average payers | `sp_record_payment`, `fn_get_total_revenue`, queries 8.1 to 8.5 |
| 9 | 3 views | `vw_high_rated_content`, `vw_user_subscription_details`, `vw_revenue_summary` |
| 10 | 5 stored procedures | register user, add subscription, add watch history, record payment, cancel subscription |
| 11 | 4 functions | total revenue, count user subscriptions, check subscription status, total views |
| 12 | Data integrity | PKs, FKs, UNIQUE, CHECK, validation with `SIGNAL`, transactions with rollback |

## Design decisions and deviations from the SRS
- **`rating` column added to `CONTENT`.** The SRS asks for "sort by rating" and a "high-rated" view but has no rating column. High-rated means `rating >= 8.0`.
- **Table names.** The SRS mixes `Subscriptions` and `USER_SUBSCRIPTIONS`. This project uses `users` and `user_subscriptions`.
- **`AUTO_INCREMENT` primary keys**, so procedures can insert rows without supplying IDs.
- **`CONTENT_GENRE`** uses a composite primary key `(content_id, genre_id)`.
- **Foreign key rules (orphan prevention):**
  - `payments` and `user_subscriptions` use `ON DELETE RESTRICT`, so financial and subscription records cannot be lost. To remove a user who has them, set `status = 'INACTIVE'` instead of deleting.
  - `watch_history` and `content_genre` use `ON DELETE CASCADE`.
- **Active subscription** means `status = 'ACTIVE'` and `end_date >= CURDATE()`. `fn_check_subscription_status` returns `ACTIVE`, `EXPIRED`, `CANCELLED` or `NOT FOUND`.
- **Revenue** counts only payments with status `SUCCESS` (failed and refunded payments are excluded).
- **Passwords.** Sample data uses `SHA2()` for demonstration. A real application should hash with bcrypt or argon2 in the application layer and pass the hash to `sp_register_user`.
- `watch_time` is stored in minutes.

## Test accounts
All sample users share the password `Password@123` (stored as a SHA-256 hash).
