# Project Background

Meridian Financial Group is a diversified U.S. financial services company established in 2010, offering mortgage lending, credit cards, student loans, consumer banking, and debt collection services across all 50 states. The company processes over 500,000 customer interactions annually and is regulated under CFPB (Consumer Financial Protection Bureau) oversight.

As a data analyst on the **Customer Experience & Compliance Analytics** team, I was tasked with analyzing over 555,000 consumer complaint records filed with the CFPB to identify systemic service failures, measure resolution effectiveness, and surface geographic and demographic patterns that could inform operational improvements and reduce regulatory risk.

Insights and recommendations are provided on the following key areas:

- **Complaint Volume & Trend Analysis:** Evaluation of complaint volume over time, seasonal patterns, and the product categories and issue types driving the highest complaint loads.
- **Company Response & Resolution Effectiveness:** Assessment of how complaints are being resolved (monetary relief, non-monetary relief, explanation, closure), and how resolution type correlates with consumer dispute rates.
- **Operational Timeliness & Channel Performance:** Analysis of response timeliness rates, processing lag between complaint receipt and company routing, and performance differences across submission channels (web, phone, referral, postal mail, email, fax).
- **Geographic & Demographic Patterns:** Identification of state-level complaint concentrations, complaint intensity relative to population, and patterns among tagged demographic groups (Older Americans, Servicemembers).

The SQL queries used to inspect and clean the data for this analysis can be found here [link].

Targeted SQL queries regarding various business questions can be found here [link].

An interactive Power BI dashboard used to report and explore complaint trends can be found here [link].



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

[Entity Relationship Diagram here]



# Executive Summary

### Overview of Findings

[After completing the analysis, summarize the 3 most important takeaways in 2–3 sentences. For example: "Mortgage and debt collection complaints account for the majority of total volume, with dispute rates significantly higher when companies close complaints with explanation only versus monetary relief. Timeliness rates vary sharply by submission channel, with web-submitted complaints resolved fastest and postal mail lagging behind. Several states show disproportionately high complaint concentrations relative to population, suggesting localized service quality gaps."]

[Visualization, including a graph of overall trends or snapshot of a dashboard]



# Insights Deep Dive
### Complaint Volume & Trend Analysis:

* **Main insight 1.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 2.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 3.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 4.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

[Visualization specific to complaint volume and trends]


### Company Response & Resolution Effectiveness:

* **Main insight 1.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 2.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 3.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 4.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

[Visualization specific to resolution effectiveness]


### Operational Timeliness & Channel Performance:

* **Main insight 1.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 2.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 3.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 4.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

[Visualization specific to timeliness and channel performance]


### Geographic & Demographic Patterns:

* **Main insight 1.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 2.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 3.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

* **Main insight 4.** More detail about the supporting analysis about this insight, including time frames, quantitative values, and observations about trends.

[Visualization specific to geographic and demographic patterns]



# Recommendations:

Based on the insights and findings above, we would recommend the Customer Experience and Compliance leadership team to consider the following:

* Specific observation that is related to a recommended action. **Recommendation or general guidance based on this observation.**

* Specific observation that is related to a recommended action. **Recommendation or general guidance based on this observation.**

* Specific observation that is related to a recommended action. **Recommendation or general guidance based on this observation.**

* Specific observation that is related to a recommended action. **Recommendation or general guidance based on this observation.**

* Specific observation that is related to a recommended action. **Recommendation or general guidance based on this observation.**



# Assumptions and Caveats:

Throughout the analysis, multiple assumptions were made to manage challenges with the data. These assumptions and caveats are noted below:

* The `consumer_complaint_narrative` and `company_public_response` columns were entirely null in the dataset and were excluded from the analysis. No text-based sentiment or narrative analysis was performed.

* The `consumer_consent_provided` column was also entirely null and was excluded. It is assumed that consent status does not affect the complaint resolution patterns analyzed here.

* The `tags` column (Older American, Servicemember) was populated for only approximately 14% of records. Demographic analysis based on these tags reflects only the tagged subset and may not be representative of the full consumer population.

* Where `sub_product` or `sub_issue` values were missing (approximately 29% and 54% of records respectively), analysis was conducted at the parent `product` and `issue` level. Missing sub-categories were not imputed.

* Processing lag was calculated as the difference between `date_sent_to_company` and `date_received`. Cases where the sent date preceded the received date (if any) were flagged and excluded as data quality issues.
