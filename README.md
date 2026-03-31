# Project Background

Meridian Financial Group is a diversified U.S. financial services company established in 2010, offering mortgage lending, credit cards, student loans, consumer banking, and debt collection services across all 50 states. The company processes over 500,000 customer interactions annually and is regulated under CFPB (Consumer Financial Protection Bureau) oversight.

As a data analyst on the **Customer Experience & Compliance Analytics** team, I was tasked with analyzing over 555,000 consumer complaint records filed with the CFPB to identify systemic service failures, measure resolution effectiveness, and surface geographic and demographic patterns that could inform operational improvements and reduce regulatory risk.

Insights and recommendations are provided on the following key areas:

- **Complaint Volume & Trend Analysis:** Evaluation of complaint volume over time, seasonal patterns, and the product categories and issue types driving the highest complaint loads.
- **Company Response & Resolution Effectiveness:** Assessment of how complaints are being resolved (monetary relief, non-monetary relief, explanation, closure), and how resolution type correlates with consumer dispute rates.
- **Operational Timeliness & Channel Performance:** Analysis of response timeliness rates, processing lag between complaint receipt and company routing, and performance differences across submission channels (web, phone, referral, postal mail, email, fax).
- **Geographic & Demographic Patterns:** Identification of state-level complaint concentrations, complaint intensity relative to population, and patterns among tagged demographic groups (Older Americans, Servicemembers).

The SQL queries used to inspect and clean the data for this analysis can be found here [[link]](sql/cleaning/02_data_cleaning.sql).

Targeted SQL queries regarding various business questions can be found here [[link]](sql/analysis/04_business_queries.sql).

An interactive Power BI dashboard used to report and explore complaint trends is available as a [PDF export](powerbi/consumer_complaints_data_analytics.pdf).



# Data Structure & Initial Checks

Meridian's complaint analytics database consists of a single denormalized source table — `consumer_complaints` — containing 555,957 records spanning 2012 to 2015. Each record represents one consumer complaint filed with the CFPB. A description of the key fields is as follows:

- **complaint_id:** Unique identifier for each complaint record.
- **date_received / date_sent_to_company:** Timestamps marking when the CFPB received the complaint and when it was routed to the company, enabling processing lag calculations.
- **product / sub_product:** The financial product category the complaint pertains to (e.g., Mortgage, Credit Card, Student Loan, Debt Collection, Credit Reporting) and its sub-classification.
- **issue / sub_issue:** The specific complaint issue raised by the consumer (e.g., Loan Modification, Incorrect Information on Credit Report, False Statements or Representation).
- **company:** The financial institution named in the complaint.
- **state / zipcode:** Geographic location of the consumer filing the complaint.
- **submitted_via:** The channel through which the complaint was submitted (Web, Phone, Referral, Postal Mail, Email, Fax).
- **company_response_to_consumer:** The resolution type provided by the company (Closed with Explanation, Closed with Monetary Relief, Closed with Non-Monetary Relief, Closed).
- **timely_response:** Whether the company responded within the CFPB's mandated timeframe (Yes/No).
- **consumer_disputed?:** Whether the consumer disputed the company's response (Yes/No).
- **tags:** Demographic tags identifying vulnerable populations (Older American, Servicemember), where applicable.

Prior to analysis, the raw data was loaded into PostgreSQL and profiled for quality. A cleaning view (`vw_complaints_cleaned`) was created to add derived fields — processing lag in days, date dimensions (year, month, quarter, day of week), demographic boolean flags, and response category groupings — without modifying the underlying table. For Power BI, the data was transformed into a star schema with seven dimension tables (`dim_date`, `dim_product`, `dim_issue`, `dim_company`, `dim_geography`, `dim_channel`, `dim_response`) and one fact table (`fact_complaints`).



# Executive Summary

### Overview of Findings

Across 555,957 complaints filed between 2012 and 2015, mortgage and debt collection products together account for over half of all complaint volume (52%), while credit reporting complaints are growing fastest year-over-year. The vast majority of complaints (72.7%) are closed with explanation only — yet this resolution type carries the highest dispute rate among consumers, signaling a systemic gap between company responses and consumer expectations. Operationally, the CFPB maintains a 97.5% timely response rate with an average processing lag of just 4.7 days, though sharp geographic disparities emerge when complaint volume is normalized against state population.

![Executive Dashboard](images/executive_dashboard.png)



# Insights Deep Dive

### Complaint Volume & Trend Analysis:

* **Complaint volume grew dramatically over the study period.** Annual filings rose from roughly 3,000 in 2011 (partial year) to a peak of 169,000 in 2015, reflecting the CFPB's expanding mandate and increasing consumer awareness of the complaint process. Year-over-year growth rates were consistently above 40% through 2014.

* **Mortgage complaints dominate total volume but are losing share.** Mortgage accounts for 186K complaints (33.5% of total), but its share of the complaint mix has declined as debt collection (101K) and credit reporting (92K) have grown faster. Credit reporting in particular emerged as the fastest-growing category, more than tripling between 2013 and 2015.

