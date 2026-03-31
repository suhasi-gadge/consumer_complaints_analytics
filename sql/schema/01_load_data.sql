-- ============================================================================
-- CONSUMER COMPLAINT DATA ANALYTICS PROJECT
-- Script:  01_load_data.sql
-- Purpose: Load consumer complaints CSV into PostgreSQL
-- Target:  PostgreSQL 14+ / pgAdmin 4
-- ============================================================================

SET search_path TO complaints;


-- ============================================================================
-- OPTION A: COPY COMMAND (via psql or pgAdmin Query Tool)
-- ============================================================================
-- Update the file path below to match your local CSV location.
-- The CSV uses MM/DD/YYYY date format, so we load into a staging approach
-- or use the Import/Export wizard (Option B) which handles this automatically.
--
-- NOTE: PostgreSQL COPY expects ISO dates (YYYY-MM-DD) by default.
-- If your CSV has MM/DD/YYYY dates, use the pgAdmin Import wizard (Option B)
-- or pre-convert the dates. The cleaning script (02_data_cleaning.sql) will
-- handle any remaining date format standardization.
-- ============================================================================

-- If your CSV has already been converted to ISO date format:
-- COPY consumer_complaints FROM 'C:/path/to/consumer_complaints.csv'
--     WITH (FORMAT csv, HEADER true, NULL '');


-- ============================================================================
-- OPTION B: pgAdmin Import/Export Wizard (RECOMMENDED)
-- ============================================================================
-- This is the easiest method and handles date format conversion automatically.
--
-- 1. In pgAdmin, expand: Servers → [your server] → Databases →
--    consumer-complaints-analytics → Schemas → complaints → Tables
--
-- 2. Right-click on "consumer_complaints" → Import/Export Data...
--
-- 3. Settings:
--    ┌──────────────────────────────────────────────────────┐
--    │  Import/Export:  Import                              │
--    │  Filename:       [Browse to consumer_complaints.csv] │
--    │  Format:         csv                                 │
--    │  Header:         Yes (toggle ON)                     │
--    │  Delimiter:      , (comma)                           │
--    │  Quote:          " (double quote)                    │
--    │  Encoding:       UTF-8                               │
--    │  NULL String:    (leave empty)                       │
--    └──────────────────────────────────────────────────────┘
--
-- 4. Go to the "Columns" tab:
--    Ensure all 18 columns are listed and mapped correctly.
--    The column order in the CSV matches the table definition.
--
-- 5. Click OK. The import will process 555,957 rows.
--    This may take 30–60 seconds depending on your machine.
--
-- NOTE ON DATE FORMAT:
--    If the import fails due to date format (the CSV uses MM/DD/YYYY),
--    run this BEFORE importing:
--
--        SET datestyle TO 'MDY';
--
--    Or set it at the session level in the Query Tool before running
--    the import. This tells PostgreSQL to interpret dates as Month/Day/Year.
-- ============================================================================


-- ============================================================================
-- POST-LOAD VALIDATION
-- ============================================================================

-- Total row count (expected: 555,957)
SELECT COUNT(*) AS total_rows FROM consumer_complaints;

-- Column completeness check
SELECT
    COUNT(*)                                                    AS total_rows,
    COUNT(complaint_id)                                         AS complaint_id_populated,
    COUNT(date_received)                                        AS date_received_populated,
    COUNT(product)                                              AS product_populated,
    COUNT(sub_product)                                          AS sub_product_populated,
    COUNT(issue)                                                AS issue_populated,
    COUNT(sub_issue)                                            AS sub_issue_populated,
    COUNT(consumer_complaint_narrative)                          AS narrative_populated,
    COUNT(company)                                              AS company_populated,
    COUNT(state)                                                AS state_populated,
    COUNT(submitted_via)                                        AS submitted_via_populated,
    COUNT(company_response_to_consumer)                         AS response_populated,
    COUNT(timely_response)                                      AS timely_populated,
    COUNT("consumer_disputed?")                                 AS disputed_populated
FROM consumer_complaints;

-- Date range verification
SELECT
    MIN(date_received)  AS earliest_complaint,
    MAX(date_received)  AS latest_complaint,
    MIN(date_sent_to_company) AS earliest_sent,
    MAX(date_sent_to_company) AS latest_sent
FROM consumer_complaints;

-- Quick sample
SELECT * FROM consumer_complaints ORDER BY complaint_id LIMIT 5;
