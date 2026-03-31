-- ============================================================================
-- CONSUMER COMPLAINT DATA ANALYTICS PROJECT
-- Script:  04_business_queries.sql
-- Purpose: Targeted SQL queries addressing specific business questions
--          aligned with the four analytical focus areas
-- Target:  PostgreSQL 14+ / pgAdmin 4
-- ============================================================================
-- PREREQUISITE: Run 02_data_cleaning.sql first to create vw_complaints_cleaned.
-- All queries reference the cleaned view and exclude negative-lag records
-- where processing time is involved.
-- ============================================================================

SET search_path TO complaints;


-- ############################################################################
--
--  FOCUS AREA 1: COMPLAINT VOLUME & TREND ANALYSIS
--
-- ############################################################################

-- ============================================================================
-- Q1.1  Which product categories are growing fastest, and which are declining?
--       → Compares 2013, 2014, 2015 full-year volumes and calculates growth
-- ============================================================================
WITH yearly AS (
    SELECT
        product,
        complaint_year,
        COUNT(*) AS complaints
    FROM vw_complaints_cleaned
    WHERE complaint_year BETWEEN 2013 AND 2015
    GROUP BY product, complaint_year
),
pivoted AS (
    SELECT
        product,
        SUM(CASE WHEN complaint_year = 2013 THEN complaints END) AS y2013,
        SUM(CASE WHEN complaint_year = 2014 THEN complaints END) AS y2014,
        SUM(CASE WHEN complaint_year = 2015 THEN complaints END) AS y2015
    FROM yearly
    GROUP BY product
)
SELECT
    product,
    y2013,
    y2014,
    y2015,
    ROUND((y2015 - y2013) * 100.0 / NULLIF(y2013, 0), 1) AS growth_2013_to_2015_pct,
    ROUND((y2015 - y2014) * 100.0 / NULLIF(y2014, 0), 1) AS yoy_2014_to_2015_pct
FROM pivoted
ORDER BY growth_2013_to_2015_pct DESC;


-- ============================================================================
-- Q1.2  What is the seasonal pattern of complaint filings?
--       → Monthly average across all full years (2012-2015)
-- ============================================================================
SELECT
    complaint_month,
    TO_CHAR(TO_DATE(complaint_month::TEXT, 'MM'), 'Month') AS month_name,
    ROUND(AVG(monthly_count)) AS avg_monthly_complaints,
    MIN(monthly_count) AS min_year,
    MAX(monthly_count) AS max_year
FROM (
    SELECT complaint_year, complaint_month, COUNT(*) AS monthly_count
    FROM vw_complaints_cleaned
    WHERE complaint_year BETWEEN 2012 AND 2015
    GROUP BY complaint_year, complaint_month
) ym
GROUP BY complaint_month
ORDER BY complaint_month;


-- ============================================================================
-- Q1.3  What are the emerging issues? (Highest absolute growth 2013 → 2015)
-- ============================================================================
WITH issue_growth AS (
    SELECT
        issue,
        product,
        SUM(CASE WHEN complaint_year = 2013 THEN 1 ELSE 0 END) AS complaints_2013,
        SUM(CASE WHEN complaint_year = 2015 THEN 1 ELSE 0 END) AS complaints_2015
    FROM vw_complaints_cleaned
    GROUP BY issue, product
    HAVING SUM(CASE WHEN complaint_year = 2015 THEN 1 ELSE 0 END) >= 100
)
SELECT
    issue,
    product,
    complaints_2013,
    complaints_2015,
    complaints_2015 - complaints_2013 AS absolute_growth,
    CASE
        WHEN complaints_2013 = 0 THEN NULL
        ELSE ROUND((complaints_2015 - complaints_2013) * 100.0 / complaints_2013, 1)
    END AS growth_pct
FROM issue_growth
ORDER BY absolute_growth DESC
LIMIT 20;


-- ============================================================================
-- Q1.4  Complaint concentration — Pareto analysis
--       → How many companies account for 80% of complaints?
-- ============================================================================
WITH company_ranked AS (
    SELECT
        company,
        COUNT(*) AS complaints,
        ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS pct_of_total,
        SUM(COUNT(*)) OVER (ORDER BY COUNT(*) DESC) AS running_total,
        SUM(COUNT(*)) OVER () AS grand_total,
        ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS rank
    FROM vw_complaints_cleaned
    GROUP BY company
)
SELECT
    rank,
    company,
    complaints,
    pct_of_total,
    ROUND(running_total * 100.0 / grand_total, 1) AS cumulative_pct
FROM company_ranked
WHERE ROUND(running_total * 100.0 / grand_total, 1) <= 85
   OR rank <= 25
ORDER BY rank;


