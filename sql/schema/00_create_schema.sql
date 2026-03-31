-- ============================================================================
-- CONSUMER COMPLAINT DATA ANALYTICS PROJECT
-- Script:  00_create_schema.sql
-- Purpose: Create schema and table DDL for CFPB consumer complaint data
-- Target:  PostgreSQL 14+ / pgAdmin 4
-- Author:  Customer Experience & Compliance Analytics Team
-- ============================================================================


-- ============================================================================
-- STEP 1: CREATE DEDICATED SCHEMA
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS complaints;
SET search_path TO complaints;


-- ============================================================================
-- STEP 2: DROP TABLE IF EXISTS (for re-runnability)
-- ============================================================================

DROP TABLE IF EXISTS consumer_complaints CASCADE;


-- ============================================================================
-- STEP 3: CREATE TABLE — consumer_complaints
-- ============================================================================
-- Single denormalized source table: 555,957 records, 18 columns
-- Date range: 2011-12 to 2016-04
-- Primary key: complaint_id (unique integer per CFPB record)
-- ============================================================================

CREATE TABLE consumer_complaints (
    -- Identifiers
    complaint_id                INTEGER         PRIMARY KEY,

    -- Dates
    date_received               DATE            NOT NULL,
    date_sent_to_company        DATE            NOT NULL,

    -- Product classification
    product                     VARCHAR(30)     NOT NULL,
    sub_product                 VARCHAR(50),

    -- Issue classification
    issue                       VARCHAR(50)     NOT NULL,
    sub_issue                   VARCHAR(50),

    -- Company
    company                     VARCHAR(80)     NOT NULL,

    -- Consumer geography
    state                       CHAR(2),
    zipcode                     VARCHAR(10),

    -- Submission & demographics
    submitted_via               VARCHAR(15)     NOT NULL,
    tags                        VARCHAR(35),

    -- Narrative & consent (mostly null — retained for completeness)
    consumer_complaint_narrative TEXT,
    consumer_consent_provided   VARCHAR(25),
    company_public_response     VARCHAR(125),

    -- Resolution & outcome
    company_response_to_consumer VARCHAR(35)    NOT NULL,
    timely_response             VARCHAR(3)      NOT NULL,
    "consumer_disputed?"        VARCHAR(3)      NOT NULL
);


-- ============================================================================
-- STEP 4: CREATE INDEXES
-- ============================================================================
-- Indexes are designed to accelerate the four analytical focus areas:
--   1. Complaint Volume & Trends       → date_received, product, issue
--   2. Resolution Effectiveness        → company_response_to_consumer, consumer_disputed?
--   3. Timeliness & Channel Performance → submitted_via, timely_response
--   4. Geographic & Demographic        → state, tags
-- ============================================================================

-- Date-based queries (trends, seasonality, YoY comparisons)
CREATE INDEX idx_cc_date_received ON consumer_complaints (date_received);
CREATE INDEX idx_cc_date_sent     ON consumer_complaints (date_sent_to_company);

-- Product & issue analysis
CREATE INDEX idx_cc_product       ON consumer_complaints (product);
CREATE INDEX idx_cc_issue         ON consumer_complaints (issue);

-- Company-level analysis
CREATE INDEX idx_cc_company       ON consumer_complaints (company);

-- Resolution & outcome analysis
CREATE INDEX idx_cc_response      ON consumer_complaints (company_response_to_consumer);
CREATE INDEX idx_cc_disputed      ON consumer_complaints ("consumer_disputed?");
CREATE INDEX idx_cc_timely        ON consumer_complaints (timely_response);

-- Channel & geographic analysis
CREATE INDEX idx_cc_submitted_via ON consumer_complaints (submitted_via);
CREATE INDEX idx_cc_state         ON consumer_complaints (state);

-- Demographic tags
CREATE INDEX idx_cc_tags          ON consumer_complaints (tags);

-- Composite indexes for common query patterns
CREATE INDEX idx_cc_product_date  ON consumer_complaints (product, date_received);
CREATE INDEX idx_cc_company_date  ON consumer_complaints (company, date_received);
CREATE INDEX idx_cc_state_product ON consumer_complaints (state, product);


-- ============================================================================
-- STEP 5: VERIFY
-- ============================================================================
-- Run after data load to confirm row count and structure:

-- SELECT COUNT(*) AS total_rows FROM consumer_complaints;
-- Expected: 555,957

-- SELECT * FROM consumer_complaints LIMIT 5;
