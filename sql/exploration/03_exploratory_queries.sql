-- ============================================================================
-- CONSUMER COMPLAINT DATA ANALYTICS PROJECT
-- Script:  03_exploratory_queries.sql
-- Purpose: Exploratory analysis across all four analytical focus areas
-- Target:  PostgreSQL 14+ / pgAdmin 4
-- ============================================================================
-- NOTE: These queries reference vw_complaints_cleaned (created in 02_data_cleaning.sql).
-- Run that script first. All queries exclude negative-lag records where relevant.
-- ============================================================================

SET search_path TO complaints;


-- ############################################################################
-- FOCUS AREA 1: COMPLAINT VOLUME & TREND ANALYSIS
-- ############################################################################

-- 1.1  Total complaint volume by year
SELECT
    complaint_year,
    COUNT(*) AS total_complaints,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct_of_total
FROM vw_complaints_cleaned
GROUP BY complaint_year
ORDER BY complaint_year;


-- 1.2  Monthly complaint trend (time series)
SELECT
    complaint_year_month,
    COUNT(*) AS monthly_complaints
FROM vw_complaints_cleaned
GROUP BY complaint_year_month
ORDER BY complaint_year_month;


-- 1.3  Quarterly trend with year-over-year growth
WITH quarterly AS (
    SELECT
        complaint_year,
        complaint_quarter,
        COUNT(*) AS q_complaints
    FROM vw_complaints_cleaned
    GROUP BY complaint_year, complaint_quarter
)
SELECT
    complaint_year,
    complaint_quarter,
    q_complaints,
    LAG(q_complaints) OVER (
        PARTITION BY complaint_quarter ORDER BY complaint_year
    ) AS prev_year_same_q,
    ROUND(
        (q_complaints - LAG(q_complaints) OVER (
            PARTITION BY complaint_quarter ORDER BY complaint_year
        )) * 100.0 / NULLIF(LAG(q_complaints) OVER (
            PARTITION BY complaint_quarter ORDER BY complaint_year
        ), 0), 1
    ) AS yoy_growth_pct
FROM quarterly
ORDER BY complaint_year, complaint_quarter;


-- 1.4  Complaint volume by product category
SELECT
    product,
    COUNT(*) AS total_complaints,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct_of_total,
    RANK() OVER (ORDER BY COUNT(*) DESC) AS rank
FROM vw_complaints_cleaned
GROUP BY product
ORDER BY total_complaints DESC;


-- 1.5  Product mix shift over time (yearly)
SELECT
    complaint_year,
    product,
    COUNT(*) AS complaints,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY complaint_year), 1) AS pct_within_year
FROM vw_complaints_cleaned
GROUP BY complaint_year, product
ORDER BY complaint_year, complaints DESC;


-- 1.6  Top 15 issues across all products
SELECT
    issue,
    product,
    COUNT(*) AS total_complaints,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct_of_total
FROM vw_complaints_cleaned
GROUP BY issue, product
ORDER BY total_complaints DESC
LIMIT 15;


-- 1.7  Top 5 issues within each product category
WITH ranked_issues AS (
    SELECT
        product,
        issue,
        COUNT(*) AS issue_count,
        ROW_NUMBER() OVER (PARTITION BY product ORDER BY COUNT(*) DESC) AS rn
    FROM vw_complaints_cleaned
    GROUP BY product, issue
)
SELECT product, issue, issue_count
FROM ranked_issues
WHERE rn <= 5
ORDER BY product, issue_count DESC;


-- 1.8  Day-of-week pattern — when are complaints filed?
SELECT
    complaint_day_of_week,
    COUNT(*) AS complaints,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct
FROM vw_complaints_cleaned
GROUP BY complaint_day_of_week
ORDER BY complaints DESC;


-- ############################################################################
-- FOCUS AREA 2: COMPANY RESPONSE & RESOLUTION EFFECTIVENESS
-- ############################################################################

-- 2.1  Overall resolution type distribution
SELECT
    response_category,
    COUNT(*) AS total,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct
FROM vw_complaints_cleaned
GROUP BY response_category
ORDER BY total DESC;


-- 2.2  Consumer dispute rate by resolution type
--      Key insight: Do complaints closed with explanation get disputed more?
SELECT
    response_category,
    COUNT(*) AS total_complaints,
    SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) AS disputed,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct
FROM vw_complaints_cleaned
GROUP BY response_category
ORDER BY dispute_rate_pct DESC;


-- 2.3  Dispute rate by product category
SELECT
    product,
    COUNT(*) AS total_complaints,
    SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) AS disputed,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct
FROM vw_complaints_cleaned
GROUP BY product
ORDER BY dispute_rate_pct DESC;


