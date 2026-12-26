-- =====================================================================
-- 05_Contact_Effort_Analysis.sql  -  Contact Effort Analysis
-- Database: bank_marketing_analytics   |   Main table: client_contacts
-- Run 00_Schema_and_Import.sql and 00b_Validation.sql first.
-- All queries were run on MySQL 8.0 against the real bank-full.csv data.
-- Conversion rate = subscribers / clients contacted (term deposit subscription).
-- =====================================================================
USE bank_marketing_analytics;

-- ---------------------------------------------------------------------
-- Query 31. Conversion by number of contacts in this campaign
-- Business question: Does calling the same client again and again keep paying off?
-- SQL concepts: CASE WHEN, CAST, ORDER BY MIN()
-- Output columns: contacts_in_campaign, clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT CASE WHEN campaign_contacts BETWEEN 1 AND 5 THEN CAST(campaign_contacts AS CHAR)
            WHEN campaign_contacts BETWEEN 6 AND 10 THEN '6-10'
            ELSE '11+' END AS contacts_in_campaign,
       COUNT(*)                        AS clients,
       SUM(subscribed)                 AS subscribers,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
FROM client_contacts
GROUP BY contacts_in_campaign
ORDER BY MIN(campaign_contacts);

-- ---------------------------------------------------------------------
-- Query 32. Contacts needed per subscription, by month
-- Business question: How many contact attempts does it take to win one subscription in each month?
-- SQL concepts: SUM of effort vs outcome, NULLIF
-- Output columns: contact_month, contact_attempts, subscribers, attempts_per_subscription
-- ---------------------------------------------------------------------
SELECT contact_month,
       SUM(campaign_contacts)                                     AS contact_attempts,
       SUM(subscribed)                                            AS subscribers,
       ROUND(SUM(campaign_contacts) / NULLIF(SUM(subscribed), 0), 1) AS attempts_per_subscription
FROM client_contacts
GROUP BY contact_month
ORDER BY FIELD(contact_month, 'jan','feb','mar','apr','may','jun',
                              'jul','aug','sep','oct','nov','dec');

-- ---------------------------------------------------------------------
-- Query 33. Share of effort spent on 6+ contact clients
-- Business question: How much of the total calling effort goes to clients contacted 6 or more times, and what do they yield?
-- SQL concepts: Window over aggregate, effort-vs-yield analysis
-- Output columns: effort_group, clients, contact_attempts, share_of_attempts_pct, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT IF(campaign_contacts >= 6, '6+ contacts', '1-5 contacts') AS effort_group,
       COUNT(*)                                                  AS clients,
       SUM(campaign_contacts)                                    AS contact_attempts,
       ROUND(100 * SUM(campaign_contacts) / SUM(SUM(campaign_contacts)) OVER (), 2) AS share_of_attempts_pct,
       SUM(subscribed)                                           AS subscribers,
       ROUND(100 * AVG(subscribed), 2)                           AS conversion_rate_pct
FROM client_contacts
GROUP BY effort_group;

-- ---------------------------------------------------------------------
-- Query 34. Cumulative share of subscribers by contact number
-- Business question: What share of all subscribers was already won by the 1st, 2nd, 3rd ... contact?
-- SQL concepts: CTE, running total with SUM() OVER (ORDER BY), cumulative %
-- Output columns: n_contacts, clients, subscribers, cum_subscribers, cum_share_of_subscribers_pct
-- ---------------------------------------------------------------------
WITH by_contact AS (
    SELECT campaign_contacts AS n_contacts,
           COUNT(*)          AS clients,
           SUM(subscribed)   AS subscribers
    FROM client_contacts
    GROUP BY campaign_contacts
),
cumulative AS (
    SELECT n_contacts, clients, subscribers,
           SUM(subscribers) OVER (ORDER BY n_contacts) AS cum_subscribers,
           ROUND(100 * SUM(subscribers) OVER (ORDER BY n_contacts)
                 / SUM(subscribers) OVER (), 2)        AS cum_share_of_subscribers_pct
    FROM by_contact
)
SELECT *
FROM cumulative
WHERE n_contacts <= 10
ORDER BY n_contacts;

-- ---------------------------------------------------------------------
-- Query 35. Effort efficiency ranking by job
-- Business question: Which job segments need the fewest contact attempts per subscription?
-- SQL concepts: RANK() over an aggregate expression
-- Output columns: job, clients, avg_contacts, attempts_per_subscription, efficiency_rank
-- ---------------------------------------------------------------------
SELECT job,
       COUNT(*)                                                      AS clients,
       ROUND(AVG(campaign_contacts), 2)                              AS avg_contacts,
       ROUND(SUM(campaign_contacts) / NULLIF(SUM(subscribed), 0), 1) AS attempts_per_subscription,
       RANK() OVER (ORDER BY SUM(campaign_contacts) / NULLIF(SUM(subscribed), 0)) AS efficiency_rank
FROM client_contacts
GROUP BY job
ORDER BY efficiency_rank;
