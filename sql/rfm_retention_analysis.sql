-- ============================================================
-- E-Commerce Customer Retention & RFM Segmentation Analysis
-- Author: Harsh Arora
-- Database: SQLite (same queries as the notebook, collected in
-- one file so anyone can read the logic without opening Python)
--
-- Source tables (loaded from the Olist CSV files):
--   orders      (olist_orders_dataset.csv)
--   customers   (olist_customers_dataset.csv)
--   order_items (olist_order_items_dataset.csv)
-- ============================================================


-- ------------------------------------------------------------
-- 1. Quick check: how many customer rows vs actual people?
--    One person can have many customer_id values, so we must
--    use customer_unique_id for customer-level analysis.
--    Result: 99,441 rows -> 96,096 actual unique people.
-- ------------------------------------------------------------
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT customer_id) AS total_order_customer_ids,
    COUNT(DISTINCT customer_unique_id) AS actual_unique_people
FROM customers;


-- ------------------------------------------------------------
-- 2. Order status breakdown (what should we keep?)
--    Result: delivered 96,478 | shipped 1,107 | canceled 625
--            unavailable 609 | invoiced 314 | processing 301
--            created 5 | approved 2
-- ------------------------------------------------------------
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;


-- ------------------------------------------------------------
-- 3. Build the clean order table: join the 3 tables, keep only
--    delivered orders, one row per order.
--    Result: 96,470 clean delivered orders.
--    (In the notebook this result is saved as 'clean_orders'.)
-- ------------------------------------------------------------
-- CREATE TABLE clean_orders AS
SELECT
    o.order_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    ROUND(SUM(oi.price), 2) AS product_revenue,
    ROUND(SUM(oi.freight_value), 2) AS shipping_cost,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS total_order_value,
    COUNT(oi.order_item_id) AS total_items
FROM orders o
INNER JOIN customers c
    ON o.customer_id = c.customer_id
INNER JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY
    o.order_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date;


-- ------------------------------------------------------------
-- 4. Executive KPI summary
--    Result: 96,470 orders | 93,350 unique customers
--            revenue R$15,418,394.83 | AOV R$159.83
-- ------------------------------------------------------------
SELECT
    COUNT(DISTINCT order_id) AS total_delivered_orders,
    COUNT(DISTINCT customer_unique_id) AS total_unique_customers,
    ROUND(SUM(total_order_value), 2) AS total_gross_revenue,
    ROUND(AVG(total_order_value), 2) AS average_order_value
FROM clean_orders;


-- ------------------------------------------------------------
-- 5. Monthly sales and order trend
-- ------------------------------------------------------------
SELECT
    SUBSTR(order_purchase_timestamp, 1, 7) AS order_month,
    COUNT(order_id) AS total_orders,
    ROUND(SUM(total_order_value), 2) AS monthly_revenue,
    ROUND(AVG(total_order_value), 2) AS avg_order_value
FROM clean_orders
GROUP BY order_month
ORDER BY order_month;


-- ------------------------------------------------------------
-- 6. One-time vs repeat buyers (the main retention finding)
--    Result: one-time 90,549 (97.00%) | 2 orders 2,573 (2.76%)
--            3+ orders 228 (0.24%)
-- ------------------------------------------------------------
WITH customer_orders AS (
    SELECT
        customer_unique_id,
        COUNT(order_id) AS order_count,
        SUM(total_order_value) AS total_spent
    FROM clean_orders
    GROUP BY customer_unique_id
)
SELECT
    CASE
        WHEN order_count = 1 THEN '1. One-Time Buyer'
        WHEN order_count = 2 THEN '2. Repeat Buyer (2 Orders)'
        ELSE '3. Loyal Buyer (3+ Orders)'
    END AS customer_type,
    COUNT(customer_unique_id) AS customer_count,
    ROUND(100.0 * COUNT(customer_unique_id)
          / (SELECT COUNT(*) FROM customer_orders), 2) AS pct_of_customers,
    ROUND(SUM(total_spent), 2) AS total_revenue,
    ROUND(100.0 * SUM(total_spent)
          / (SELECT SUM(total_spent) FROM customer_orders), 2) AS pct_of_revenue
FROM customer_orders
GROUP BY customer_type
ORDER BY customer_type;


-- ------------------------------------------------------------
-- 7. Top 10 states by revenue and average delivery days
--    Result: SP is biggest and fastest (8.8 days);
--            BA is slowest in the top 10 (19.3 days).
-- ------------------------------------------------------------
SELECT
    customer_state,
    COUNT(order_id) AS total_orders,
    ROUND(SUM(total_order_value), 2) AS total_revenue,
    ROUND(AVG(JULIANDAY(order_delivered_customer_date)
              - JULIANDAY(order_purchase_timestamp)), 1) AS avg_delivery_days
FROM clean_orders
GROUP BY customer_state
ORDER BY total_revenue DESC
LIMIT 10;


