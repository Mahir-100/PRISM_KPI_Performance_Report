-- PRISM KPI queries (BigQuery)
-- The team's original queries are in SQL Documentation.docx.
-- Queries marked "Corrected" replace an original that gave the wrong answer.
-- They have been tested on a small sample, not re-run on the PRISM warehouse.

-- 1. Revenue, cost of goods and gross margin by month (Corrected)
-- The original joined orders to order lines before adding up revenue, so an
-- order with three items had its revenue counted three times. Costs are now
-- totalled per order first, which leaves one row per order.
WITH order_costs AS (
    SELECT
        ti.transaction_id,
        SUM(ti.item_quantity * pc.cost_of_item) AS cogs
    FROM warehouse.transactionsanditems ti
    JOIN warehouse.product_costs pc
    USING(item_id)
    GROUP BY ti.transaction_id
)
SELECT
    DATE_TRUNC(t.date, MONTH) AS month,
    ROUND(SUM(t.transaction_revenue), 2) AS total_revenue,
    ROUND(SUM(oc.cogs), 2) AS total_cogs,
    ROUND(SUM(t.transaction_revenue) - SUM(oc.cogs), 2) AS gross_profit,
    ROUND(SAFE_DIVIDE(SUM(t.transaction_revenue) - SUM(oc.cogs), SUM(t.transaction_revenue)), 3) AS gross_margin
FROM warehouse.transactions t
JOIN order_costs oc
USING(transaction_id)
GROUP BY month
ORDER BY month;

-- 2. Revenue growth by quarter
WITH quarterly AS (
    SELECT
        DATE_TRUNC(date, QUARTER) AS quarter,
        SUM(transaction_revenue) AS revenue
    FROM warehouse.transactions
    GROUP BY quarter
)
SELECT
    quarter,
    ROUND(revenue, 2) AS revenue,
    ROUND(100 * (revenue / LAG(revenue) OVER (ORDER BY quarter) - 1), 1) AS growth_pct
FROM quarterly
ORDER BY quarter;

-- 3. Average order value by year
SELECT
    EXTRACT(YEAR FROM date) AS year,
    COUNT(DISTINCT transaction_id) AS total_orders,
    ROUND(SUM(transaction_revenue) / COUNT(DISTINCT transaction_id), 2) AS aov
FROM warehouse.transactions
GROUP BY year
ORDER BY year;

-- 4. Purchases and return rate by month
WITH returns AS (
    SELECT transaction_id, item_id, SUM(return_quantity) AS returned
    FROM warehouse.product_returns
    GROUP BY transaction_id, item_id
)
SELECT
    DATE_TRUNC(ti.date, MONTH) AS month,
    SUM(ti.item_quantity) AS purchased,
    COALESCE(SUM(r.returned), 0) AS returned,
    ROUND(COALESCE(SUM(r.returned), 0) / SUM(ti.item_quantity), 3) AS return_rate
FROM warehouse.transactionsanditems ti
LEFT JOIN returns r
USING(transaction_id, item_id)
GROUP BY month
ORDER BY month;

-- 5. Customer acquisition cost by year
WITH marketing_spend AS (
    SELECT
        EXTRACT(YEAR FROM date) AS year,
        ROUND(COALESCE(SUM(criteo_cost), 0) + COALESCE(SUM(google_cost), 0) + COALESCE(SUM(meta_cost), 0) + COALESCE(SUM(rtbhouse_cost), 0) + COALESCE(SUM(tiktok_cost), 0), 2) AS total_marketing_spend
    FROM warehouse.adplatform_data
    GROUP BY EXTRACT(YEAR FROM date)
),
customers_acquired AS (
    SELECT
        EXTRACT(YEAR FROM s.date) AS year,
        COUNT(DISTINCT t.user_crm_id) AS total_customers_acquired
    FROM warehouse.sessions s
    JOIN warehouse.transactions t
    USING(session_id)
    WHERE s.traffic_medium = 'cpc'
    GROUP BY EXTRACT(YEAR FROM s.date)
)
SELECT
    ms.year,
    ROUND(ms.total_marketing_spend, 2) AS total_marketing_spend,
    ca.total_customers_acquired,
    ROUND(ms.total_marketing_spend / ca.total_customers_acquired, 2) AS cac
FROM marketing_spend ms
JOIN customers_acquired ca
USING(year)
ORDER BY ms.year;

