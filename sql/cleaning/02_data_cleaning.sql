-- ============================================================================
-- CONSUMER COMPLAINT DATA ANALYTICS PROJECT
-- Script:  02_data_cleaning.sql
-- Purpose: Inspect data quality issues and create cleaned analytical views
-- Target:  PostgreSQL 14+ / pgAdmin 4
-- ============================================================================
-- PHILOSOPHY: Raw table data is preserved as-is. All cleaning transformations
-- live in VIEWS so that the source of truth is never altered.
-- ============================================================================

SET search_path TO complaints;


-- ############################################################################
-- SECTION 1: DATA QUALITY INSPECTION
-- ############################################################################

-- 1.1  Null analysis — counts and percentages per column
SELECT
    COUNT(*) AS total_rows,
    ROUND(100.0 * COUNT(*) FILTER (WHERE sub_product IS NULL) / COUNT(*), 1)                  AS sub_product_null_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE sub_issue IS NULL) / COUNT(*), 1)                     AS sub_issue_null_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE consumer_complaint_narrative IS NULL) / COUNT(*), 1)  AS narrative_null_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE company_public_response IS NULL) / COUNT(*), 1)       AS public_response_null_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE state IS NULL) / COUNT(*), 1)                         AS state_null_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE zipcode IS NULL) / COUNT(*), 1)                       AS zipcode_null_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE tags IS NULL) / COUNT(*), 1)                          AS tags_null_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE consumer_consent_provided IS NULL) / COUNT(*), 1)     AS consent_null_pct
FROM consumer_complaints;


-- 1.2  Duplicate check — complaint_id should be unique
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT complaint_id) AS unique_complaints,
    COUNT(*) - COUNT(DISTINCT complaint_id) AS duplicates
FROM consumer_complaints;


-- 1.3  Date sanity — processing lag between receipt and company routing
--      Negative lag = data quality issue (sent before received)
SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (WHERE date_sent_to_company < date_received) AS negative_lag_rows,
    COUNT(*) FILTER (WHERE date_sent_to_company = date_received) AS same_day_rows,
    COUNT(*) FILTER (WHERE date_sent_to_company > date_received) AS positive_lag_rows,
    ROUND(AVG(date_sent_to_company - date_received), 1) AS avg_lag_days,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY date_sent_to_company - date_received) AS median_lag_days,
    MAX(date_sent_to_company - date_received) AS max_lag_days
FROM consumer_complaints;


-- 1.4  Categorical value validation — check for unexpected values
--      timely_response should only be Yes/No
SELECT timely_response, COUNT(*) AS cnt
FROM consumer_complaints
GROUP BY timely_response
ORDER BY cnt DESC;

--      consumer_disputed? should only be Yes/No
SELECT "consumer_disputed?", COUNT(*) AS cnt
FROM consumer_complaints
GROUP BY "consumer_disputed?"
ORDER BY cnt DESC;

--      company_response_to_consumer — known categories
SELECT company_response_to_consumer, COUNT(*) AS cnt
FROM consumer_complaints
GROUP BY company_response_to_consumer
ORDER BY cnt DESC;

--      submitted_via — known channels
SELECT submitted_via, COUNT(*) AS cnt
FROM consumer_complaints
GROUP BY submitted_via
ORDER BY cnt DESC;


-- 1.5  Zipcode format check — some zipcodes have 'X' masking
SELECT
    COUNT(*) AS total_with_zip,
    COUNT(*) FILTER (WHERE zipcode ~ '^[0-9]{5}$') AS clean_5digit,
    COUNT(*) FILTER (WHERE zipcode LIKE '%X%') AS masked_zips,
    COUNT(*) FILTER (WHERE LENGTH(zipcode) <> 5 AND zipcode NOT LIKE '%X%') AS other_format
FROM consumer_complaints
WHERE zipcode IS NOT NULL;


-- 1.6  Outlier detection — companies with very few complaints
SELECT
    CASE
        WHEN complaint_count = 1 THEN '1 complaint'
        WHEN complaint_count BETWEEN 2 AND 5 THEN '2-5 complaints'
        WHEN complaint_count BETWEEN 6 AND 20 THEN '6-20 complaints'
        WHEN complaint_count BETWEEN 21 AND 100 THEN '21-100 complaints'
        WHEN complaint_count BETWEEN 101 AND 1000 THEN '101-1000 complaints'
        ELSE '1000+ complaints'
    END AS company_size_band,
    COUNT(*) AS company_count
FROM (
    SELECT company, COUNT(*) AS complaint_count
    FROM consumer_complaints
    GROUP BY company
) company_volumes
GROUP BY 1
ORDER BY MIN(complaint_count);


