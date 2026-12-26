-- =====================================================================
-- 04_Previous_Campaign_Analysis.sql  -  Previous Campaign Analysis
-- Database: bank_marketing_analytics   |   Main table: client_contacts
-- Run 00_Schema_and_Import.sql and 00b_Validation.sql first.
-- All queries were run on MySQL 8.0 against the real bank-full.csv data.
-- Conversion rate = subscribers / clients contacted (term deposit subscription).
-- =====================================================================
USE bank_marketing_analytics;

-- ---------------------------------------------------------------------
-- Query 25. Previous campaign outcome
-- Business question: How does the outcome of the previous campaign relate to today's conversion?
-- SQL concepts: GROUP BY, window share
-- Output columns: prev_outcome, clients, share_of_clients_pct, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT prev_outcome,
       COUNT(*)                                          AS clients,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)  AS share_of_clients_pct,
       SUM(subscribed)                                   AS subscribers,
       ROUND(100 * AVG(subscribed), 2)                   AS conversion_rate_pct
FROM client_contacts
GROUP BY prev_outcome
ORDER BY conversion_rate_pct DESC;

-- ---------------------------------------------------------------------
-- Query 26. New clients vs previously contacted
-- Business question: Do previously contacted clients convert better than new ones?
-- SQL concepts: IF(), scalar subquery
-- Output columns: segment label, clients, subscribers, conversion_rate_pct, pts_vs_overall
-- ---------------------------------------------------------------------
SELECT IF(prev_contacted = 1, 'Previously contacted', 'Not contacted before') AS contact_history,
       COUNT(*)                          AS clients,
       SUM(subscribed)                   AS subscribers,
       ROUND(100 * AVG(subscribed), 2)   AS conversion_rate_pct,
       ROUND(100 * AVG(subscribed)
             - (SELECT 100 * AVG(subscribed) FROM client_contacts), 2) AS pts_vs_overall
FROM client_contacts
GROUP BY IF(prev_contacted = 1, 'Previously contacted', 'Not contacted before')
ORDER BY conversion_rate_pct DESC;

-- ---------------------------------------------------------------------
-- Query 27. Conversion by number of earlier contacts
-- Business question: Does the number of contacts before this campaign matter?
-- SQL concepts: CASE WHEN, BETWEEN, ORDER BY MIN()
-- Output columns: earlier_contacts, clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT CASE WHEN prev_contacts = 0 THEN '0'
            WHEN prev_contacts = 1 THEN '1'
            WHEN prev_contacts = 2 THEN '2'
            WHEN prev_contacts BETWEEN 3 AND 5 THEN '3-5'
            ELSE '6+' END AS earlier_contacts,
       COUNT(*)                        AS clients,
       SUM(subscribed)                 AS subscribers,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
FROM client_contacts
GROUP BY earlier_contacts
ORDER BY MIN(prev_contacts);

-- ---------------------------------------------------------------------
-- Query 28. Recency of last contact (pdays)
-- Business question: Among previously contacted clients, does recency of the last contact matter?
-- SQL concepts: WHERE filter + CASE bucketing, NULL-safe pdays_clean
-- Output columns: days_since_last_contact, clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT CASE WHEN pdays_clean <= 90  THEN '1. 1-90 days'
            WHEN pdays_clean <= 180 THEN '2. 91-180 days'
            WHEN pdays_clean <= 365 THEN '3. 181-365 days'
            ELSE                         '4. Over 365 days' END AS days_since_last_contact,
       COUNT(*)                        AS clients,
       SUM(subscribed)                 AS subscribers,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
FROM client_contacts
WHERE prev_contacted = 1
GROUP BY days_since_last_contact
ORDER BY days_since_last_contact;

-- ---------------------------------------------------------------------
-- Query 29. Jobs among previous-success clients
-- Business question: Among clients whose previous campaign succeeded, which jobs convert best? (groups under 30 clients hidden)
-- SQL concepts: WHERE + GROUP BY + HAVING for minimum sample size
-- Output columns: job, clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT job,
       COUNT(*)                        AS clients,
       SUM(subscribed)                 AS subscribers,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
FROM client_contacts
WHERE prev_outcome = 'success'
GROUP BY job
HAVING COUNT(*) >= 30
ORDER BY conversion_rate_pct DESC;

-- ---------------------------------------------------------------------
-- Query 30. Age group x previous outcome matrix
-- Business question: What is the conversion rate for each age group within each previous outcome? (pivot)
-- SQL concepts: Conditional aggregation (manual pivot), NULLIF to avoid divide-by-zero
-- Output columns: age_group, rate_prev_success, rate_prev_failure, rate_prev_other, rate_prev_unknown
-- ---------------------------------------------------------------------
SELECT age_group,
       ROUND(100 * SUM(subscribed = 1 AND prev_outcome = 'success') / NULLIF(SUM(prev_outcome = 'success'), 0), 1) AS rate_prev_success,
       ROUND(100 * SUM(subscribed = 1 AND prev_outcome = 'failure') / NULLIF(SUM(prev_outcome = 'failure'), 0), 1) AS rate_prev_failure,
       ROUND(100 * SUM(subscribed = 1 AND prev_outcome = 'other')   / NULLIF(SUM(prev_outcome = 'other'), 0),   1) AS rate_prev_other,
       ROUND(100 * SUM(subscribed = 1 AND prev_outcome = 'unknown') / NULLIF(SUM(prev_outcome = 'unknown'), 0), 1) AS rate_prev_unknown
FROM client_contacts
GROUP BY age_group
ORDER BY age_group;
