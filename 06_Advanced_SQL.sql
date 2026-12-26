-- =====================================================================
-- 06_Advanced_SQL.sql  -  Advanced SQL
-- Database: bank_marketing_analytics   |   Main table: client_contacts
-- Run 00_Schema_and_Import.sql and 00b_Validation.sql first.
-- All queries were run on MySQL 8.0 against the real bank-full.csv data.
-- Conversion rate = subscribers / clients contacted (term deposit subscription).
-- =====================================================================
USE bank_marketing_analytics;

-- ---------------------------------------------------------------------
-- Query 36. RANK vs DENSE_RANK on job performance
-- Business question: How do jobs rank by conversion (rounded to whole %) and by volume? (shows how ties are treated)
-- SQL concepts: CTE, RANK(), DENSE_RANK()
-- Output columns: job, clients, conversion_rate_pct, rank_rounded_rate, dense_rank_rounded_rate, volume_rank
-- ---------------------------------------------------------------------
WITH job_perf AS (
    SELECT job,
           COUNT(*)                        AS clients,
           SUM(subscribed)                 AS subscribers,
           ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
    FROM client_contacts
    GROUP BY job
)
SELECT job, clients, conversion_rate_pct,
       RANK()       OVER (ORDER BY ROUND(conversion_rate_pct) DESC) AS rank_rounded_rate,
       DENSE_RANK() OVER (ORDER BY ROUND(conversion_rate_pct) DESC) AS dense_rank_rounded_rate,
       DENSE_RANK() OVER (ORDER BY clients DESC)                    AS volume_rank
FROM job_perf
ORDER BY conversion_rate_pct DESC;

-- ---------------------------------------------------------------------
-- Query 37. Top 3 jobs per education level
-- Business question: Within each education level, which 3 jobs convert best? (minimum 100 clients)
-- SQL concepts: CTE, ROW_NUMBER() with PARTITION BY, top-N per group, HAVING
-- Output columns: education, position, job, clients, conversion_rate_pct
-- ---------------------------------------------------------------------
WITH edu_job AS (
    SELECT education, job,
           COUNT(*)                        AS clients,
           ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
    FROM client_contacts
    GROUP BY education, job
    HAVING COUNT(*) >= 100
),
ranked AS (
    SELECT edu_job.*,
           ROW_NUMBER() OVER (PARTITION BY education
                              ORDER BY conversion_rate_pct DESC) AS rn
    FROM edu_job
)
SELECT education, rn AS position, job, clients, conversion_rate_pct
FROM ranked
WHERE rn <= 3
ORDER BY education, rn;

-- ---------------------------------------------------------------------
-- Query 38. Balance quintiles
-- Business question: If all clients are sorted by balance and split into 5 equal groups, how does conversion change?
-- SQL concepts: NTILE(), CTE, equal-size groups
-- Output columns: balance_quintile, clients, min_balance_eur, max_balance_eur, conversion_rate_pct
-- ---------------------------------------------------------------------
WITH quintiled AS (
    SELECT balance, subscribed,
           NTILE(5) OVER (ORDER BY balance, row_id) AS balance_quintile
    FROM client_contacts
)
SELECT balance_quintile,
       COUNT(*)                        AS clients,
       MIN(balance)                    AS min_balance_eur,
       MAX(balance)                    AS max_balance_eur,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
FROM quintiled
GROUP BY balance_quintile
ORDER BY balance_quintile;

-- ---------------------------------------------------------------------
-- Query 39. Month-over-month change and running total
-- Business question: How does conversion change month to month, and how do subscribers accumulate?
-- SQL concepts: CTE, LAG(), running SUM() OVER
-- Output columns: ym, clients, subscribers, conversion_rate_pct, prev_month_rate, change_pts, running_subscribers
-- ---------------------------------------------------------------------
WITH monthly AS (
    SELECT DATE_FORMAT(call_date, '%Y-%m') AS ym,
           COUNT(*)                        AS clients,
           SUM(subscribed)                 AS subscribers,
           ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
    FROM client_contacts
    GROUP BY DATE_FORMAT(call_date, '%Y-%m')
)
SELECT ym, clients, subscribers, conversion_rate_pct,
       LAG(conversion_rate_pct) OVER (ORDER BY ym)                        AS prev_month_rate,
       ROUND(conversion_rate_pct
             - LAG(conversion_rate_pct) OVER (ORDER BY ym), 2)            AS change_pts,
       SUM(subscribers) OVER (ORDER BY ym)                                AS running_subscribers
FROM monthly
ORDER BY ym;