-- ############################################################################
-- SECTION 2: CLEANED ANALYTICAL VIEW
-- ############################################################################
-- This view applies all cleaning transformations in one place:
--   • Calculates processing_lag_days
--   • Flags negative-lag records for exclusion
--   • Fills null sub_product/sub_issue with 'Not Specified'
--   • Extracts year, month, quarter from date_received
--   • Creates boolean flags from tags column
--   • Categorizes response types into broader groups
--   • Cleans zipcode to 3-digit prefix for geographic aggregation
-- ############################################################################

CREATE OR REPLACE VIEW vw_complaints_cleaned AS
SELECT
    complaint_id,
    date_received,
    date_sent_to_company,

    -- Processing lag
    (date_sent_to_company - date_received) AS processing_lag_days,
    CASE
        WHEN (date_sent_to_company - date_received) < 0 THEN TRUE
        ELSE FALSE
    END AS is_negative_lag,

    -- Date dimensions
    EXTRACT(YEAR FROM date_received)::INTEGER    AS complaint_year,
    EXTRACT(MONTH FROM date_received)::INTEGER   AS complaint_month,
    EXTRACT(QUARTER FROM date_received)::INTEGER AS complaint_quarter,
    TO_CHAR(date_received, 'YYYY-MM')            AS complaint_year_month,
    TO_CHAR(date_received, 'Day')                AS complaint_day_of_week,

    -- Product hierarchy
    product,
    COALESCE(sub_product, 'Not Specified') AS sub_product,

    -- Issue hierarchy
    issue,
    COALESCE(sub_issue, 'Not Specified') AS sub_issue,

    -- Company
    company,

    -- Geography
    state,
    zipcode,
    LEFT(zipcode, 3) AS zip3_prefix,

    -- Submission channel
    submitted_via,

    -- Demographic flags (derived from tags)
    CASE WHEN tags LIKE '%Older American%' THEN TRUE ELSE FALSE END AS is_older_american,
    CASE WHEN tags LIKE '%Servicemember%'  THEN TRUE ELSE FALSE END AS is_servicemember,
    tags,

    -- Resolution
    company_response_to_consumer,
    CASE
        WHEN company_response_to_consumer IN ('Closed with monetary relief', 'Closed with relief')
            THEN 'Relief - Monetary'
        WHEN company_response_to_consumer = 'Closed with non-monetary relief'
            THEN 'Relief - Non-Monetary'
        WHEN company_response_to_consumer = 'Closed with explanation'
            THEN 'Closed - Explanation'
        WHEN company_response_to_consumer IN ('Closed', 'Closed without relief')
            THEN 'Closed - No Relief'
        WHEN company_response_to_consumer = 'In progress'
            THEN 'In Progress'
        WHEN company_response_to_consumer = 'Untimely response'
            THEN 'Untimely'
        ELSE company_response_to_consumer
    END AS response_category,

    -- Outcome flags
    timely_response,
    CASE WHEN timely_response = 'Yes' THEN TRUE ELSE FALSE END AS is_timely,
    "consumer_disputed?",
    CASE WHEN "consumer_disputed?" = 'Yes' THEN TRUE ELSE FALSE END AS is_disputed,

    -- Narrative availability
    CASE WHEN consumer_complaint_narrative IS NOT NULL THEN TRUE ELSE FALSE END AS has_narrative

FROM consumer_complaints;


-- ############################################################################
-- SECTION 3: VIEW VALIDATION
-- ############################################################################

-- 3.1  Row count should match source
SELECT
    (SELECT COUNT(*) FROM consumer_complaints) AS raw_count,
    (SELECT COUNT(*) FROM vw_complaints_cleaned) AS view_count;

-- 3.2  Negative lag records count (flagged, not removed)
SELECT
    is_negative_lag,
    COUNT(*) AS cnt
FROM vw_complaints_cleaned
GROUP BY is_negative_lag;

-- 3.3  Response category mapping verification
SELECT
    company_response_to_consumer AS original,
    response_category AS mapped,
    COUNT(*) AS cnt
FROM vw_complaints_cleaned
GROUP BY 1, 2
ORDER BY cnt DESC;

-- 3.4  Demographic flag verification
SELECT
    is_older_american,
    is_servicemember,
    COUNT(*) AS cnt
FROM vw_complaints_cleaned
GROUP BY 1, 2
ORDER BY cnt DESC;

-- 3.5  Sample from cleaned view
SELECT *
FROM vw_complaints_cleaned
LIMIT 10;
