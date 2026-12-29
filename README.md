# Telecom Customer Churn & Revenue Analysis — Morocco

**2024–2025 | End-to-End Data Analytics Project**

An analytical case study of a fictional Moroccan telecom provider, exploring customer retention, subscription patterns, monthly churn, billing performance and outstanding payments. The project combines SQL Server, Power BI and an interactive web dashboard to translate raw data into business insights.

[**Explore the interactive dashboard**](https://telecom-churn-morocco-analytics.looseisle128.chatgpt.site)

No Power BI account is required to explore the web version.

## Business objectives

- Measure customer churn and retention across the reporting period.
- Compare churn by contract type, internet plan and city.
- Identify the most frequently recorded reasons for cancellation.
- Monitor billing, collections and outstanding balances.
- Explore monthly trends and identify areas for further business investigation.

## Tools & technologies

| Tool | Purpose |
| --- | --- |
| SQL Server / SSMS | Data quality checks, cleaning, views and business analysis |
| Power BI Desktop | Data modeling and interactive reporting |
| Power Query | Data preparation |
| DAX | Business measures and KPIs |
| HTML, CSS and JavaScript | Interactive web dashboard |
| Python | Generation of aggregated dashboard data |

## Analytical workflow

1. **Data preparation:** Load the synthetic customer, subscription, payment and churn tables into SQL Server.
2. **Data quality:** Identify missing categories, duplicate invoices, inconsistent text formatting and integrity issues.
3. **Data cleaning:** Create SQL views to standardize categories and remove duplicate invoice records without modifying the raw tables.
4. **Data analysis:** Calculate customer retention, churn, billing and collection metrics using SQL.
5. **Data modeling:** Connect the cleaned tables and date dimension in Power BI using appropriate relationships.
6. **Visualization:** Build two interactive Power BI reporting pages and a shareable web edition.

## Key performance indicators

| Customer & retention KPI | Result |
| --- | ---: |
| Customers exposed | 5,000 |
| Active customers at the end of the period | 3,869 |
| Churned customers | 1,131 |
| Observed churn share | 22.62% |
| Active monthly recurring revenue (MRR) | 987,281 MAD |
| Monthly fees associated with churned subscriptions | 274,119 MAD |

| Revenue & collections KPI | Result |
| --- | ---: |
| Clean invoice count | 84,172 |
| Total billed | 21,358,128 MAD |
| Total collected on invoices | 20,228,900 MAD |
| Collection rate | 94.71% |
| Outstanding amount | 1,129,228 MAD |

## Key business insights

### Churn by contract type

| Contract | Customers exposed | Churned | Observed churn share |
| --- | ---: | ---: | ---: |
| Month-to-month | 2,294 | 778 | 33.91% |
| One year | 1,639 | 269 | 16.41% |
| Two years | 1,067 | 84 | 7.87% |

Month-to-month subscriptions have the highest observed churn share, making this segment a useful starting point for retention investigation.

### Churn by internet plan

| Plan | Customers exposed | Churned | Observed churn share |
| --- | ---: | ---: | ---: |
| Basic | 1,896 | 487 | 25.69% |
| Standard | 1,979 | 414 | 20.92% |
| Premium | 1,125 | 230 | 20.44% |

The Basic plan has the highest observed churn share. Pricing, service experience and customer needs would be useful topics to investigate in a real business.

### Revenue and collections

The business collected 94.71% of the invoiced amount, leaving approximately 1.13 million MAD outstanding. Monitoring payment status and segment-level balances can help prioritize collection follow-up.

These patterns are descriptive. They do not establish that contract duration, internet plan or any other factor causes churn.

## Dashboard pages

### 1. Customer Churn Overview

- Customer exposure, active customers, churned customers and observed churn share.
- Churn by contract type and internet plan.
- Monthly churn rate and recorded cancellation reasons.
- Interactive filters for year, city and contract type.

<!-- After uploading the first dashboard screenshot, uncomment this line:
![Customer Churn Overview](screenshots/churn_overview.png)
-->

### 2. Revenue & Collections

- Total billed, total collected, collection rate and outstanding amount.
- Billed vs. collected by contract type.
- Outstanding balance by internet plan.
- Monthly billing and collection trends.
- Invoice payment status.

<!-- After uploading the second dashboard screenshot, uncomment this line:
![Revenue and Collections](screenshots/revenue_collections.png)
-->

### 3. Interactive web edition

The [live dashboard](https://telecom-churn-morocco-analytics.looseisle128.chatgpt.site) provides both analytical pages, filters for year, city, contract and internet plan, monthly trends, and filtered CSV export. The web edition uses aggregated synthetic records rather than a connection to the Power BI report or a live customer database.

## Data quality

The raw dataset contains 5,000 customers, 5,000 subscriptions, 84,272 invoice records and 1,131 cancellation events. Cleaning removes 100 duplicate invoice records, leaving 84,172 unique invoices. Missing city and churn-reason categories are retained as Unknown. Missing payment methods are handled according to invoice status, and inconsistent category spacing and case are normalized.

## Metric definitions

- **Customers exposed:** subscriptions already active at the start of the selected period plus subscriptions started during that period.
- **Observed churn share:** churned customers divided by exposed customers.
- **Monthly churn rate:** cancellations from the opening active population divided by that opening population. This differs from observed churn share.
- **Collection rate:** amounts collected on invoices divided by their billed amount.
- **Outstanding amount:** billed amount minus collected amount, as of December 31, 2025. Outstanding does not necessarily mean overdue.
- **Churned MRR:** sum of recurring monthly fees associated with the cancelled subscriptions, not cumulative lost revenue.

One subscription per customer is modeled. Subscription start dates may predate the reporting period.

## Suggested repository structure

```text
telecom-customer-churn-analysis-morocco/
├── README.md
├── sql/
│   ├── telecom_churn_setup.sql
│   ├── 01_data_quality.sql
│   ├── 02_data_cleaning.sql
│   └── 03_business_analysis.sql
├── power-bi/
│   ├── Telecom_Churn.pbix
│   ├── Telecom_Churn.pdf
│   └── Telecom_Modern_Theme.json
├── screenshots/
│   ├── churn_overview.png
│   └── revenue_collections.png
├── docs/
│   ├── index.html
│   ├── styles.css
│   ├── app.js
│   └── data.js
├── build_web_data.py
└── test_dashboard.cjs
```

The Power BI report, PDF and screenshots can be added separately. The SQL files may also be kept at the repository root if preferred.

## How to reproduce the analysis

1. Create an empty SQL Server database named `TelecomChurn`.
2. Run `telecom_churn_setup.sql`, followed by `01_data_quality.sql`, `02_data_cleaning.sql` and `03_business_analysis.sql` in that order.
3. Open the Power BI report, if included, or import `Subscriptions`, `vw_Customers_Clean`, `vw_Payments_Clean` and `vw_Churn_Clean` into Power BI Desktop.
4. Open `docs/index.html` in a modern browser to explore the static web dashboard locally.

## Disclaimer

All data is synthetic and intended for educational and portfolio purposes. This project does not contain real telecom customer information, represent a real operator, or support claims about the actual Moroccan telecom market.