-- ---------------------------------------------------------------------
-- Query 40. Job-education combinations above the average conversion rate
-- Business question: Which job + education combinations (200+ clients) beat the overall conversion rate?
-- SQL concepts: Subquery inside HAVING, multi-column GROUP BY
-- Output columns: job, education, clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT job, education,
       COUNT(*)                        AS clients,
       SUM(subscribed)                 AS subscribers,
       ROUND(100 * AVG(subscribed), 2) AS conversion_rate_pct
FROM client_contacts
GROUP BY job, education
HAVING COUNT(*) >= 200
   AND AVG(subscribed) > (SELECT AVG(subscribed) FROM client_contacts)
ORDER BY conversion_rate_pct DESC;

-- ---------------------------------------------------------------------
-- Query 41. Median vs average balance by job
-- Business question: Is the average balance misleading because of very large balances?
-- SQL concepts: Median using ROW_NUMBER + COUNT window, multiple CTEs, JOIN on CTEs
-- Output columns: job, avg_balance_eur, median_balance_eur
-- ---------------------------------------------------------------------
WITH ranked AS (
    SELECT job, balance,
           ROW_NUMBER() OVER (PARTITION BY job ORDER BY balance) AS rn,
           COUNT(*)     OVER (PARTITION BY job)                  AS cnt
    FROM client_contacts
),
medians AS (
    SELECT job, AVG(balance) AS median_balance
    FROM ranked
    WHERE rn IN (FLOOR((cnt + 1) / 2), CEIL((cnt + 1) / 2))
    GROUP BY job
),
averages AS (
    SELECT job, AVG(balance) AS avg_balance
    FROM client_contacts
    GROUP BY job
)
SELECT a.job,
       ROUND(a.avg_balance, 0)    AS avg_balance_eur,
       ROUND(m.median_balance, 0) AS median_balance_eur
FROM averages a
JOIN medians  m ON m.job = a.job
ORDER BY a.avg_balance DESC;

-- ---------------------------------------------------------------------
-- Query 42. Quarterly summary with date functions
-- Business question: How many clients, active call days and conversions per quarter?
-- SQL concepts: QUARTER, DATEDIFF, COUNT(DISTINCT), CONCAT
-- Output columns: campaign_quarter, clients, active_call_days, clients_per_active_day, days_span, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT CONCAT(campaign_year, '-Q', QUARTER(call_date))        AS campaign_quarter,
       COUNT(*)                                                AS clients,
       COUNT(DISTINCT call_date)                               AS active_call_days,
       ROUND(COUNT(*) / COUNT(DISTINCT call_date), 1)          AS clients_per_active_day,
       DATEDIFF(MAX(call_date), MIN(call_date)) + 1            AS days_span,
       ROUND(100 * AVG(subscribed), 2)                         AS conversion_rate_pct
FROM client_contacts
GROUP BY campaign_quarter
ORDER BY campaign_quarter;

-- ---------------------------------------------------------------------
-- Query 43. Engagement tiers using CASE logic
-- Business question: If we group clients into simple engagement tiers, which tiers hold the most subscribers?
-- SQL concepts: CTE, ordered CASE (mutually exclusive tiers), window share
-- Output columns: tier, clients, subscribers, conversion_rate_pct, share_of_all_subscribers_pct
-- ---------------------------------------------------------------------
WITH tiered AS (
    SELECT subscribed,
           CASE WHEN prev_outcome = 'success'                           THEN 'A. Previous campaign success'
                WHEN balance >= 2000 AND housing_loan = 0
                     AND personal_loan = 0                              THEN 'B. Higher balance, no loans'
                WHEN housing_loan = 1 OR personal_loan = 1              THEN 'C. Has a loan'
                ELSE                                                         'D. Other' END AS tier
    FROM client_contacts
)
SELECT tier,
       COUNT(*)                                                       AS clients,
       SUM(subscribed)                                                AS subscribers,
       ROUND(100 * AVG(subscribed), 2)                                AS conversion_rate_pct,
       ROUND(100 * SUM(subscribed) / SUM(SUM(subscribed)) OVER (), 2) AS share_of_all_subscribers_pct
FROM tiered
GROUP BY tier
ORDER BY tier;

-- ---------------------------------------------------------------------
-- Query 44. Job group via lookup table JOIN
-- Business question: Using the analyst-defined job groups, how do broader groups convert?
-- SQL concepts: INNER JOIN fact to lookup (many-to-one, no row duplication)
-- Output columns: job_group, clients, subscribers, conversion_rate_pct
-- ---------------------------------------------------------------------
SELECT g.job_group,
       COUNT(*)                        AS clients,
       SUM(c.subscribed)               AS subscribers,
       ROUND(100 * AVG(c.subscribed), 2) AS conversion_rate_pct
