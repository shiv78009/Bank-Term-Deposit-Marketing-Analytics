# Bank-Term-Deposit-Marketing-Analytics
End-to-end banking analytics: MySQL, Power Query and Power BI analysis of 45,211 bank telemarketing records. 46 documented SQL queries, validated KPIs, a 4-page dashboard and year-by-year tested findings on term-deposit conversion and contact effort.
# Bank Term Deposit Marketing & Customer Conversion Analytics

![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?logo=mysql&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-Dashboard-F2C811?logo=powerbi&logoColor=black)
![DAX](https://img.shields.io/badge/DAX-Measures-1F3A5F)
![Power Query](https://img.shields.io/badge/Power%20Query-M-217346)
![Excel](https://img.shields.io/badge/Excel-Profiling-217346?logo=microsoftexcel&logoColor=white)

An end-to-end banking analytics project on **45,211 telephone-campaign records** from a Portuguese bank. It covers data profiling and cleaning (Excel and Power Query), a validated MySQL database, **46 documented SQL queries**, a Power BI star-schema model with DAX measures, and a **4-page dashboard**. Every finding was tested inside each campaign year to avoid misleading conclusions.

> **What `subscribed` means:** the client subscribed to a **term deposit**. This is a campaign-conversion project. It is **not** a loan-default or credit-risk model.

---

## Table of contents
1. [Business problem](#business-problem)
2. [Objectives and questions answered](#objectives-and-questions-answered)
3. [Dataset](#dataset)
4. [Tools](#tools)
5. [Repository structure](#repository-structure)
6. [Data cleaning and validation](#data-cleaning-and-validation)
7. [SQL analysis](#sql-analysis)
8. [Data model and DAX](#data-model-and-dax)
9. [Power BI dashboard](#power-bi-dashboard)
10. [Key KPIs](#key-kpis)
11. [Key findings](#key-findings)
12. [Recommendations](#recommendations)
13. [How to reproduce](#how-to-reproduce)
14. [Limitations](#limitations)
15. [Project learnings](#project-learnings)
16. [Dataset citation](#dataset-citation)

---

## Business problem
A retail bank runs telephone campaigns to sell a term deposit. Calling capacity is limited, but management cannot easily see:
- which customer segments subscribe more,
- how timing, channel and earlier campaigns relate to subscription,
- how much calling effort goes to clients who rarely subscribe.

## Objectives and questions answered
| # | Business question | Where answered |
|---|---|---|
| 1 | What is the overall conversion rate and how did it change by year? | SQL 01, dashboard page 1 |
| 2 | Which customer segments (job, age, balance, loans, education) convert more or less? | SQL 02, dashboard page 2 |
| 3 | Do months, weekdays and channels matter, or is it a year effect? | SQL 03, dashboard page 3 |
| 4 | How does the previous campaign outcome relate to conversion? | SQL 04, dashboard page 4 |
| 5 | How much contact effort is used per subscription and when do extra calls stop paying off? | SQL 05, dashboard page 4 |
| 6 | Which findings are robust across years? | SQL 06 (queries 45 and 46) |

## Dataset
- **Source:** UCI Machine Learning Repository, *Bank Marketing* (file `bank-full.csv`).
- **Size:** 45,211 rows, 17 columns, May 2008 to November 2010, semicolon-separated.
- **Grain:** one row = one client contact record. There is **no customer ID**, so no customer-level tracking is possible.
- Raw data is **not stored in this repository**. See [`Dataset/README.md`](Dataset/README.md) for the download link and citation.

## Tools
MySQL 8.0 | Excel and Power Query | Power BI Desktop | DAX | GitHub

## Repository structure
```
Bank-Term-Deposit-Marketing-Analytics/
|-- Dataset/            (README only, no raw data)
|-- SQL/
|   |-- 00_Schema_and_Import.sql
|   |-- 00b_Validation.sql
|   |-- 01_Business_Overview.sql
|   |-- 02_Customer_Segment_Analysis.sql
|   |-- 03_Campaign_Timing_and_Channel.sql
|   |-- 04_Previous_Campaign_Analysis.sql
|   |-- 05_Contact_Effort_Analysis.sql
|   `-- 06_Advanced_SQL.sql
|-- PowerQuery/
|   `-- bank_full_clean.m
|-- PowerBI/
|   |-- Banking_Marketing_Dashboard.pbix
|   |-- DAX_Measures.md
|   `-- bank_corporate_theme.json
|-- Screenshots/
|-- Documentation/
|   |-- Business_Requirements.md
|   |-- Data_Dictionary.md
|   |-- Data_Cleaning.md
|   |-- Data_Model.md
|   |-- KPI_Definitions.md
|   |-- SQL_Query_Guide.md
|   `-- Business_Insights.md
`-- README.md
```

## Data cleaning and validation
Workflow: Excel (profiling) -> Power Query (cleaning) -> MySQL (staging table, then clean analytical table) -> validation checks.

| Issue | Decision |
|---|---|
| CSV uses `;` as separator | Imported with the correct delimiter |
| Column `default` is a SQL reserved word | Renamed `credit_default` |
| No customer ID | Added `row_id` (position in the date-ordered file) |
| `unknown` values (job, education, contact channel, previous outcome) | **Kept** as their own category, nothing deleted |
| `pdays = -1` (never contacted) | Stored as `NULL` in `pdays_clean`, plus a `prev_contacted` flag |
| Negative balances (3,766 rows) and extreme values | **Kept**; handled with bands, medians and minimum group sizes |
| Campaign year not in the file | Derived from the file's date order, then validated (see below) |

**Year derivation check:** the file is sorted by date, so a new year starts when the month number goes backwards. This gives 2008 = 27,729 rows, 2009 = 14,862 rows, 2010 = 2,620 rows. All derived dates are valid, they run from 2008-05-05 to 2010-11-17, and 99.9% of calls fall on weekdays.

**Validation results (MySQL 8.0, real data):** row counts match the CSV (45,211 in staging and clean table), target split 39,922 / 5,289, 0 NULLs, 0 duplicate rows, schema and category values match the dataset documentation. Details: [`Documentation/Data_Cleaning.md`](Documentation/Data_Cleaning.md).

## SQL analysis
46 queries in 6 files, all executed on the full data. Each query is documented (business question, explanation, concepts, verified output and interpretation) in [`Documentation/SQL_Query_Guide.md`](Documentation/SQL_Query_Guide.md).

| File | Focus |
|---|---|
| `01_Business_Overview` | KPIs, channel mix, yearly summary |
| `02_Customer_Segment_Analysis` | Job, age, marital, education, balance, loans, default flag |
| `03_Campaign_Timing_and_Channel` | Month, weekday, duration, channel, month x year check |
| `04_Previous_Campaign_Analysis` | Previous outcome, earlier contacts, recency |
| `05_Contact_Effort_Analysis` | Contacts per client, attempts per subscription, cumulative share |
| `06_Advanced_SQL` | CTEs, `RANK`, `DENSE_RANK`, `ROW_NUMBER`, `NTILE`, `LAG`, running totals, subqueries, joins, median, stability checks by year |

## Data model and DAX
Star schema: one fact table and two dimensions, all relationships **one-to-many, single direction** (no many-to-many).

```mermaid
erDiagram
    dim_date ||--o{ client_contacts : "Date -> call_date"
    dim_job_group ||--o{ client_contacts : "job"
    client_contacts {
        int row_id PK
        date call_date FK
        varchar job FK
        int subscribed
        int balance
        int campaign_contacts
    }
```

- **Measures** (all written with `VAR` / `RETURN`): Total Clients, Subscribers, Conversion Rate, Conversion Rate vs Overall (pts), Average and Median Balance, Total Contact Attempts, Attempts per Subscription, Share of Attempts / Subscribers from 6+ Contacts, Cumulative Subscriber Share by Contact #, Previous Success Conversion Rate, Share of Subscribers by Tier, Low Sample Warning.
- **Calculated columns:** Duration Band, Contacts Band, Earlier Contacts Band, Engagement Tier, Loan Profile, Subscription Outcome.
- All measures were reconciled with the SQL results (for example 45,211 clients, 5,289 subscribers, 11.70% conversion, 23.6 attempts per subscription).
- Full definitions: [`PowerBI/DAX_Measures.md`](PowerBI/DAX_Measures.md) and [`Documentation/KPI_Definitions.md`](Documentation/KPI_Definitions.md).

Example:
```dax
Conversion Rate =
VAR SubscriberCount = [Subscribers]
VAR TotalClients    = [Total Clients]
RETURN DIVIDE ( SubscriberCount, TotalClients )
```

## Power BI dashboard
Four pages with a consistent corporate theme (navy / teal / amber), year and channel slicers synced across pages, tooltips showing client counts and a small-group warning.

| Page | Purpose |
|---|---|
| 1. Executive Overview | Headline KPIs, monthly volume vs conversion, outcome split, engagement tiers, conversion by year |
| 2. Customer Segments | Conversion by job, age, balance band, education, loan profile; age x balance heat map |
| 3. Campaign Timing and Channel | Monthly rate by year, volume by month, weekday, channel, call-duration bands |
| 4. Previous History and Contact Effort | Previous outcome, earlier contacts, contacts in campaign, cumulative subscriber share, attempts per subscription by job |

### Screenshots
![Executive Overview](Screenshots/page1_executive_overview.png)
![Customer Segments](Screenshots/page2_customer_segments.png)
![Campaign Timing and Channel](Screenshots/page3_campaign_timing.png)
![Previous History and Contact Effort](Screenshots/page4_contact_effort.png)

## Key KPIs
| KPI | Value |
|---|---|
| Clients contacted | 45,211 |
| Subscribers | 5,289 |
| Conversion rate | 11.70% |
| Attempts per subscription | 23.6 |
| Conversion for previous-campaign success clients | 64.73% |
| Share of contact attempts spent on clients contacted 6+ times | 34.36% |

## Key findings
These are **associations in historical campaign data**, not proof of cause and not predictions for individual clients.

1. **Previous campaign success is the strongest signal.** 64.73% conversion (1,511 clients) vs 9.16% for clients never contacted before. It holds in every year (11.9% vs 5.0% in 2008, 54.3% vs 15.2% in 2009, 77.6% vs 41.1% in 2010).
2. **Diminishing returns on repeat contacts.** Conversion falls from 14.60% at one contact to 3.93% at 11 or more. Clients contacted 6+ times used 34.36% of all attempts but produced only 4.78% of subscribers (253 of 5,289). 95.22% of subscribers were won within five contacts.
3. **The campaign changed over time, which distorts pooled results.** Conversion was 5.05% in 2008 (27,729 clients), 17.06% in 2009 (14,862) and 51.60% in 2010 (2,620). Monthly "seasonality" is largely a year effect (May: 3.2% in 2008, 9.6% in 2009, 57.3% in 2010), so it is not supported.
4. **Loans and balance relate to conversion, with year caveats.** Clients with a personal loan convert less in all three years; the housing-loan gap is large only in 2009; higher balance goes with higher conversion in 2008-2009 but not clearly in 2010.
5. **Some "high-rate" segments are period effects.** Students, retired clients and the 65+ group show high pooled rates, but the pattern depends on the year (there are no 65+ clients in 2008).
6. **Data-capture gap.** 28.8% of contact channels are `unknown`, concentrated in May and June 2008, so the channel comparison needs care.

Full write-up with caveats: [`Documentation/Business_Insights.md`](Documentation/Business_Insights.md).

## Recommendations
Hypotheses to **test**, not proven improvements:
1. Start outreach lists with previous-success clients and measure the effect against a control group.
2. Pilot a review point after about five contact attempts for a random half of clients; compare subscriptions per 1,000 calls.
3. Record customer ID, campaign ID, contact channel and call cost so future analysis can be customer-level.
4. Report conversion, attempts per subscription and the share of 6+ contact clients by month **and** year, always with volume next to every rate.
5. Use segments to design offers and messages, not to exclude people; review any use of age or marital status with Compliance.

## How to reproduce
1. Download `bank-full.csv` from the UCI link in [`Dataset/README.md`](Dataset/README.md) and place it in `Dataset/`.
2. In MySQL 8.0+, open `SQL/00_Schema_and_Import.sql`, change the file path in the `LOAD DATA LOCAL INFILE` line and run it.
3. Run `SQL/00b_Validation.sql` and compare with the validation report in `Documentation/Data_Cleaning.md`.
4. Run `SQL/01` to `SQL/06` and compare with `Documentation/SQL_Query_Guide.md`.
5. **Power BI:** export `client_contacts` and `dim_job_group` from MySQL to CSV (or connect Power BI to MySQL directly), load them, create the date table and measures from `PowerBI/DAX_Measures.md`, and set the two relationships described above. The `.pbix` file in `PowerBI/` contains the finished model; if it asks for a data source path, point it to your exported CSV files.

## Limitations
- No customer ID: repeat clients cannot be identified, so there is no true customer-level analysis.
- The campaign year is **derived** from the file order (strongly validated, but an inference).
- Call duration is known only after the call, so it is used descriptively and not for targeting.
- Data comes from one bank and one historical period; association is not causation.
- Some segments are small (for example 65+ with 810 clients, credit-default flag with 815 clients) and are flagged in tooltips.

## Project learnings
- Validate the import before analysing (row counts, target split, duplicates, date logic).
- Pooled results can hide period effects: re-test every important finding inside each year.
- Keep `unknown` values and outliers, and handle them with bands, medians and minimum group sizes instead of deleting rows.
- Write down assumptions and limitations next to every finding.
- Match every DAX measure to the SQL result before building visuals.

## Dataset citation
S. Moro, R. Laureano and P. Cortez. *Using Data Mining for Bank Direct Marketing: An Application of the CRISP-DM Methodology.* In P. Novais et al. (Eds.), Proceedings of the European Simulation and Modelling Conference (ESM'2011), pp. 117-121, Guimaraes, Portugal, October 2011. EUROSIS.

## Author
**Shivansh** | Data Analytics | [GitHub](https://github.com/shiv78009)