* **Complaint filings are heavily concentrated on weekdays.** Weekend filing rates are significantly lower than weekday rates, with Tuesdays and Wednesdays showing the highest daily averages. This pattern suggests most consumers file complaints during business hours, which has staffing and response-time implications.

* **A long-tail distribution characterizes company complaint volume.** The top 10 companies account for a disproportionate share of complaints across 3,605 total companies, meaning a small number of large institutions drive the majority of complaint volume and regulatory exposure.

![Annual Volume Growth](images/eda_01_annual_volume_growth.png)


### Company Response & Resolution Effectiveness:

* **Explanation-only closures dominate but carry the highest dispute rate.** 72.7% of all complaints are resolved as "Closed with Explanation," yet this category carries a dispute rate of approximately 22.4% — significantly higher than monetary relief (which drops dispute rates substantially). This is the single largest opportunity for improving consumer satisfaction.

* **Monetary and non-monetary relief closures measurably reduce disputes.** Complaints resolved with monetary relief show the lowest dispute rates, and non-monetary relief also outperforms explanation-only closures. This suggests that providing tangible resolution — even non-financial remediation — actually addresses the consumer's underlying concern.

* **Dispute rates vary significantly by product category.** Mortgages lead at 23.2%, followed by consumer loans (22.3%) and credit cards (20.8%). Payday loans have the lowest dispute rate at 15.6%. These differences reflect varying complexity and consumer expectations across product lines.

* **Company-level performance is diverging over time.** Among the top 10 companies by complaint volume, some are meaningfully improving their dispute rates year-over-year while others are deteriorating. Mercedes-Benz Financial Services shows the highest dispute rate (32.7%) among the top companies, while Fidelity National Information Services carries a 23.1% dispute rate on nearly 1,000 complaints.

![Resolution vs Disputes](images/eda_07_resolution_vs_disputes.png)


### Operational Timeliness & Channel Performance:

* **The overall timely response rate is strong at 97.5%, with an average processing lag of 4.7 days.** Over 42% of complaints are routed to companies on the same day they are received, and nearly 70% are routed within 3 days, indicating efficient CFPB routing operations.

* **Web submission dominates and continues growing as a channel share.** Web is the primary submission channel (65% of total volume), and its share has expanded over time as traditional channels (postal mail, fax) decline. The shift toward digital submission is consistent across all product categories.

* **Channel-level outcome differences are modest compared to resolution type effects.** While postal mail shows slightly higher timely response rates and monetary relief rates than web, the gap is small. The more significant driver of consumer outcomes is the resolution type itself, not the submission channel.

* **Traditional and digital channels show nearly identical timeliness.** Traditional channels achieve a 97.84% timely rate compared to 97.21% for digital — a negligible gap. This suggests the CFPB's routing infrastructure performs consistently regardless of intake method.

![Channel Scorecard](images/eda_11_channel_scorecard.png)


### Geographic & Demographic Patterns:

* **California, Florida, Texas, and New York together account for a disproportionate share of complaints.** These four states combine for over 40% of total complaint volume, with California alone contributing approximately 8,500+ bank account and 9,000+ credit card complaints. However, high raw volume partially reflects population size.

* **Population-normalized complaint rates reveal hidden hotspots.** When adjusted for population, several smaller states show disproportionately high complaint intensity that is not visible in raw volume rankings. These states may warrant targeted operational attention or compliance review.

* **The South region leads with 39.2% of all complaints, followed by the West (25.2%), Northeast (19.0%), and Midwest (15.4%).** Regional concentration aligns broadly with population distribution but reveals that southern states carry a slightly outsized complaint burden.

* **Older Americans and Servicemembers show distinct patterns.** Older Americans have a slightly higher dispute rate (21.3%) and higher monetary relief rate (8.7%) compared to the general population (20.0% and 7.9% respectively). Servicemembers show the lowest timely response rate (96.5%) among demographic groups, suggesting a potential gap in service quality for military-affiliated consumers. Product mix also differs: Older Americans over-index on mortgage complaints, while Servicemembers show higher relative concentration in debt collection.

![Demographic Comparison](images/eda_14_demographic_comparison.png)



# Recommendations:

Based on the insights and findings above, we recommend the Customer Experience and Compliance leadership team consider the following:

* Explanation-only closures represent 72.7% of resolutions but carry the highest dispute rate at 22.4%, contributing tens of thousands of consumer disputes annually. **Implement a targeted pilot program to shift 10-15% of explanation-only closures toward non-monetary relief (e.g., fee waivers, process corrections, escalation commitments) for the highest-dispute product categories — mortgage and consumer loans — where dispute rates exceed 22%.**

* Mortgage complaints dominate total volume (186K) but credit reporting is the fastest-growing category and already ranks third at 92K complaints. **Allocate additional compliance resources to credit reporting operations, including dedicated quality assurance review of dispute responses and proactive monitoring of the issues driving the fastest volume growth (incorrect information, account status disputes).**

* Servicemembers receive timely responses at only 96.5% compared to the overall 97.5% rate, and their dispute rate is elevated at 20.9%. **Establish a dedicated Servicemember complaint handling queue with expedited routing and specialized response protocols, aligned with CFPB expectations around SCRA (Servicemembers Civil Relief Act) compliance.**