FROM client_contacts c
JOIN dim_job_group  g ON g.job = c.job
GROUP BY g.job_group
ORDER BY conversion_rate_pct DESC;

-- ---------------------------------------------------------------------
-- Query 45. Stability check: do the key patterns hold in every year?
-- Business question: Do the main segment patterns (previous success, housing loan, student/retired, 6+ contacts) hold in each campaign year?
-- SQL concepts: Conditional aggregation, segment-vs-rest comparison inside each year (controls for time)
-- Output columns: campaign_year, clients, overall_rate_pct, prev_success_rate, not_prev_success_rate, housing_loan_rate, no_housing_loan_rate, personal_loan_rate, no_personal_loan_rate, student_retired_rate, other_jobs_rate, age_65_plus_rate, under_65_rate, six_plus_contacts_rate, under_six_contacts_rate
-- ---------------------------------------------------------------------
SELECT campaign_year,
       COUNT(*)                                                                                   AS clients,
       ROUND(100 * AVG(subscribed), 1)                                                            AS overall_rate_pct,
       ROUND(100 * SUM(subscribed = 1 AND prev_outcome = 'success') / NULLIF(SUM(prev_outcome = 'success'), 0), 1) AS prev_success_rate,
       ROUND(100 * SUM(subscribed = 1 AND prev_outcome <> 'success') / SUM(prev_outcome <> 'success'), 1)          AS not_prev_success_rate,
       ROUND(100 * SUM(subscribed = 1 AND housing_loan = 1) / SUM(housing_loan = 1), 1)           AS housing_loan_rate,
       ROUND(100 * SUM(subscribed = 1 AND housing_loan = 0) / SUM(housing_loan = 0), 1)           AS no_housing_loan_rate,
       ROUND(100 * SUM(subscribed = 1 AND personal_loan = 1) / SUM(personal_loan = 1), 1)         AS personal_loan_rate,
       ROUND(100 * SUM(subscribed = 1 AND personal_loan = 0) / SUM(personal_loan = 0), 1)         AS no_personal_loan_rate,
       ROUND(100 * SUM(subscribed = 1 AND job IN ('student','retired')) / SUM(job IN ('student','retired')), 1)    AS student_retired_rate,
       ROUND(100 * SUM(subscribed = 1 AND job NOT IN ('student','retired')) / SUM(job NOT IN ('student','retired')), 1) AS other_jobs_rate,
       ROUND(100 * SUM(subscribed = 1 AND age >= 65) / NULLIF(SUM(age >= 65), 0), 1)               AS age_65_plus_rate,
       ROUND(100 * SUM(subscribed = 1 AND age < 65) / SUM(age < 65), 1)                           AS under_65_rate,
       ROUND(100 * SUM(subscribed = 1 AND campaign_contacts >= 6) / NULLIF(SUM(campaign_contacts >= 6), 0), 1)    AS six_plus_contacts_rate,
       ROUND(100 * SUM(subscribed = 1 AND campaign_contacts < 6) / SUM(campaign_contacts < 6), 1) AS under_six_contacts_rate
FROM client_contacts
GROUP BY campaign_year
ORDER BY campaign_year;

-- ---------------------------------------------------------------------
-- Query 46. Balance band by year
-- Business question: Does the 'higher balance -> higher conversion' pattern hold inside each campaign year?
-- SQL concepts: Conditional aggregation pivot (band x year), controls for the year effect
-- Output columns: balance_band, clients_2008, rate_2008_pct, clients_2009, rate_2009_pct, clients_2010, rate_2010_pct
-- ---------------------------------------------------------------------
SELECT balance_band,
       SUM(campaign_year = 2008)                                    AS clients_2008,
       ROUND(100 * SUM(subscribed = 1 AND campaign_year = 2008) / NULLIF(SUM(campaign_year = 2008), 0), 1) AS rate_2008_pct,
       SUM(campaign_year = 2009)                                    AS clients_2009,
       ROUND(100 * SUM(subscribed = 1 AND campaign_year = 2009) / NULLIF(SUM(campaign_year = 2009), 0), 1) AS rate_2009_pct,
       SUM(campaign_year = 2010)                                    AS clients_2010,
       ROUND(100 * SUM(subscribed = 1 AND campaign_year = 2010) / NULLIF(SUM(campaign_year = 2010), 0), 1) AS rate_2010_pct
FROM client_contacts
GROUP BY balance_band
ORDER BY balance_band;
