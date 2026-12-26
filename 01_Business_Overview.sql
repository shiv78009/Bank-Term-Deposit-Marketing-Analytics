-- =====================================================================
-- 01_Business_Overview.sql  -  Business Overview
-- Database: bank_marketing_analytics   |   Main table: client_contacts
-- Run 00_Schema_and_Import.sql and 00b_Validation.sql first.
-- All queries were run on MySQL 8.0 against the real bank-full.csv data.
-- Conversion rate = subscribers / clients contacted (term deposit subscription).
-- =====================================================================
USE bank_marketing_analytics;

-- ---------------------------------------------------------------------
-- Query 1. Total clients contacted
-- Business question: How many clients were contacted in the campaign?
-- SQL concepts: COUNT(*)
-- Output columns: total_clients_contacted
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS total_clients_contacted
FROM client_contacts;

-- ---------------------------------------------------------------------
-- Query 2. Clients who subscribed
-- Business question: How many clients subscribed to the term deposit?
-- SQL concepts: COUNT, WHERE filter
-- Output columns: subscribed_clients
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS subscribed_clients
FROM client_contacts
WHERE subscribed = 1;

-- ---------------------------------------------------------------------
-- Query 3. Clients who did not subscribe
-- Business question: How many clients did not subscribe?
-- SQL concepts: COUNT, WHERE filter
-- Output columns: not_subscribed_clients
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS not_subscribed_clients
FROM client_contacts
WHERE subscribed = 0;

-- ---------------------------------------------------------------------
-- Query 4. Overall conversion rate
-- Business question: What percentage of contacted clients subscribed (the main KPI)?
-- SQL concepts: SUM on a 0/1 flag, ROUND, ratio KPI
-- Output columns: total_clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT COUNT(*)                                  AS total_clients,
       SUM(subscribed)                           AS subscribers,
       ROUND(100 * SUM(subscribed) / COUNT(*), 2) AS conversion_rate_pct
FROM client_contacts;

-- ---------------------------------------------------------------------
-- Query 5. Average balance and age: subscribers vs others
-- Business question: Do subscribers differ from non-subscribers in average balance and age?
-- SQL concepts: GROUP BY WITH ROLLUP, GROUPING(), nested IF, AVG
-- Output columns: outcome, clients, avg_balance_eur, avg_age
-- ---------------------------------------------------------------------
SELECT IF(GROUPING(subscribed) = 1, 'All clients',
          IF(subscribed = 1, 'Subscribed', 'Not subscribed')) AS outcome,
       COUNT(*)               AS clients,
       ROUND(AVG(balance), 0) AS avg_balance_eur,
       ROUND(AVG(age), 1)     AS avg_age
FROM client_contacts
GROUP BY subscribed WITH ROLLUP;

-- ---------------------------------------------------------------------
-- Query 6. Average call duration and contacts: subscribers vs others
-- Business question: How long are calls and how many contacts were made for subscribers vs non-subscribers?
-- SQL concepts: AVG, GROUP BY on a flag, IF()
-- Output columns: outcome, avg_call_duration_sec, avg_contacts_this_campaign
-- ---------------------------------------------------------------------
SELECT IF(subscribed = 1, 'Subscribed', 'Not subscribed') AS outcome,
       ROUND(AVG(call_duration_sec), 0)  AS avg_call_duration_sec,
       ROUND(AVG(campaign_contacts), 2)  AS avg_contacts_this_campaign
FROM client_contacts
GROUP BY subscribed;

-- ---------------------------------------------------------------------
-- Query 7. Contact channel distribution
-- Business question: How are clients spread across contact channels and how does each channel convert?
-- SQL concepts: Window function over an aggregate: SUM(COUNT(*)) OVER ()
-- Output columns: contact_type, clients, share_of_clients_pct, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT contact_type,
       COUNT(*)                                          AS clients,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)  AS share_of_clients_pct,
       SUM(subscribed)                                   AS subscribers,
       ROUND(100 * AVG(subscribed), 2)                   AS conversion_rate_pct
FROM client_contacts
GROUP BY contact_type
ORDER BY clients DESC;

-- ---------------------------------------------------------------------
-- Query 8. Campaign summary by year
-- Business question: How did volume and conversion move across 2008, 2009 and 2010?
-- SQL concepts: GROUP BY, MIN/MAX on DATE, derived year
-- Output columns: campaign_year, clients, subscribers, conversion_rate_pct, first_call, last_call
-- ---------------------------------------------------------------------
SELECT campaign_year,
       COUNT(*)                        AS clients,
       SUM(subscribed)                 AS subscribers,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct,
       MIN(call_date)                  AS first_call,
       MAX(call_date)                  AS last_call
FROM client_contacts
GROUP BY campaign_year
ORDER BY campaign_year;
