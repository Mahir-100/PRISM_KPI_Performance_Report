-- PRISM KPI queries (BigQuery)
-- A selection from SQL Documentation.docx

-- Customer acquisition cost by year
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

-- Lifetime value by year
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

-- Lifetime value to acquisition cost ratio by year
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
