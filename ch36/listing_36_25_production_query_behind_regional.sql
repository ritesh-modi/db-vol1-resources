-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.25 - The production query behind the regional revenue dashboard.
--
  

-- The production query behind the regional revenue dashboard.
SELECT
    r.region_name,
    p.category,
    DATE_TRUNC('week', o.order_date)  AS week,
    SUM(o.total_amount)               AS revenue,
    COUNT(DISTINCT o.customer_id)     AS active_customers
FROM main_prod.retail.gold_orders   o       -- 10B rows
JOIN main_prod.retail.gold_returns  g                                -- 2B rows
    ON o.order_id = g.order_id
JOIN main_prod.retail.dim_region    r ON o.region_id = r.region_id   -- 50 rows
JOIN main_prod.retail.dim_product   p ON o.product_id = p.product_id -- 100K rows
WHERE o.order_date >= DATE '2026-01-01'
GROUP BY 1, 2, 3;

-- Ran 45 minutes at 02:00 Monday; should run in 3 minutes or less.
