-- =====================================================================
-- 00_Schema_and_Import.sql
-- Project  : Bank Term Deposit Marketing & Customer Conversion Analytics
-- Database : MySQL 8.0+
-- Source   : UCI Bank Marketing dataset, file bank-full.csv (45,211 rows)
-- Run order: run this whole file first, then the validation file.
-- =====================================================================

DROP DATABASE IF EXISTS bank_marketing_analytics;
CREATE DATABASE bank_marketing_analytics
  CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE bank_marketing_analytics;

-- ---------------------------------------------------------------------
-- STEP 1: STAGING TABLE (raw copy of the CSV, nothing is cleaned here)
-- NOTE: the CSV column "default" is a reserved word in SQL, so it is
--       loaded as credit_default. The CSV has NO customer id, so we add
--       row_id (AUTO_INCREMENT). The file is ordered by date, so row_id
--       also preserves the original time order.
-- ---------------------------------------------------------------------
CREATE TABLE stg_bank_full (
  row_id          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  age             SMALLINT,
  job             VARCHAR(20),
  marital         VARCHAR(20),
  education       VARCHAR(20),
  credit_default  VARCHAR(5),
  balance         INT,
  housing         VARCHAR(5),
  loan            VARCHAR(5),
  contact         VARCHAR(20),
  day             SMALLINT,
  month           VARCHAR(5),
  duration        INT,
  campaign        INT,
  pdays           INT,
  previous        INT,
  poutcome        VARCHAR(20),
  y               VARCHAR(5),
  PRIMARY KEY (row_id)
) ENGINE=InnoDB;

-- !! CHANGE THE PATH below to where bank-full.csv is on YOUR computer.
-- Windows needs forward slashes, e.g. 'C:/BankProject/Dataset/bank-full.csv'
-- If you get error 3948 / 2068 (local infile), see Documentation/Data_Cleaning.md
-- (section "LOAD DATA errors") or use the Table Data Import Wizard instead.
LOAD DATA LOCAL INFILE 'C:/BankProject/Dataset/bank-full.csv'
INTO TABLE stg_bank_full
FIELDS TERMINATED BY ';' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(age, job, marital, education, credit_default, balance, housing, loan,
 contact, day, month, duration, campaign, pdays, previous, poutcome, y);

-- ---------------------------------------------------------------------
-- STEP 2: CLEAN ANALYTICAL TABLE (one row = one client contact record)
-- ---------------------------------------------------------------------
CREATE TABLE client_contacts (
  row_id             INT UNSIGNED NOT NULL,
  age                TINYINT UNSIGNED NOT NULL,
  age_group          VARCHAR(10)  NOT NULL,
  job                VARCHAR(20)  NOT NULL,
  marital            VARCHAR(20)  NOT NULL,
  education          VARCHAR(20)  NOT NULL,
  credit_default     TINYINT(1)   NOT NULL,           -- 1 = yes, 0 = no
  balance            INT          NOT NULL,           -- avg yearly balance in euros (can be negative)
  balance_band       VARCHAR(20)  NOT NULL,
  housing_loan       TINYINT(1)   NOT NULL,
  personal_loan      TINYINT(1)   NOT NULL,
  contact_type       VARCHAR(20)  NOT NULL,           -- cellular / telephone / unknown
  contact_day        TINYINT UNSIGNED NOT NULL,
  contact_month      CHAR(3)      NOT NULL,
  campaign_year      SMALLINT     NOT NULL,           -- DERIVED (see Data_Cleaning.md)
  call_date          DATE         NOT NULL,           -- DERIVED from year+month+day
  call_duration_sec  INT UNSIGNED NOT NULL,
  campaign_contacts  SMALLINT UNSIGNED NOT NULL,      -- contacts in THIS campaign incl. last
  prev_contacts      SMALLINT UNSIGNED NOT NULL,      -- contacts BEFORE this campaign
  prev_contacted     TINYINT(1)   NOT NULL,           -- 1 if pdays <> -1
  pdays_clean        SMALLINT     NULL,               -- NULL when never contacted (raw -1)
  prev_outcome       VARCHAR(10)  NOT NULL,           -- failure / success / other / unknown
  subscribed         TINYINT(1)   NOT NULL,           -- 1 = subscribed term deposit
  PRIMARY KEY (row_id),
  CONSTRAINT chk_age        CHECK (age BETWEEN 18 AND 100),
  CONSTRAINT chk_subscribed CHECK (subscribed IN (0,1)),
  CONSTRAINT chk_month      CHECK (contact_month IN
     ('jan','feb','mar','apr','may','jun','jul','aug','sep','oct','nov','dec'))
) ENGINE=InnoDB;

