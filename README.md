# E-Commerce Customer Retention & RFM Segmentation Analysis

**By Harsh Arora** | SQL (SQLite) + Python (Pandas, Matplotlib, Seaborn) | Excel | Power BI

## Business problem

An e-commerce marketplace (Olist dataset, Brazil) has plenty of orders but very few repeat buyers. This project answers three simple questions:

1. How bad is the one-time buyer problem, really?
2. Which customers are worth targeting first to get a second order?
3. Does a late first delivery hurt the chance of a repeat purchase?

## Data

Three source tables were joined in SQL:

| Table | What it contains |
|---|---|
| `orders` | Order status and all delivery timestamps |
| `customers` | Customer IDs, city and state |
| `order_items` | Item price and freight value per order |

Only **delivered** orders with a delivery date were kept. That gave **96,470 clean delivered orders** from **93,350 unique customers** (using `customer_unique_id`, because one person can have many `customer_id` values — 99,441 customer rows map to 96,096 actual people).

> Note: the raw CSV files are not stored in this repo. They were loaded from a local Drive folder in the notebook (`olist_orders_dataset.csv`, `olist_customers_dataset.csv`, `olist_order_items_dataset.csv` — the public Olist dataset). Add the Kaggle source link / data folder here before sharing widely.

## Tools and skills shown

- **SQL (SQLite):** multi-table `INNER JOIN`, CTEs (`WITH`), window function `NTILE(4)`, `CASE WHEN` segmentation, `JULIANDAY` date maths
- **Python:** Pandas for loading data into SQLite and running queries, Matplotlib + Seaborn for charts
- **Excel:** KPI and segment summary workbook (`excel/RFM_Retention_Summary.xlsx`)
- **Power BI:** dashboard build guide with DAX measures (`powerbi/PowerBI_Build_Guide.md`)

## How the analysis works

1. Load the 3 CSVs into a SQLite database (`ecommerce.db`).
2. Join the tables and keep only delivered orders → `clean_orders` (one row per order, with product revenue, shipping cost and total order value).
3. Check headline KPIs, monthly trend, one-time vs repeat buyers, and top states.
4. Build RFM per customer: **Recency** = days since last order, **Frequency** = number of orders, **Monetary** = total spend. Recency and Monetary are scored 1–4 with `NTILE(4)`; Frequency is scored by rule (1 order = 1, 2 orders = 3, 3+ orders = 4) because almost everyone ordered only once.
5. Put every customer into one of 5 business segments (see below).
6. Compare repeat-buyer rate for customers whose first delivery was late vs on time / early.

## Key findings

- **Total gross revenue R$15,418,394.83, average order value R$159.83** across 96,470 delivered orders.
- **97.00% of customers (90,549 of 93,350) ordered only once.** Repeat buyers are just 3.00% (2,573 with 2 orders + 228 with 3+). Growth is coming from new customers, not retention.
- One-time buyers still bring **94.40% of revenue** (R$14,554,207.37), so even a small lift in second orders is worth a lot.
- **Recent High-Value Newcomers are 12.11% of customers (11,309)** but **19.52% of revenue** (R$3,009,090.00), average spend R$266.08, last order ~58 days ago. This is the best first target for a second-order campaign.
- Champions (repeat + recent) are only **1.66%** of customers; At-Risk Loyalists are **1.34%** and have not ordered for ~352 days on average.
- **Late first delivery lowers repeat buying:** repeat rate **2.52%** after a late first delivery (7,605 customers) vs **3.04%** after on-time/early delivery (85,745 customers) — about 17% lower in relative terms.
- Revenue is concentrated in **SP (R$5,768,518.23, 40,494 orders)**, then RJ and MG. Average delivery is fastest in SP (8.8 days) and much slower in BA (19.3 days), RJ/RS (15.3 days).

### RFM segments

| Segment | Customers | % customers | Revenue (R$) | % revenue | Avg spend (R$) | Avg days since last order |
|---|---:|---:|---:|---:|---:|---:|
| Hibernating / Lost One-Timers | 45,424 | 48.66% | 7,244,404.44 | 46.99% | 159.48 | 363 |
| Recent Standard Buyers | 33,816 | 36.22% | 4,300,712.93 | 27.89% | 127.18 | 129 |
| Recent High-Value Newcomers | 11,309 | 12.11% | 3,009,090.00 | 19.52% | 266.08 | 58 |
| Champions (Repeat & Recent) | 1,549 | 1.66% | 487,451.27 | 3.16% | 314.69 | 112 |
| At-Risk Loyalists (Past Repeat Buyers) | 1,252 | 1.34% | 376,736.19 | 2.44% | 300.91 | 352 |

## Charts

### 1. Monthly gross revenue trend
![Monthly Revenue Trend](chart1_monthly_revenue.png)

### 2. RFM customer segmentation
![RFM Segments](chart2_rfm_segments.png)

### 3. Delivery speed vs repeat purchases
![Delivery vs Retention](chart3_delivery_vs_retention.png)

## Recommendations

1. **Target Recent High-Value Newcomers within 15–21 days** of delivery with a 10–15% second-order voucher, before they drift into Hibernating.
2. **Win back At-Risk Loyalists** (2+ past orders, ~352 days since last order) with a personalised re-engagement offer.
3. **Protect the first delivery:** flag orders at risk of missing the estimated date, especially in slower states (BA, RJ, RS, ES, GO), and message the buyer proactively — a late first delivery is linked to a lower repeat rate.
4. **Measure it properly:** run the voucher as an A/B test on newcomers and track second-order rate, not just clicks.

## Project structure

```
ecommerce-customer-retention-rfm-analysis/
├── README.md
├── ecommerce_rfm_retention_analysis.ipynb   # original notebook (SQL + Python)
├── chart1_monthly_revenue.png
├── chart2_rfm_segments.png
├── chart3_delivery_vs_retention.png
├── sql/
│   └── rfm_retention_analysis.sql           # all queries in one file
├── excel/
│   └── RFM_Retention_Summary.xlsx           # KPI / segment / delivery tables
├── report/
│   ├── RFM_Retention_Report.pdf
│   └── RFM_Retention_Report.docx
└── powerbi/
    └── PowerBI_Build_Guide.md               # dashboard pages + DAX measures
```

## Limitations

- Raw data is not in this repo (see Data note above), so the notebook cannot be re-run from the repo alone yet.
- Frequency scoring is rule-based because 97% of customers ordered once — normal quartile scoring would not separate anyone.
- The delivery comparison shows association, not proof that lateness alone caused the lower repeat rate.
- Revenue uses item price + freight from `order_items`; refunds, vouchers and payment method are not analysed.
