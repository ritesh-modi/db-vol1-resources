-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 37, Listing 37.12 - 5. gross_margin / 6. churn_rate / 7. clv metric views.
--
-- Real syntax: `CREATE METRIC VIEW <name> AS SELECT ...` (with VIEW),
-- and metric views are queried via plain `FROM <name>` plus MEASURE() for
-- aggregating measures.

-- 5. gross_margin: revenue minus cost.
CREATE METRIC VIEW main_prod.retail.gross_margin
    COMMENT 'Revenue minus cost by month, region, product.'
    TBLPROPERTIES (
        'owner'     = 'retail-analytics@corp.com',
        'certified' = 'true',
        'version'   = '1.0.0'
    )
AS
SELECT
    r.month,
    r.region_id,
    r.product_id,
    r.revenue,
    c.cost,
    r.revenue - c.cost AS gross_margin
FROM main_prod.retail.monthly_revenue r
JOIN main_prod.retail.monthly_cogs    c
USING (month, region_id, product_id);

-- 6. churn_rate: customers active last month who are not active this month.
CREATE METRIC VIEW main_prod.retail.churn_rate
    COMMENT 'Fraction of last-month customers who did not return this month.'
    TBLPROPERTIES (
        'owner'     = 'retail-analytics@corp.com',
        'certified' = 'true',
        'version'   = '1.0.0'
    )
AS
WITH last_month AS (
    SELECT DISTINCT customer_id, region_id
    FROM main_prod.retail.gold_orders
    WHERE order_date >= DATE_TRUNC('month', CURRENT_DATE() - INTERVAL 1 MONTH)
      AND order_date <  DATE_TRUNC('month', CURRENT_DATE())
      AND order_status = 'completed'
),
this_month AS (
    SELECT DISTINCT customer_id
    FROM main_prod.retail.gold_orders
    WHERE order_date >= DATE_TRUNC('month', CURRENT_DATE())
      AND order_status = 'completed'
)
SELECT
    DATE_TRUNC('month', CURRENT_DATE()) AS month,
    lm.region_id,
    COUNT(DISTINCT lm.customer_id) AS last_month_customers,
    COUNT(DISTINCT lm.customer_id) FILTER (
        WHERE lm.customer_id NOT IN (SELECT customer_id FROM this_month)
    ) AS churned,
    COUNT(DISTINCT lm.customer_id) FILTER (
        WHERE lm.customer_id NOT IN (SELECT customer_id FROM this_month)
    ) * 1.0 / NULLIF(COUNT(DISTINCT lm.customer_id), 0) AS churn_rate
FROM last_month lm
GROUP BY month, lm.region_id;

-- 7. clv: simple customer lifetime value, 12-month trailing revenue per customer.
CREATE METRIC VIEW main_prod.retail.clv
    COMMENT '12-month trailing revenue per customer.'
    TBLPROPERTIES (
        'owner'     = 'retail-analytics@corp.com',
        'certified' = 'true',
        'version'   = '1.0.0'
    )
AS
SELECT
    customer_id,
    DATE_TRUNC('month', CURRENT_DATE()) AS as_of_month,
    SUM(total_amount) AS trailing_12m_revenue
FROM main_prod.retail.gold_orders
WHERE order_date >= CURRENT_DATE() - INTERVAL 12 MONTHS
  AND order_status = 'completed'
  AND is_test_order = FALSE
GROUP BY customer_id, as_of_month;