-- ------------------------------------------------------------
-- 8. RFM scoring and segmentation (one row per customer)
--    Recency  = days since last order (fewer = better)
--    Frequency = number of orders
--    Monetary = total spend
--    Recency/Monetary scored 1-4 with NTILE(4).
--    Frequency scored by rule because 97% ordered only once.
--    (In the notebook this result is saved as 'customer_rfm'.)
-- ------------------------------------------------------------
-- CREATE TABLE customer_rfm AS
WITH dataset_end AS (
    SELECT MAX(order_purchase_timestamp) AS max_date
    FROM clean_orders
),
customer_metrics AS (
    SELECT
        customer_unique_id,
        CAST(JULIANDAY((SELECT max_date FROM dataset_end))
             - JULIANDAY(MAX(order_purchase_timestamp)) AS INTEGER) AS recency_days,
        COUNT(DISTINCT order_id) AS frequency,
        ROUND(SUM(total_order_value), 2) AS monetary
    FROM clean_orders
    GROUP BY customer_unique_id
),
rfm_scores AS (
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        monetary,
        NTILE(4) OVER (ORDER BY recency_days DESC) AS r_score,
        CASE
            WHEN frequency >= 3 THEN 4
            WHEN frequency = 2 THEN 3
            ELSE 1
        END AS f_score,
        NTILE(4) OVER (ORDER BY monetary ASC) AS m_score
    FROM customer_metrics
)
SELECT
    customer_unique_id,
    recency_days,
    frequency,
    monetary,
    r_score,
    f_score,
    m_score,
    CASE
        WHEN f_score >= 3 AND r_score >= 3 THEN 'Champions (Repeat & Recent)'
        WHEN f_score >= 3 AND r_score <= 2 THEN 'At-Risk Loyalists (Past Repeat Buyers)'
        WHEN f_score = 1 AND r_score = 4 AND m_score >= 3 THEN 'Recent High-Value Newcomers'
        WHEN f_score = 1 AND r_score >= 3 THEN 'Recent Standard Buyers'
        ELSE 'Hibernating / Lost One-Timers'
    END AS customer_segment
FROM rfm_scores;


-- ------------------------------------------------------------
-- 9. Segment summary: size, revenue share, average spend
--    Result: Recent High-Value Newcomers = 11,309 customers
--            (12.11%) and 19.52% of revenue.
-- ------------------------------------------------------------
SELECT
    customer_segment,
    COUNT(customer_unique_id) AS customer_count,
    ROUND(100.0 * COUNT(customer_unique_id)
          / (SELECT COUNT(*) FROM customer_rfm), 2) AS pct_customers,
    ROUND(SUM(monetary), 2) AS total_revenue,
    ROUND(100.0 * SUM(monetary)
          / (SELECT SUM(monetary) FROM customer_rfm), 2) AS pct_revenue,
    ROUND(AVG(monetary), 2) AS avg_spend,
    ROUND(AVG(recency_days), 0) AS avg_days_since_last_order
FROM customer_rfm
GROUP BY customer_segment
ORDER BY total_revenue DESC;


-- ------------------------------------------------------------
-- 10. Does a late first delivery hurt repeat buying?
--     Result: late 2.52% repeat rate (7,605 customers)
--             on-time/early 3.04% (85,745 customers)
--
--     Note: this is the notebook's original logic. A cleaner
--     version picks each customer's first order with
--     ROW_NUMBER() so the delivery status definitely comes
--     from that first order (query 11 below).
-- ------------------------------------------------------------
WITH first_orders AS (
    SELECT
        customer_unique_id,
        MIN(order_purchase_timestamp) AS first_order_date,
        CASE
            WHEN JULIANDAY(order_delivered_customer_date)
                 > JULIANDAY(order_estimated_delivery_date)
            THEN 'Late Delivery'
            ELSE 'On-Time / Early Delivery'
        END AS delivery_status
    FROM clean_orders
    GROUP BY customer_unique_id
),
repeat_flag AS (
    SELECT
        f.customer_unique_id,
        f.delivery_status,
        CASE WHEN r.frequency > 1 THEN 1 ELSE 0 END AS is_repeat_buyer
    FROM first_orders f
    JOIN customer_rfm r
        ON f.customer_unique_id = r.customer_unique_id
)
SELECT
    delivery_status,
    COUNT(*) AS total_customers,
    ROUND(100.0 * AVG(is_repeat_buyer), 2) AS repeat_buyer_rate_pct
FROM repeat_flag
GROUP BY delivery_status;


-- ------------------------------------------------------------
-- 11. Improved version of query 10 (recommended):
--     ROW_NUMBER() makes sure delivery status comes from the
--     customer's actual first order.
-- ------------------------------------------------------------
WITH ranked_orders AS (
    SELECT
        customer_unique_id,
        order_delivered_customer_date,
        order_estimated_delivery_date,
        ROW_NUMBER() OVER (
            PARTITION BY customer_unique_id
            ORDER BY order_purchase_timestamp
        ) AS order_rank
    FROM clean_orders
),
first_orders AS (
    SELECT
        customer_unique_id,
        CASE
            WHEN JULIANDAY(order_delivered_customer_date)
                 > JULIANDAY(order_estimated_delivery_date)
            THEN 'Late Delivery'
            ELSE 'On-Time / Early Delivery'
        END AS delivery_status
    FROM ranked_orders
    WHERE order_rank = 1
),
repeat_flag AS (
    SELECT
        f.delivery_status,
        CASE WHEN r.frequency > 1 THEN 1 ELSE 0 END AS is_repeat_buyer
    FROM first_orders f
    JOIN customer_rfm r
        ON f.customer_unique_id = r.customer_unique_id
)
SELECT
    delivery_status,
    COUNT(*) AS total_customers,
    ROUND(100.0 * AVG(is_repeat_buyer), 2) AS repeat_buyer_rate_pct
FROM repeat_flag
GROUP BY delivery_status;