-- 2.4  Top 20 companies by complaint volume with dispute and timeliness rates
SELECT
    company,
    COUNT(*) AS total_complaints,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_rate_pct,
    ROUND(SUM(CASE WHEN response_category = 'Relief - Monetary' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS monetary_relief_pct
FROM vw_complaints_cleaned
GROUP BY company
ORDER BY total_complaints DESC
LIMIT 20;


-- 2.5  Companies with highest dispute rates (min 500 complaints)
SELECT
    company,
    COUNT(*) AS total_complaints,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_rate_pct
FROM vw_complaints_cleaned
GROUP BY company
HAVING COUNT(*) >= 500
ORDER BY dispute_rate_pct DESC
LIMIT 15;


-- 2.6  Resolution type trend over time — is monetary relief increasing?
SELECT
    complaint_year,
    response_category,
    COUNT(*) AS complaints,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY complaint_year), 1) AS pct_within_year
FROM vw_complaints_cleaned
GROUP BY complaint_year, response_category
ORDER BY complaint_year, complaints DESC;


-- 2.7  Dispute rate trend over time
SELECT
    complaint_year_month,
    COUNT(*) AS total,
    SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) AS disputed,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct
FROM vw_complaints_cleaned
GROUP BY complaint_year_month
ORDER BY complaint_year_month;


-- ############################################################################
-- FOCUS AREA 3: OPERATIONAL TIMELINESS & CHANNEL PERFORMANCE
-- ############################################################################

-- 3.1  Overall timeliness rate
SELECT
    timely_response,
    COUNT(*) AS total,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct
FROM vw_complaints_cleaned
GROUP BY timely_response;


-- 3.2  Timeliness rate by submission channel
SELECT
    submitted_via,
    COUNT(*) AS total_complaints,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_rate_pct,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct
FROM vw_complaints_cleaned
GROUP BY submitted_via
ORDER BY total_complaints DESC;


-- 3.3  Processing lag distribution by channel
--      How quickly does the CFPB route complaints to companies?
SELECT
    submitted_via,
    COUNT(*) AS total,
    ROUND(AVG(processing_lag_days), 1) AS avg_lag_days,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY processing_lag_days) AS median_lag_days,
    PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY processing_lag_days) AS p90_lag_days,
    MAX(processing_lag_days) AS max_lag_days
FROM vw_complaints_cleaned
WHERE NOT is_negative_lag
GROUP BY submitted_via
ORDER BY avg_lag_days DESC;


-- 3.4  Timeliness trend over time
SELECT
    complaint_year_month,
    COUNT(*) AS total,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_rate_pct,
    ROUND(AVG(processing_lag_days) FILTER (WHERE NOT is_negative_lag), 1) AS avg_lag_days
FROM vw_complaints_cleaned
GROUP BY complaint_year_month
ORDER BY complaint_year_month;


-- 3.5  Channel mix shift over time
SELECT
    complaint_year,
    submitted_via,
    COUNT(*) AS complaints,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY complaint_year), 1) AS pct_within_year
FROM vw_complaints_cleaned
GROUP BY complaint_year, submitted_via
ORDER BY complaint_year, complaints DESC;


-- 3.6  Processing lag bands — what percentage of complaints are routed same-day?
SELECT
    CASE
        WHEN processing_lag_days = 0 THEN 'Same day'
        WHEN processing_lag_days = 1 THEN '1 day'
        WHEN processing_lag_days BETWEEN 2 AND 3 THEN '2-3 days'
        WHEN processing_lag_days BETWEEN 4 AND 7 THEN '4-7 days'
        WHEN processing_lag_days BETWEEN 8 AND 14 THEN '8-14 days'
        WHEN processing_lag_days BETWEEN 15 AND 30 THEN '15-30 days'
        ELSE '30+ days'
    END AS lag_band,
    COUNT(*) AS complaints,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct
FROM vw_complaints_cleaned
WHERE NOT is_negative_lag
GROUP BY 1
ORDER BY MIN(processing_lag_days);


