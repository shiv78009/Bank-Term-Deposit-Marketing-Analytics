-- =====================================================================
-- 02_Customer_Segment_Analysis.sql  -  Customer Segment Analysis
-- Database: bank_marketing_analytics   |   Main table: client_contacts
-- Run 00_Schema_and_Import.sql and 00b_Validation.sql first.
-- All queries were run on MySQL 8.0 against the real bank-full.csv data.
-- Conversion rate = subscribers / clients contacted (term deposit subscription).
-- =====================================================================
USE bank_marketing_analytics;

-- ---------------------------------------------------------------------
-- Query 9. Conversion by job
-- Business question: Which job categories convert best and worst?
-- SQL concepts: GROUP BY, scalar subquery, AVG of 0/1 flag
-- Output columns: segment label, clients, subscribers, conversion_rate_pct, pts_vs_overall
-- ---------------------------------------------------------------------
SELECT job AS job,
       COUNT(*)                          AS clients,
       SUM(subscribed)                   AS subscribers,
       ROUND(100 * AVG(subscribed), 2)   AS conversion_rate_pct,
       ROUND(100 * AVG(subscribed)
             - (SELECT 100 * AVG(subscribed) FROM client_contacts), 2) AS pts_vs_overall
FROM client_contacts
GROUP BY job
ORDER BY conversion_rate_pct DESC;

-- ---------------------------------------------------------------------
-- Query 10. Conversion by age group
-- Business question: Which age groups convert best?
-- SQL concepts: GROUP BY derived column, scalar subquery
-- Output columns: segment label, clients, subscribers, conversion_rate_pct, pts_vs_overall
-- ---------------------------------------------------------------------
SELECT age_group AS age_group,
       COUNT(*)                          AS clients,
       SUM(subscribed)                   AS subscribers,
       ROUND(100 * AVG(subscribed), 2)   AS conversion_rate_pct,
       ROUND(100 * AVG(subscribed)
             - (SELECT 100 * AVG(subscribed) FROM client_contacts), 2) AS pts_vs_overall
FROM client_contacts
GROUP BY age_group
ORDER BY age_group;

-- ---------------------------------------------------------------------
-- Query 11. Conversion by marital status
-- Business question: Does conversion differ by marital status? (descriptive only)
-- SQL concepts: GROUP BY, scalar subquery
-- Output columns: segment label, clients, subscribers, conversion_rate_pct, pts_vs_overall
-- ---------------------------------------------------------------------
SELECT marital AS marital,
       COUNT(*)                          AS clients,
       SUM(subscribed)                   AS subscribers,
       ROUND(100 * AVG(subscribed), 2)   AS conversion_rate_pct,
       ROUND(100 * AVG(subscribed)
             - (SELECT 100 * AVG(subscribed) FROM client_contacts), 2) AS pts_vs_overall
FROM client_contacts
GROUP BY marital
ORDER BY conversion_rate_pct DESC;

-- ---------------------------------------------------------------------
-- Query 12. Conversion by education
-- Business question: Does conversion differ by education level?
-- SQL concepts: GROUP BY, scalar subquery
-- Output columns: segment label, clients, subscribers, conversion_rate_pct, pts_vs_overall
-- ---------------------------------------------------------------------
SELECT education AS education,
       COUNT(*)                          AS clients,
       SUM(subscribed)                   AS subscribers,
       ROUND(100 * AVG(subscribed), 2)   AS conversion_rate_pct,
       ROUND(100 * AVG(subscribed)
             - (SELECT 100 * AVG(subscribed) FROM client_contacts), 2) AS pts_vs_overall
FROM client_contacts
GROUP BY education
ORDER BY conversion_rate_pct DESC;

-- ---------------------------------------------------------------------
-- Query 13. Conversion by balance band
-- Business question: Do clients with higher balances convert more?
-- SQL concepts: GROUP BY derived band, scalar subquery
-- Output columns: segment label, clients, subscribers, conversion_rate_pct, pts_vs_overall
-- ---------------------------------------------------------------------
SELECT balance_band AS balance_band,
       COUNT(*)                          AS clients,
       SUM(subscribed)                   AS subscribers,
       ROUND(100 * AVG(subscribed), 2)   AS conversion_rate_pct,
       ROUND(100 * AVG(subscribed)
             - (SELECT 100 * AVG(subscribed) FROM client_contacts), 2) AS pts_vs_overall
FROM client_contacts
GROUP BY balance_band
ORDER BY balance_band;

-- ---------------------------------------------------------------------
-- Query 14. Conversion by housing loan status
-- Business question: Do clients with a housing loan convert differently?
-- SQL concepts: IF(), GROUP BY expression
-- Output columns: segment label, clients, subscribers, conversion_rate_pct, pts_vs_overall
-- ---------------------------------------------------------------------
SELECT IF(housing_loan = 1, 'Has housing loan', 'No housing loan') AS housing_loan_status,
       COUNT(*)                          AS clients,
       SUM(subscribed)                   AS subscribers,
       ROUND(100 * AVG(subscribed), 2)   AS conversion_rate_pct,
       ROUND(100 * AVG(subscribed)
             - (SELECT 100 * AVG(subscribed) FROM client_contacts), 2) AS pts_vs_overall
FROM client_contacts
GROUP BY IF(housing_loan = 1, 'Has housing loan', 'No housing loan')
ORDER BY conversion_rate_pct DESC;

-- ---------------------------------------------------------------------
-- Query 15. Conversion by personal loan status
-- Business question: Do clients with a personal loan convert differently?
-- SQL concepts: IF(), GROUP BY expression
-- Output columns: segment label, clients, subscribers, conversion_rate_pct, pts_vs_overall
-- ---------------------------------------------------------------------
SELECT IF(personal_loan = 1, 'Has personal loan', 'No personal loan') AS personal_loan_status,
       COUNT(*)                          AS clients,
       SUM(subscribed)                   AS subscribers,
       ROUND(100 * AVG(subscribed), 2)   AS conversion_rate_pct,
       ROUND(100 * AVG(subscribed)
             - (SELECT 100 * AVG(subscribed) FROM client_contacts), 2) AS pts_vs_overall
FROM client_contacts
GROUP BY IF(personal_loan = 1, 'Has personal loan', 'No personal loan')
ORDER BY conversion_rate_pct DESC;

-- ---------------------------------------------------------------------
-- Query 16. Conversion by credit default flag
-- Business question: How do clients flagged 'credit in default' convert? (very small group, read with care)
-- SQL concepts: IF(), GROUP BY expression
-- Output columns: segment label, clients, subscribers, conversion_rate_pct, pts_vs_overall
-- ---------------------------------------------------------------------
SELECT IF(credit_default = 1, 'Credit in default', 'No default') AS credit_default_status,
       COUNT(*)                          AS clients,
       SUM(subscribed)                   AS subscribers,
       ROUND(100 * AVG(subscribed), 2)   AS conversion_rate_pct,
       ROUND(100 * AVG(subscribed)
             - (SELECT 100 * AVG(subscribed) FROM client_contacts), 2) AS pts_vs_overall
FROM client_contacts
GROUP BY IF(credit_default = 1, 'Credit in default', 'No default')
ORDER BY conversion_rate_pct DESC;
