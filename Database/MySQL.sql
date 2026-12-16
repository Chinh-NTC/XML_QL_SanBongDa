/*
============================================================
FOOTBALL FIELD MANAGEMENT SYSTEM
MYSQL DATABASE: FootballFieldSourceDB
MySQL 5.7+ / MariaDB compatible
============================================================
FILE CONTENT:
1. Create database with utf8mb4
2. Create source tables, constraints and indexes
3. Insert sample source data

IMPORTANT:
- Run this file once on a NEW/EMPTY MySQL database.
- This is an initial-install script, not an upgrade/migration script.
- Re-running after tables exist will produce "table already exists" errors.
============================================================
*/

/* FootballFieldSourceDB - MySQL 5.7+ / MariaDB compatible / InnoDB / utf8mb4 */
CREATE DATABASE IF NOT EXISTS FootballFieldSourceDB
 CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE FootballFieldSourceDB;

CREATE TABLE source_customer(
 customer_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 external_id VARCHAR(50) NOT NULL UNIQUE,
 full_name VARCHAR(150) NOT NULL,
 phone VARCHAR(20) NULL, email VARCHAR(254) NULL,
 created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
 updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3)
) ENGINE=InnoDB;

CREATE TABLE source_pitch(
 pitch_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 external_id VARCHAR(50) NOT NULL UNIQUE,
 pitch_code VARCHAR(30) NOT NULL UNIQUE,
 pitch_name VARCHAR(120) NOT NULL,
 pitch_type VARCHAR(20) NOT NULL,
 active BOOLEAN NOT NULL DEFAULT TRUE,
 CHECK(pitch_type IN ('FIVE_A_SIDE','SEVEN_A_SIDE'))
) ENGINE=InnoDB;

CREATE TABLE source_booking(
 booking_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 external_id VARCHAR(50) NOT NULL UNIQUE,
 customer_id BIGINT UNSIGNED NOT NULL,
 pitch_id BIGINT UNSIGNED NOT NULL,
 start_at DATETIME(3) NOT NULL,
 end_at DATETIME(3) NOT NULL,
 status VARCHAR(30) NOT NULL,
 created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
 updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
 CONSTRAINT fk_source_booking_customer FOREIGN KEY(customer_id) REFERENCES source_customer(customer_id),
 CONSTRAINT fk_source_booking_pitch FOREIGN KEY(pitch_id) REFERENCES source_pitch(pitch_id),
 CHECK(end_at>start_at)
) ENGINE=InnoDB;

CREATE TABLE source_booking_line(
 line_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 booking_id BIGINT UNSIGNED NOT NULL,
 description VARCHAR(250) NOT NULL,
 quantity DECIMAL(18,3) NOT NULL,
 unit_price DECIMAL(18,2) NOT NULL,
 FOREIGN KEY(booking_id) REFERENCES source_booking(booking_id),
 CHECK(quantity>0), CHECK(unit_price>=0)
) ENGINE=InnoDB;

CREATE TABLE source_sync_outbox(
 event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 entity_type VARCHAR(40) NOT NULL,
 entity_id BIGINT UNSIGNED NOT NULL,
 external_id VARCHAR(50) NOT NULL,
 event_type VARCHAR(20) NOT NULL,
 occurred_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
 exported_at DATETIME(3) NULL,
 INDEX ix_outbox_pending(exported_at,occurred_at)
) ENGINE=InnoDB;

/* =========================================================
   INITIAL SEED DATA
   ========================================================= */

USE FootballFieldSourceDB;
INSERT INTO source_customer(external_id,full_name,phone,email)
VALUES ('CUS-1001','Nguyen Van A','0900000001','a@example.com')
ON DUPLICATE KEY UPDATE full_name=VALUES(full_name);
INSERT INTO source_pitch(external_id,pitch_code,pitch_name,pitch_type,active)
VALUES ('PITCH-05','S05-01','San 5 so 01','FIVE_A_SIDE',TRUE)
ON DUPLICATE KEY UPDATE pitch_name=VALUES(pitch_name);
INSERT INTO source_booking(external_id,customer_id,pitch_id,start_at,end_at,status)
SELECT 'BOOK-9001',c.customer_id,p.pitch_id,'2027-01-10 10:00:00','2027-01-10 11:00:00','REQUESTED'
FROM source_customer c JOIN source_pitch p
WHERE c.external_id='CUS-1001' AND p.external_id='PITCH-05'
ON DUPLICATE KEY UPDATE status=VALUES(status);