-- 6. Lifetime value by year
-- Lifespan is the average gap between first and last purchase, for customers
-- who bought more than once. It leaves out single-purchase customers.
WITH aov_by_year AS (
    SELECT
        EXTRACT(YEAR FROM s.date) AS year,
        SUM(t.transaction_revenue) / COUNT(DISTINCT t.transaction_id) AS aov
    FROM warehouse.transactions t
    JOIN warehouse.sessions s
    USING(session_id)
    GROUP BY EXTRACT(YEAR FROM s.date)
),
freq_by_year AS (
    SELECT
        EXTRACT(YEAR FROM s.date) AS year,
        COUNT(t.transaction_id) * 1.0 / COUNT(DISTINCT t.user_crm_id) AS freq
    FROM warehouse.transactions t
    JOIN warehouse.sessions s
    USING(session_id)
    GROUP BY EXTRACT(YEAR FROM s.date)
),
customer_lifespan AS (
    SELECT
        AVG(DATE_DIFF(latest_purchase_date, first_purchase_date, DAY)) / 365.0 AS lifespan_years
    FROM warehouse.users
    WHERE first_purchase_date IS NOT NULL
    AND latest_purchase_date IS NOT NULL
    AND first_purchase_date <> latest_purchase_date
)
SELECT
    a.year,
    ROUND(a.aov, 2) AS avg_order_value,
    ROUND(f.freq, 2) AS purchase_frequency,
    ROUND(cl.lifespan_years, 2) AS avg_customer_lifespan_years,
    ROUND(a.aov * f.freq * cl.lifespan_years, 2) AS ltv
FROM aov_by_year a
JOIN freq_by_year f
USING(year),
    customer_lifespan cl
ORDER BY a.year;

-- 7. Lifetime value to acquisition cost ratio by year
WITH marketing_spend AS (
    SELECT
        EXTRACT(YEAR FROM date) AS year,
        ROUND(COALESCE(SUM(criteo_cost), 0) + COALESCE(SUM(google_cost), 0) + COALESCE(SUM(meta_cost), 0) + COALESCE(SUM(rtbhouse_cost), 0) + COALESCE(SUM(tiktok_cost), 0), 2) AS total_marketing_spend
    FROM warehouse.adplatform_data
    GROUP BY EXTRACT(YEAR FROM date)
),
customers_acquired AS (
    SELECT
        EXTRACT(YEAR FROM s.date) AS year,
        COUNT(DISTINCT t.user_crm_id) AS total_customers_acquired
    FROM warehouse.sessions s
    JOIN warehouse.transactions t
    USING(session_id)
    WHERE s.traffic_medium = 'cpc'
    GROUP BY EXTRACT(YEAR FROM s.date)
),
aov_by_year AS (
    SELECT
        EXTRACT(YEAR FROM s.date) AS year,
        SUM(t.transaction_revenue) / COUNT(DISTINCT t.transaction_id) AS aov
    FROM warehouse.transactions t
    JOIN warehouse.sessions s
    USING(session_id)
    GROUP BY EXTRACT(YEAR FROM s.date)
),
freq_by_year AS (
    SELECT
        EXTRACT(YEAR FROM s.date) AS year,
        COUNT(t.transaction_id) * 1.0 / COUNT(DISTINCT t.user_crm_id) AS freq
    FROM warehouse.transactions t
    JOIN warehouse.sessions s
    USING(session_id)
    GROUP BY EXTRACT(YEAR FROM s.date)
),
customer_lifespan AS (
    SELECT
        AVG(DATE_DIFF(latest_purchase_date, first_purchase_date, DAY)) / 365.0 AS lifespan_years
    FROM warehouse.users
    WHERE first_purchase_date IS NOT NULL
    AND latest_purchase_date IS NOT NULL
    AND first_purchase_date <> latest_purchase_date
)
SELECT
    ms.year,
    ROUND(ms.total_marketing_spend / ca.total_customers_acquired, 2) AS cac,
    ROUND(a.aov * f.freq * cl.lifespan_years, 2) AS ltv,
    ROUND(
        (a.aov * f.freq * cl.lifespan_years) /
        (ms.total_marketing_spend / ca.total_customers_acquired), 2
) AS ltv_to_cac_ratio
FROM marketing_spend ms
JOIN customers_acquired ca USING(year)
JOIN aov_by_year a USING(year)
JOIN freq_by_year f USING(year),
    customer_lifespan cl
ORDER BY ms.year;