-- 3.7  Untimely responses — which companies are worst?
SELECT
    company,
    COUNT(*) AS total_complaints,
    SUM(CASE WHEN NOT is_timely THEN 1 ELSE 0 END) AS untimely_count,
    ROUND(SUM(CASE WHEN NOT is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS untimely_rate_pct
FROM vw_complaints_cleaned
GROUP BY company
HAVING COUNT(*) >= 500
ORDER BY untimely_rate_pct DESC
LIMIT 15;


-- ############################################################################
-- FOCUS AREA 4: GEOGRAPHIC & DEMOGRAPHIC PATTERNS
-- ############################################################################

-- 4.1  Top 20 states by complaint volume
SELECT
    state,
    COUNT(*) AS total_complaints,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct_of_total,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_rate_pct
FROM vw_complaints_cleaned
WHERE state IS NOT NULL
GROUP BY state
ORDER BY total_complaints DESC
LIMIT 20;


-- 4.2  State-level product mix — what do consumers complain about in each state?
WITH state_product AS (
    SELECT
        state,
        product,
        COUNT(*) AS complaints,
        ROW_NUMBER() OVER (PARTITION BY state ORDER BY COUNT(*) DESC) AS rn
    FROM vw_complaints_cleaned
    WHERE state IS NOT NULL
    GROUP BY state, product
)
SELECT state, product, complaints
FROM state_product
WHERE rn <= 3
ORDER BY state, complaints DESC;


-- 4.3  Demographic group analysis — Older Americans
SELECT
    'Older American' AS demographic,
    COUNT(*) AS total_complaints,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_rate_pct,
    ROUND(SUM(CASE WHEN response_category = 'Relief - Monetary' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS monetary_relief_pct
FROM vw_complaints_cleaned
WHERE is_older_american

UNION ALL

SELECT
    'Servicemember' AS demographic,
    COUNT(*) AS total_complaints,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_rate_pct,
    ROUND(SUM(CASE WHEN response_category = 'Relief - Monetary' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS monetary_relief_pct
FROM vw_complaints_cleaned
WHERE is_servicemember

UNION ALL

SELECT
    'General Population' AS demographic,
    COUNT(*) AS total_complaints,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_rate_pct,
    ROUND(SUM(CASE WHEN response_category = 'Relief - Monetary' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS monetary_relief_pct
FROM vw_complaints_cleaned
WHERE NOT is_older_american AND NOT is_servicemember;


-- 4.4  Older American — top products and issues
SELECT
    product,
    issue,
    COUNT(*) AS complaints,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct
FROM vw_complaints_cleaned
WHERE is_older_american
GROUP BY product, issue
ORDER BY complaints DESC
LIMIT 15;


-- 4.5  Servicemember — top products and issues
SELECT
    product,
    issue,
    COUNT(*) AS complaints,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct
FROM vw_complaints_cleaned
WHERE is_servicemember
GROUP BY product, issue
ORDER BY complaints DESC
LIMIT 15;


-- 4.6  Geographic complaint growth — fastest-growing states (YoY)
WITH state_yearly AS (
    SELECT
        state,
        complaint_year,
        COUNT(*) AS complaints
    FROM vw_complaints_cleaned
    WHERE state IS NOT NULL
      AND complaint_year IN (2014, 2015)
    GROUP BY state, complaint_year
)
SELECT
    s15.state,
    s14.complaints AS complaints_2014,
    s15.complaints AS complaints_2015,
    s15.complaints - s14.complaints AS growth,
    ROUND((s15.complaints - s14.complaints) * 100.0 / NULLIF(s14.complaints, 0), 1) AS growth_pct
FROM state_yearly s15
JOIN state_yearly s14 ON s15.state = s14.state
    AND s15.complaint_year = 2015
    AND s14.complaint_year = 2014
WHERE s14.complaints >= 100
ORDER BY growth_pct DESC
LIMIT 15;


-- ############################################################################
-- BONUS: COMPREHENSIVE COMPLAINT SUMMARY VIEW (for Power BI)
-- ############################################################################
-- Pre-aggregated monthly summary by product, company, state, and channel
-- This will serve as a base table for the Power BI dashboard in Phase 4.
-- ############################################################################

CREATE OR REPLACE VIEW vw_complaint_monthly_summary AS
SELECT
    complaint_year_month,
    complaint_year,
    complaint_quarter,
    product,
    company,
    state,
    submitted_via,
    response_category,

    -- Volume
    COUNT(*) AS complaint_count,

    -- Outcomes
    SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) AS disputed_count,
    SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) AS timely_count,
    SUM(CASE WHEN NOT is_timely THEN 1 ELSE 0 END) AS untimely_count,

    -- Demographics
    SUM(CASE WHEN is_older_american THEN 1 ELSE 0 END) AS older_american_count,
    SUM(CASE WHEN is_servicemember THEN 1 ELSE 0 END) AS servicemember_count,

    -- Processing lag (excluding negative)
    ROUND(AVG(processing_lag_days) FILTER (WHERE NOT is_negative_lag), 1) AS avg_lag_days

FROM vw_complaints_cleaned
GROUP BY
    complaint_year_month, complaint_year, complaint_quarter,
    product, company, state, submitted_via, response_category;


-- Quick validation of summary view
SELECT
    COUNT(*) AS summary_rows,
    SUM(complaint_count) AS total_complaints_covered
FROM vw_complaint_monthly_summary;