-- Year is not in the file. The file is sorted by date (May 2008 -> Nov 2010),
-- so a NEW year starts whenever the month number goes backwards compared to
-- the previous row. LAG() finds that point, a running SUM() counts rollovers.
INSERT INTO client_contacts
WITH base AS (
  SELECT s.*,
         FIELD(s.month,'jan','feb','mar','apr','may','jun',
                       'jul','aug','sep','oct','nov','dec') AS month_no
  FROM stg_bank_full s
),
flagged AS (
  SELECT b.*,
         CASE WHEN month_no < LAG(month_no) OVER (ORDER BY row_id)
              THEN 1 ELSE 0 END AS new_year_flag
  FROM base b
),
yeared AS (
  SELECT f.*,
         2008 + SUM(new_year_flag) OVER (ORDER BY row_id
                                         ROWS UNBOUNDED PRECEDING) AS yr
  FROM flagged f
)
SELECT
  row_id,
  age,
  CASE WHEN age < 25 THEN '18-24'
       WHEN age < 35 THEN '25-34'
       WHEN age < 45 THEN '35-44'
       WHEN age < 55 THEN '45-54'
       WHEN age < 65 THEN '55-64'
       ELSE '65+' END,
  job, marital, education,
  (credit_default = 'yes'),
  balance,
  CASE WHEN balance < 0     THEN '1. Negative'
       WHEN balance < 500   THEN '2. 0-499'
       WHEN balance < 2000  THEN '3. 500-1,999'
       WHEN balance < 5000  THEN '4. 2,000-4,999'
       ELSE                      '5. 5,000+' END,
  (housing = 'yes'),
  (loan = 'yes'),
  contact,
  day,
  month,
  yr,
  STR_TO_DATE(CONCAT(yr,'-',month_no,'-',day), '%Y-%c-%e'),
  duration,
  campaign,
  previous,
  (pdays <> -1),
  NULLIF(pdays, -1),
  poutcome,
  (y = 'yes')
FROM yeared;

-- ---------------------------------------------------------------------
-- STEP 3: INDEXES (used by GROUP BY / WHERE in the analysis queries)
-- ---------------------------------------------------------------------
CREATE INDEX idx_cc_job        ON client_contacts (job);
CREATE INDEX idx_cc_month      ON client_contacts (campaign_year, contact_month);
CREATE INDEX idx_cc_subscribed ON client_contacts (subscribed);
CREATE INDEX idx_cc_prev       ON client_contacts (prev_outcome);
CREATE INDEX idx_cc_calldate   ON client_contacts (call_date);

-- ---------------------------------------------------------------------
-- STEP 4: SMALL LOOKUP TABLE (analyst-defined job grouping, used for a join)
-- This grouping is OUR OWN business grouping, not part of the source data.
-- ---------------------------------------------------------------------
CREATE TABLE dim_job_group (
  job        VARCHAR(20) NOT NULL PRIMARY KEY,
  job_group  VARCHAR(40) NOT NULL
) ENGINE=InnoDB;

INSERT INTO dim_job_group (job, job_group) VALUES
 ('admin.',        'Professional / Office'),
 ('management',    'Professional / Office'),
 ('technician',    'Professional / Office'),
 ('blue-collar',   'Services / Manual'),
 ('services',      'Services / Manual'),
 ('housemaid',     'Services / Manual'),
 ('entrepreneur',  'Business Owner / Self-employed'),
 ('self-employed', 'Business Owner / Self-employed'),
 ('retired',       'Not in workforce'),
 ('student',       'Not in workforce'),
 ('unemployed',    'Not in workforce'),
 ('unknown',       'Unknown');

ALTER TABLE client_contacts
  ADD CONSTRAINT fk_cc_job_group FOREIGN KEY (job) REFERENCES dim_job_group (job);
