# Power BI Build Guide — E-Commerce Customer Retention & RFM

Goal: rebuild this analysis as an interactive dashboard a manager can filter by segment and state. Build it yourself page by page; the check values below come from the verified notebook outputs, so you can confirm every measure is correct.

## Data to load

Export these two tables from the notebook's SQLite database (`ecommerce.db`) to CSV, then load them in Power BI:

| Table | Grain | Key columns |
|---|---|---|
| `clean_orders` | one row per delivered order (96,470 rows) | order_id, customer_unique_id, customer_state, order_purchase_timestamp, order_delivered_customer_date, order_estimated_delivery_date, total_order_value |
| `customer_rfm` | one row per customer (93,350 rows) | customer_unique_id, recency_days, frequency, monetary, r_score, f_score, m_score, customer_segment |

Relationship: `customer_rfm[customer_unique_id]` 1 → many `clean_orders[customer_unique_id]`.
Add a simple date table from `order_purchase_timestamp` if you want proper time filters.

> Raw CSVs are not in the repo yet, so export these tables from your Drive/Colab run first.

## DAX measures (with check values)

```DAX
Total Orders = DISTINCTCOUNT(clean_orders[order_id])
-- Check: 96,470

Total Customers = DISTINCTCOUNT(customer_rfm[customer_unique_id])
-- Check: 93,350

Total Revenue = SUM(clean_orders[total_order_value])
-- Check: 15,418,394.83

Average Order Value = DIVIDE([Total Revenue], [Total Orders])
-- Check: 159.83

One-Time Customers =
CALCULATE([Total Customers], customer_rfm[frequency] = 1)
-- Check: 90,549

One-Time % = DIVIDE([One-Time Customers], [Total Customers])
-- Check: 97.00%

Repeat Customers =
CALCULATE([Total Customers], customer_rfm[frequency] > 1)
-- Check: 2,801  (2,573 with 2 orders + 228 with 3+)

Repeat Rate % = DIVIDE([Repeat Customers], [Total Customers])
-- Check: 3.00%

Newcomer Customers =
CALCULATE([Total Customers],
    customer_rfm[customer_segment] = "Recent High-Value Newcomers")
-- Check: 11,309

Newcomer Revenue =
CALCULATE(SUM(customer_rfm[monetary]),
    customer_rfm[customer_segment] = "Recent High-Value Newcomers")
-- Check: 3,009,090.00

Avg Days Since Last Order = AVERAGE(customer_rfm[recency_days])
-- Check by segment: Newcomers 58, Champions 112,
-- Recent Standard 129, At-Risk Loyalists 352, Hibernating 363
```

Delivery flag (calculated column on `clean_orders`):

```DAX
Delivery Status =
IF(clean_orders[order_delivered_customer_date]
   > clean_orders[order_estimated_delivery_date],
   "Late Delivery", "On-Time / Early Delivery")
```

For the first-order delivery view, keep the SQL result as a small summary table (Late: 7,605 customers, 2.52% repeat; On-Time/Early: 85,745 customers, 3.04% repeat) — first-order logic is cleaner in SQL than in DAX.

## Dashboard pages

### Page 1 — Retention Overview
- KPI cards: Total Orders, Total Customers, Total Revenue, Average Order Value, One-Time %, Repeat Rate %
- Line chart: monthly revenue (order month vs Total Revenue) — matches `chart1_monthly_revenue.png`
- Bar chart: one-time vs repeat vs loyal customers (90,549 / 2,573 / 228)
- Slicers: customer_state, order month

### Page 2 — RFM Segments
- Bar chart: % of customers by segment; bar chart: % of revenue by segment — matches `chart2_rfm_segments.png`
- Table: segment, customers, % customers, revenue, % revenue, avg spend, avg days since last order (values in README)
- Highlight card: Recent High-Value Newcomers (11,309 customers, 19.52% of revenue) as the first campaign target
- Slicer: customer_segment (cross-filters Page 1 visuals if you sync slicers)

### Page 3 — Delivery & Geography
- Bar chart: repeat rate by first-delivery status (2.52% late vs 3.04% on-time) — matches `chart3_delivery_vs_retention.png`
- Bar chart / map: revenue by state (SP R$5,768,518.23 on top), with average delivery days as a tooltip
- Table: top 10 states with orders, revenue, avg delivery days

## Finishing touches

- Title each page with the business question, not just the chart type.
- Add a text box on Page 1: "97% of customers order only once — the second order is the growth lever."
- Publish to Power BI Service (or export PDF) and put the link/screenshot in the README.
