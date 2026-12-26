-- =====================================================================
-- 03_Campaign_Timing_and_Channel.sql  -  Campaign Timing and Channel
-- Database: bank_marketing_analytics   |   Main table: client_contacts
-- Run 00_Schema_and_Import.sql and 00b_Validation.sql first.
-- All queries were run on MySQL 8.0 against the real bank-full.csv data.
-- Conversion rate = subscribers / clients contacted (term deposit subscription).
-- =====================================================================
USE bank_marketing_analytics;

-- ---------------------------------------------------------------------
-- Query 17. Conversion by calendar month
-- Business question: In which calendar months does the campaign convert best?
-- SQL concepts: FIELD() for calendar order
-- Output columns: contact_month, clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT contact_month,
       COUNT(*)                        AS clients,
       SUM(subscribed)                 AS subscribers,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
FROM client_contacts
GROUP BY contact_month
ORDER BY FIELD(contact_month, 'jan','feb','mar','apr','may','jun',
                              'jul','aug','sep','oct','nov','dec');

-- ---------------------------------------------------------------------
-- Query 18. Monthly trend (chronological)
-- Business question: How did monthly volume and conversion evolve from May 2008 to Nov 2010?
-- SQL concepts: DATE_FORMAT, time-series GROUP BY
-- Output columns: year_month_key, clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT DATE_FORMAT(call_date, '%Y-%m') AS year_month_key,
       COUNT(*)                        AS clients,
       SUM(subscribed)                 AS subscribers,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
FROM client_contacts
GROUP BY DATE_FORMAT(call_date, '%Y-%m')
ORDER BY year_month_key;

-- ---------------------------------------------------------------------
-- Query 19. Conversion by part of month
-- Business question: Does the day of the month (start / middle / end) matter?
-- SQL concepts: CASE WHEN bucketing, GROUP BY alias
-- Output columns: part_of_month, clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT CASE WHEN contact_day <= 10 THEN '1. Day 1-10'
            WHEN contact_day <= 20 THEN '2. Day 11-20'
            ELSE                        '3. Day 21-31' END AS part_of_month,
       COUNT(*)                        AS clients,
       SUM(subscribed)                 AS subscribers,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
FROM client_contacts
GROUP BY part_of_month
ORDER BY part_of_month;

-- ---------------------------------------------------------------------
-- Query 20. Conversion by weekday
-- Business question: Which weekdays convert best? (uses the derived call_date)
-- SQL concepts: DAYNAME, DAYOFWEEK, date functions
-- Output columns: weekday_name, clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT DAYNAME(call_date)             AS weekday_name,
       COUNT(*)                        AS clients,
       SUM(subscribed)                 AS subscribers,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
FROM client_contacts
GROUP BY DAYNAME(call_date), DAYOFWEEK(call_date)
ORDER BY DAYOFWEEK(call_date);

-- ---------------------------------------------------------------------
-- Query 21. Conversion by call duration band
-- Business question: How does conversion vary with call length? (descriptive only; duration is known only after the call)
-- SQL concepts: CASE WHEN bucketing
-- Output columns: duration_band, clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT CASE WHEN call_duration_sec <  60 THEN '1. Under 1 min'
            WHEN call_duration_sec < 180 THEN '2. 1-3 min'
            WHEN call_duration_sec < 300 THEN '3. 3-5 min'
            WHEN call_duration_sec < 600 THEN '4. 5-10 min'
            ELSE                              '5. 10+ min' END AS duration_band,
       COUNT(*)                        AS clients,
       SUM(subscribed)                 AS subscribers,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
FROM client_contacts
GROUP BY duration_band
ORDER BY duration_band;

-- ---------------------------------------------------------------------
-- Query 22. Month volume share vs subscriber share
-- Business question: Are the busiest months also the most productive?
-- SQL concepts: SUM() OVER () on aggregates, share calculations
-- Output columns: contact_month, clients, share_of_contacts_pct, share_of_subscribers_pct, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT contact_month,
       COUNT(*)                                                    AS clients,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)            AS share_of_contacts_pct,
       ROUND(100 * SUM(subscribed) / SUM(SUM(subscribed)) OVER (), 2) AS share_of_subscribers_pct,
       ROUND(100 * AVG(subscribed), 2)                             AS conversion_rate_pct
FROM client_contacts
GROUP BY contact_month
ORDER BY FIELD(contact_month, 'jan','feb','mar','apr','may','jun',
                              'jul','aug','sep','oct','nov','dec');

-- ---------------------------------------------------------------------
-- Query 23. Unknown contact type by month (data quality)
-- Business question: In which months is the contact channel not recorded?
-- SQL concepts: Conditional aggregation with boolean expressions
-- Output columns: contact_month, clients, unknown_channel, unknown_channel_pct
-- ---------------------------------------------------------------------
SELECT contact_month,
       COUNT(*)                                             AS clients,
       SUM(contact_type = 'unknown')                        AS unknown_channel,
       ROUND(100 * SUM(contact_type = 'unknown') / COUNT(*), 1) AS unknown_channel_pct
FROM client_contacts
GROUP BY contact_month
ORDER BY unknown_channel_pct DESC;

-- ---------------------------------------------------------------------
-- Query 24. Same month, different years
-- Business question: Is the monthly pattern real seasonality, or just a difference between years? (rate and client count per year)
-- SQL concepts: Conditional aggregation pivot (month x year), NULLIF to avoid divide-by-zero
-- Output columns: contact_month, clients_2008, rate_2008_pct, clients_2009, rate_2009_pct, clients_2010, rate_2010_pct
-- ---------------------------------------------------------------------
SELECT contact_month,
       SUM(campaign_year = 2008)                                    AS clients_2008,
       ROUND(100 * SUM(subscribed = 1 AND campaign_year = 2008) / NULLIF(SUM(campaign_year = 2008), 0), 1) AS rate_2008_pct,
       SUM(campaign_year = 2009)                                    AS clients_2009,
       ROUND(100 * SUM(subscribed = 1 AND campaign_year = 2009) / NULLIF(SUM(campaign_year = 2009), 0), 1) AS rate_2009_pct,
       SUM(campaign_year = 2010)                                    AS clients_2010,
       ROUND(100 * SUM(subscribed = 1 AND campaign_year = 2010) / NULLIF(SUM(campaign_year = 2010), 0), 1) AS rate_2010_pct
FROM client_contacts
GROUP BY contact_month
ORDER BY FIELD(contact_month, 'jan','feb','mar','apr','may','jun',
                              'jul','aug','sep','oct','nov','dec');
