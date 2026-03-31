# Consumer Complaints Dataset — Data Dictionary

**Source:** Consumer Financial Protection Bureau (CFPB) Complaint Database
**Records:** 555,957
**Date Range:** 2012-01-01 to 2015-12-31
**Columns:** 18

---

| # | Column | Data Type | Null % | Unique Values | Description | Sample Values |
|---|--------|-----------|--------|---------------|-------------|---------------|
| 1 | `date_received` | str | 0.0% | 1,608 | Date the CFPB received the complaint | 08/30/2013, 09/17/2013, 09/10/2013 |
| 2 | `product` | str | 0.0% | 11 | Financial product category the complaint pertains to | Mortgage, Credit reporting, Student loan |
| 3 | `sub_product` | str | 28.5% | 46 | Sub-classification of the financial product | Other mortgage, Non-federal student loan, Credit card |
| 4 | `issue` | str | 0.0% | 95 | Primary issue raised by the consumer | Loan modification,collection,f, Loan servicing, payments, escr, Incorrect information on credi |
| 5 | `sub_issue` | str | 61.8% | 68 | Sub-classification of the complaint issue | Account status, Repaying your loan, Attempted to collect wrong amo |
| 6 | `consumer_complaint_narrative` | str | 88.0% | 65,646 | Free-text description of the complaint (redacted for PII) | XXXX has claimed I owe them {$, Due to inconsistencies in the , In XX/XX/XXXX my wages that I  |
| 7 | `company_public_response` | str | 84.7% | 10 | Optional public-facing response from the company | Company chooses not to provide, Company believes it acted appr, Company believes complaint cau |
| 8 | `company` | str | 0.0% | 3,605 | Name of the financial institution the complaint was filed against | U.S. Bancorp, Wells Fargo & Company, Navient Solutions, Inc. |
| 9 | `state` | str | 0.9% | 62 | U.S. state or territory of the consumer | CA, NY, MD |
| 10 | `zipcode` | str | 0.8% | 27,052 | ZIP code of the consumer | 95993, 91104, 11764 |
| 11 | `tags` | str | 86.0% | 3 | Demographic tags identifying vulnerable populations | Older American, Servicemember, Older American, Servicemember |
| 12 | `consumer_consent_provided` | str | 77.8% | 4 | Whether consumer consented to publish the narrative | Consent not provided, Other, Consent provided |
| 13 | `submitted_via` | str | 0.0% | 6 | Channel used to submit the complaint | Referral, Postal mail, Email |
| 14 | `date_sent_to_company` | str | 0.0% | 1,557 | Date the CFPB forwarded the complaint to the company | 09/03/2013, 09/18/2013, 08/30/2013 |
| 15 | `company_response_to_consumer` | str | 0.0% | 8 | How the company resolved the complaint | Closed with explanation, Closed with monetary relief, Closed with non-monetary relie |
| 16 | `timely_response` | str | 0.0% | 2 | Whether the company responded within the mandated timeframe | Yes, No |
| 17 | `consumer_disputed?` | str | 0.0% | 2 | Whether the consumer disputed the company resolution | Yes, No |
| 18 | `complaint_id` | int64 | 0.0% | 555,957 | Unique identifier for each complaint record | 511074, 511080, 510473 |

---

## Column Classification

### Fully Populated (0% null) — Core Analytical Columns
date_received, product, issue, company, submitted_via, date_sent_to_company, company_response_to_consumer, timely_response, consumer_disputed?, complaint_id

### Partially Null — Usable with Parent-Level Fallback
sub_product (28.5%), sub_issue (61.8%), state (0.9%), zipcode (0.8%)

### Mostly Null — Limited Analytical Value
consumer_complaint_narrative (88.0%), tags (86.0%), company_public_response (84.7%), consumer_consent_provided (77.8%)