-- ############################################################################
--
--  FOCUS AREA 2: COMPANY RESPONSE & RESOLUTION EFFECTIVENESS
--
-- ############################################################################

-- ============================================================================
-- Q2.1  Does resolution type predict consumer disputes?
--       → Dispute rates by resolution category with excess-dispute calculation
-- ============================================================================
SELECT
    response_category,
    COUNT(*) AS total_complaints,
    SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) AS disputed,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS share_of_total_pct
FROM vw_complaints_cleaned
GROUP BY response_category
ORDER BY dispute_rate_pct DESC;


-- ============================================================================
-- Q2.2  Which companies provide monetary relief most and least often?
--       → Among companies with 1,000+ complaints
-- ============================================================================
SELECT
    company,
    COUNT(*) AS total_complaints,
    ROUND(SUM(CASE WHEN response_category = 'Relief - Monetary' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 1) AS monetary_relief_pct,
    ROUND(SUM(CASE WHEN response_category = 'Relief - Non-Monetary' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 1) AS nonmonetary_relief_pct,
    ROUND(SUM(CASE WHEN response_category IN ('Relief - Monetary', 'Relief - Non-Monetary') THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 1) AS any_relief_pct,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct
FROM vw_complaints_cleaned
GROUP BY company
HAVING COUNT(*) >= 1000
ORDER BY monetary_relief_pct DESC;


-- ============================================================================
-- Q2.3  Resolution effectiveness by product category
-- ============================================================================
SELECT
    product,
    COUNT(*) AS total,
    ROUND(SUM(CASE WHEN response_category = 'Relief - Monetary' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS monetary_pct,
    ROUND(SUM(CASE WHEN response_category = 'Relief - Non-Monetary' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS nonmonetary_pct,
    ROUND(SUM(CASE WHEN response_category = 'Closed - Explanation' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS explanation_pct,
    ROUND(SUM(CASE WHEN response_category = 'Closed - No Relief' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS no_relief_pct,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct
FROM vw_complaints_cleaned
GROUP BY product
ORDER BY total DESC;


-- ============================================================================
-- Q2.4  Are top companies improving resolution quality over time?
--       → Monetary relief rate and dispute rate trend for top 10 by volume
-- ============================================================================
WITH top_companies AS (
    SELECT company
    FROM vw_complaints_cleaned
    GROUP BY company
    ORDER BY COUNT(*) DESC
    LIMIT 10
)
SELECT
    c.company,
    c.complaint_year,
    COUNT(*) AS complaints,
    ROUND(SUM(CASE WHEN c.response_category = 'Relief - Monetary' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 1) AS monetary_relief_pct,
    ROUND(SUM(CASE WHEN c.is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct
FROM vw_complaints_cleaned c
JOIN top_companies t ON c.company = t.company
WHERE c.complaint_year BETWEEN 2013 AND 2015
GROUP BY c.company, c.complaint_year
ORDER BY c.company, c.complaint_year;


-- ============================================================================
-- Q2.5  The "dispute cost" of explanation-only closures
--       → Quantifies avoidable disputes if resolution quality improved
-- ============================================================================
WITH rates AS (
    SELECT
        response_category,
        COUNT(*) AS total,
        SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) AS disputed,
        ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 1.0 / COUNT(*), 4) AS dispute_rate
    FROM vw_complaints_cleaned
    WHERE response_category IN ('Closed - Explanation', 'Relief - Monetary', 'Relief - Non-Monetary')
    GROUP BY response_category
)
SELECT
    r.response_category,
    r.total,
    r.disputed,
    ROUND(r.dispute_rate * 100, 1) AS dispute_rate_pct,
    ROUND(r.total * (SELECT dispute_rate FROM rates WHERE response_category = 'Relief - Monetary')) AS disputes_at_monetary_rate,
    r.disputed - ROUND(r.total * (SELECT dispute_rate FROM rates WHERE response_category = 'Relief - Monetary')) AS avoidable_disputes
FROM rates r
ORDER BY r.total DESC;


-- ############################################################################
--
--  FOCUS AREA 3: OPERATIONAL TIMELINESS & CHANNEL PERFORMANCE
--
-- ############################################################################

-- ============================================================================
-- Q3.1  Does processing lag predict disputes?
--       → Dispute rate by lag band
-- ============================================================================
SELECT
    CASE
        WHEN processing_lag_days = 0 THEN '0 days (same day)'
        WHEN processing_lag_days = 1 THEN '1 day'
        WHEN processing_lag_days BETWEEN 2 AND 3 THEN '2-3 days'
        WHEN processing_lag_days BETWEEN 4 AND 7 THEN '4-7 days'
        WHEN processing_lag_days BETWEEN 8 AND 14 THEN '8-14 days'
        WHEN processing_lag_days BETWEEN 15 AND 30 THEN '15-30 days'
        ELSE '30+ days'
    END AS lag_band,
    COUNT(*) AS complaints,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_rate_pct
FROM vw_complaints_cleaned
WHERE NOT is_negative_lag
GROUP BY 1
ORDER BY MIN(processing_lag_days);


-- ============================================================================
-- Q3.2  Channel outcome scorecard
--       → Combines dispute rate, timeliness, relief rate, and lag per channel
-- ============================================================================
SELECT
    submitted_via,
    COUNT(*) AS total_complaints,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_pct,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_pct,
    ROUND(SUM(CASE WHEN response_category IN ('Relief - Monetary', 'Relief - Non-Monetary') THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 1) AS any_relief_pct,
    ROUND(AVG(processing_lag_days) FILTER (WHERE NOT is_negative_lag), 1) AS avg_lag_days
FROM vw_complaints_cleaned
GROUP BY submitted_via
ORDER BY total_complaints DESC;


-- ============================================================================
-- Q3.3  Has the CFPB gotten faster at routing complaints?
--       → Quarterly average lag trend
-- ============================================================================
SELECT
    complaint_year,
    complaint_quarter,
    COUNT(*) AS complaints,
    ROUND(AVG(processing_lag_days) FILTER (WHERE NOT is_negative_lag), 2) AS avg_lag_days,
    ROUND(SUM(CASE WHEN processing_lag_days = 0 AND NOT is_negative_lag THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 1) AS same_day_pct
FROM vw_complaints_cleaned
GROUP BY complaint_year, complaint_quarter
ORDER BY complaint_year, complaint_quarter;


-- ============================================================================
-- Q3.4  Chronically untimely companies — trend over time
-- ============================================================================
WITH untimely_companies AS (
    SELECT company
    FROM vw_complaints_cleaned
    GROUP BY company
    HAVING COUNT(*) >= 1000
       AND ROUND(SUM(CASE WHEN NOT is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) > 3.0
)
SELECT
    c.company,
    c.complaint_year,
    COUNT(*) AS total,
    SUM(CASE WHEN NOT c.is_timely THEN 1 ELSE 0 END) AS untimely,
    ROUND(SUM(CASE WHEN NOT c.is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS untimely_pct
FROM vw_complaints_cleaned c
JOIN untimely_companies u ON c.company = u.company
WHERE c.complaint_year BETWEEN 2013 AND 2015
GROUP BY c.company, c.complaint_year
ORDER BY c.company, c.complaint_year;


-- ============================================================================
-- Q3.5  Web vs. non-web outcomes — does digital submission help?
-- ============================================================================
SELECT
    CASE WHEN submitted_via = 'Web' THEN 'Web' ELSE 'Non-Web' END AS channel_group,
    COUNT(*) AS total,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_pct,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_pct,
    ROUND(SUM(CASE WHEN response_category IN ('Relief - Monetary', 'Relief - Non-Monetary') THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 1) AS relief_pct,
    ROUND(AVG(processing_lag_days) FILTER (WHERE NOT is_negative_lag), 1) AS avg_lag_days
FROM vw_complaints_cleaned
GROUP BY 1;


-- ############################################################################
--
--  FOCUS AREA 4: GEOGRAPHIC & DEMOGRAPHIC PATTERNS
--
-- ############################################################################

-- ============================================================================
-- Q4.1  Complaint intensity by state (normalized by population)
--       → Uses approximate 2015 Census population estimates
-- ============================================================================
WITH state_complaints AS (
    SELECT state, COUNT(*) AS complaints
    FROM vw_complaints_cleaned
    WHERE state IS NOT NULL
    GROUP BY state
),
state_pop AS (
    SELECT * FROM (VALUES
        ('CA', 39144), ('TX', 27469), ('FL', 20271), ('NY', 19795),
        ('PA', 12802), ('IL', 12860), ('OH', 11614), ('GA', 10215),
        ('NC', 10042), ('MI', 9922), ('NJ', 8958), ('VA', 8383),
        ('WA', 7170), ('AZ', 6828), ('MD', 6006), ('MA', 6794),
        ('IN', 6619), ('TN', 6600), ('MO', 6084), ('WI', 5771)
    ) AS t(state, pop_thousands)
)
SELECT
    sc.state,
    sc.complaints,
    sp.pop_thousands,
    ROUND(sc.complaints * 1000.0 / sp.pop_thousands, 1) AS complaints_per_1000_pop,
    RANK() OVER (ORDER BY sc.complaints * 1000.0 / sp.pop_thousands DESC) AS intensity_rank
FROM state_complaints sc
JOIN state_pop sp ON sc.state = sp.state
ORDER BY complaints_per_1000_pop DESC;


-- ============================================================================
-- Q4.2  Demographic group outcome comparison
-- ============================================================================
SELECT
    CASE
        WHEN is_older_american AND is_servicemember THEN 'Both Tags'
        WHEN is_older_american THEN 'Older American'
        WHEN is_servicemember THEN 'Servicemember'
        ELSE 'General Population'
    END AS demographic_group,
    COUNT(*) AS total,
    ROUND(SUM(CASE WHEN response_category = 'Relief - Monetary' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS monetary_relief_pct,
    ROUND(SUM(CASE WHEN response_category = 'Relief - Non-Monetary' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS nonmonetary_relief_pct,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_pct
FROM vw_complaints_cleaned
GROUP BY 1
ORDER BY total DESC;


-- ============================================================================
-- Q4.3  State performance scorecard (states with 500+ complaints)
-- ============================================================================
SELECT
    state,
    COUNT(*) AS total_complaints,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct,
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_rate_pct,
    ROUND(SUM(CASE WHEN response_category IN ('Relief - Monetary', 'Relief - Non-Monetary') THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 1) AS relief_rate_pct,
    ROUND(AVG(processing_lag_days) FILTER (WHERE NOT is_negative_lag), 1) AS avg_lag_days,
    MODE() WITHIN GROUP (ORDER BY product) AS dominant_product
FROM vw_complaints_cleaned
WHERE state IS NOT NULL
GROUP BY state
HAVING COUNT(*) >= 500
ORDER BY total_complaints DESC;


-- ============================================================================
-- Q4.4  Servicemember complaints — state concentration
-- ============================================================================
SELECT
    state,
    COUNT(*) AS servicemember_complaints,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct_of_all_servicemember,
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct
FROM vw_complaints_cleaned
WHERE is_servicemember
  AND state IS NOT NULL
GROUP BY state
ORDER BY servicemember_complaints DESC
LIMIT 15;


-- ============================================================================
-- Q4.5  Geographic complaint growth — fastest-growing states (YoY)
-- ============================================================================
WITH state_yearly AS (
    SELECT state, complaint_year, COUNT(*) AS complaints
    FROM vw_complaints_cleaned
    WHERE state IS NOT NULL AND complaint_year IN (2014, 2015)
    GROUP BY state, complaint_year
)
SELECT
    s15.state,
    s14.complaints AS complaints_2014,
    s15.complaints AS complaints_2015,
    s15.complaints - s14.complaints AS growth,
    ROUND((s15.complaints - s14.complaints) * 100.0 / NULLIF(s14.complaints, 0), 1) AS growth_pct
FROM state_yearly s15
JOIN state_yearly s14
    ON s15.state = s14.state
    AND s15.complaint_year = 2015
    AND s14.complaint_year = 2014
WHERE s14.complaints >= 100
ORDER BY growth_pct DESC
LIMIT 15;


-- ############################################################################
--
--  CROSS-CUTTING: COMPANY PERFORMANCE SCORECARD
--
-- ############################################################################

-- ============================================================================
-- Q5.1  Comprehensive scorecard for top 25 companies by volume
--       → Single-view ranking across all four analytical dimensions
-- ============================================================================
SELECT
    company,
    COUNT(*) AS total_complaints,

    -- Volume trend
    SUM(CASE WHEN complaint_year = 2014 THEN 1 ELSE 0 END) AS complaints_2014,
    SUM(CASE WHEN complaint_year = 2015 THEN 1 ELSE 0 END) AS complaints_2015,
    ROUND(
        (SUM(CASE WHEN complaint_year = 2015 THEN 1 ELSE 0 END)
         - SUM(CASE WHEN complaint_year = 2014 THEN 1 ELSE 0 END))
        * 100.0 / NULLIF(SUM(CASE WHEN complaint_year = 2014 THEN 1 ELSE 0 END), 0), 1
    ) AS yoy_growth_pct,

    -- Resolution quality
    ROUND(SUM(CASE WHEN response_category = 'Relief - Monetary' THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 1) AS monetary_relief_pct,
    ROUND(SUM(CASE WHEN response_category IN ('Relief - Monetary', 'Relief - Non-Monetary') THEN 1 ELSE 0 END)
          * 100.0 / COUNT(*), 1) AS any_relief_pct,

    -- Consumer satisfaction proxy
    ROUND(SUM(CASE WHEN is_disputed THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS dispute_rate_pct,

    -- Operational performance
    ROUND(SUM(CASE WHEN is_timely THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS timely_rate_pct,
    ROUND(AVG(processing_lag_days) FILTER (WHERE NOT is_negative_lag), 1) AS avg_lag_days

FROM vw_complaints_cleaned
GROUP BY company
ORDER BY total_complaints DESC
LIMIT 25;