* Company-level performance is diverging — some top-10 companies are improving dispute rates while others are worsening. **Create a quarterly company performance scorecard comparing dispute rates, timeliness, and relief rates across the top 20 companies by volume, with formal escalation triggers when a company's dispute rate exceeds its product-category benchmark by more than 5 percentage points.**

* Population-normalized complaint rates reveal geographic hotspots not visible in raw volume rankings, and the South region carries a disproportionate 39.2% of total complaints. **Conduct targeted compliance reviews in the top 10 states by complaints-per-100K-population, prioritizing states where both complaint intensity and dispute rates exceed national averages, to identify localized service quality gaps or regulatory risks.**



# Assumptions and Caveats:

Throughout the analysis, multiple assumptions were made to manage challenges with the data. These assumptions and caveats are noted below:

* The `consumer_complaint_narrative` and `company_public_response` columns were largely null in the dataset (88.0% and 84.7% respectively) and were excluded from the core analysis. No text-based sentiment or narrative analysis was performed.

* The `consumer_consent_provided` column was 77.8% null and was excluded. It is assumed that consent status does not affect the complaint resolution patterns analyzed here.

* The `tags` column (Older American, Servicemember) was populated for only approximately 14% of records. Demographic analysis based on these tags reflects only the tagged subset and may not be representative of the full consumer population.

* Where `sub_product` or `sub_issue` values were missing (approximately 29% and 62% of records respectively), analysis was conducted at the parent `product` and `issue` level. Missing sub-categories were not imputed.

* Processing lag was calculated as the difference between `date_sent_to_company` and `date_received`. A total of 7,057 records had negative processing lags (sent date preceding received date); these were flagged as data quality issues and excluded from processing lag calculations but retained in all other analyses.

* The dataset spans 2011–2016, but 2011 (3K complaints) and 2016 (51K complaints) represent partial years. Year-over-year growth analysis focused on the complete years of 2012–2015 to avoid distortion from partial-year data.

* The dispute rate metric reflects the subset of consumers who actively disputed the company's response. Consumers who were dissatisfied but did not formally dispute are not captured, meaning the true dissatisfaction rate may be higher than reported.



# Repository Structure

```
consumer-complaints-analytics/
│
├── data/
│   ├── raw/                                    ← Original CFPB complaint CSV (gitignored)
│   │   └── consumer_complaints.csv
│   └── processed/                              ← Star schema CSVs for Power BI (gitignored)
│       ├── dim_channel.csv
│       ├── dim_company.csv
│       ├── dim_date.csv
│       ├── dim_geography.csv
│       ├── dim_issue.csv
│       ├── dim_product.csv
│       ├── dim_response.csv
│       └── fact_complaints.csv
│
├── sql/
│   ├── schema/
│   │   ├── 00_create_schema.sql                ← PostgreSQL DDL and indexing
│   │   └── 01_load_data.sql                    ← Data loading instructions (COPY + pgAdmin)
│   ├── cleaning/
│   │   └── 02_data_cleaning.sql                ← Data quality checks + vw_complaints_cleaned
│   ├── exploration/
│   │   └── 03_exploratory_queries.sql          ← 30 analytical queries across 4 focus areas
│   └── analysis/
│       └── 04_business_queries.sql             ← Targeted business questions
│
├── python/
│   └── notebooks/
│       ├── 01_data_profiling.ipynb             ← Dataset profiling, quality assessment, distributions
│       ├── 02_eda_analysis.ipynb               ← Comprehensive EDA across all focus areas (17 charts)
│       └── 03_focus_analysis.ipynb             ← Deep-dive statistical analysis (7 charts)
│
├── powerbi/
│   ├── consumer_complaints_data_analytics.pdf  ← Dashboard export (4 pages)
│   └── dax_measures.dax                        ← All DAX measures used in the dashboard
│
├── images/                                     ← All charts generated by Python notebooks
│   ├── 01_null_rates.png ... 08_issues_by_product.png       (Phase 1: profiling)
│   ├── eda_01_annual_volume_growth.png ... eda_17_pareto_analysis.png  (Phase 4: EDA)
│   ├── focus_01_dispute_cost.png ... focus_07_demographic_products.png (Phase 5: focus)
│   └── executive_dashboard.png                 ← Dashboard screenshot
│
├── docs/
│   └── data_dictionary.md                      ← Field-level data dictionary with null rates
│
├── .gitignore
└── README.md
```



# Tools and Technologies

| Layer | Tool | Purpose |
|-------|------|---------|
| Database | PostgreSQL 14+ / pgAdmin 4 | Schema design, data loading, cleaning views, analytical queries |
| Analysis | Python 3 (pandas, matplotlib, seaborn, scipy) | Data profiling, EDA, statistical testing, visualization |
| Notebooks | Jupyter Notebook | Reproducible analysis with inline charts and narrative |
| Dashboard | Power BI Desktop | Interactive 4-page dashboard with DAX measures and star schema |
| Data Model | Star Schema (7 dimensions, 1 fact) | Optimized for Power BI slicing and cross-filtering |
| Version Control | Git / GitHub | Repository management and portfolio publishing |
