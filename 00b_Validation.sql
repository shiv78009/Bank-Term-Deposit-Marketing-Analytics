-- =====================================================================
-- 00b_Validation.sql  -  run AFTER 00_Schema_and_Import.sql
-- Do NOT start the analysis until every check below passes.
-- =====================================================================
USE bank_marketing_analytics;

-- V1: row counts must match the CSV (45,211 data rows) and each other
SELECT 'stg_bank_full' AS tbl, COUNT(*) AS row_count FROM stg_bank_full
UNION ALL
SELECT 'client_contacts', COUNT(*) FROM client_contacts;

-- V2: no NULLs in columns that must be complete (expect 0 everywhere)
SELECT
  SUM(age IS NULL) AS null_age, SUM(job IS NULL) AS null_job,
  SUM(balance IS NULL) AS null_balance, SUM(call_date IS NULL) AS null_call_date,
  SUM(subscribed IS NULL) AS null_target
FROM client_contacts;

-- V3: target split must match the raw file (expect 39,922 no / 5,289 yes)
SELECT y, COUNT(*) AS cnt FROM stg_bank_full GROUP BY y;
SELECT subscribed, COUNT(*) AS cnt FROM client_contacts GROUP BY subscribed;

-- V4: schema check (data types)
DESCRIBE client_contacts;

-- V5: derived dates - range and year split (expect May-2008 to Nov-2010)
SELECT MIN(call_date) AS first_call, MAX(call_date) AS last_call,
       COUNT(DISTINCT campaign_year) AS years
FROM client_contacts;

-- V6: calls on weekends (sanity test of the derived year; see Data_Cleaning.md)
SELECT DAYNAME(call_date) AS weekday_name, COUNT(*) AS cnt
FROM client_contacts GROUP BY DAYNAME(call_date), DAYOFWEEK(call_date)
ORDER BY DAYOFWEEK(call_date);

-- V7: consistency between pdays and previous
SELECT
  SUM(prev_contacted = 0 AND prev_contacts > 0) AS never_contacted_but_prev_gt0,
  SUM(prev_contacted = 1 AND prev_contacts = 0) AS contacted_but_prev_eq0,
  SUM(prev_outcome = 'unknown' AND prev_contacts > 0) AS unknown_outcome_but_prev_gt0
FROM client_contacts;

-- V8: duplicate check (whole-row duplicates, ignoring row_id). Expect 0.
SELECT COUNT(*) AS duplicate_groups FROM (
  SELECT age, job, marital, education, credit_default, balance, housing, loan,
         contact, day, month, duration, campaign, pdays, previous, poutcome, y
  FROM stg_bank_full
  GROUP BY age, job, marital, education, credit_default, balance, housing, loan,
           contact, day, month, duration, campaign, pdays, previous, poutcome, y
  HAVING COUNT(*) > 1) d;

-- V9: category values present (compare with bank-names.txt)
SELECT 'job' AS col, job AS val, COUNT(*) AS cnt FROM client_contacts GROUP BY job
UNION ALL SELECT 'education', education, COUNT(*) FROM client_contacts GROUP BY education
UNION ALL SELECT 'contact_type', contact_type, COUNT(*) FROM client_contacts GROUP BY contact_type
UNION ALL SELECT 'prev_outcome', prev_outcome, COUNT(*) FROM client_contacts GROUP BY prev_outcome;
