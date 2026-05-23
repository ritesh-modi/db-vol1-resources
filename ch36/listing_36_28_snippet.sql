-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.28 - extracted listing
--
  

SELECT /*+ BROADCAST(p), BROADCAST(r) */
    r.region_name,
    p.category,
    DATE_TRUNC('week', o.order_date) AS week,
    SUM(o.total_amount)              AS revenue,
    COUNT(DISTINCT o.customer_id)    AS active_customers
FROM main_prod.retail.gold_orders   o
JOIN main_prod.retail.gold_returns  g
    ON o.order_id = g.order_id
   AND o.order_id IS NOT NULL
JOIN main_prod.retail.dim_region    r ON o.region_id  = r.region_id
JOIN main_prod.retail.dim_product   p ON o.product_id = p.product_id
WHERE o.order_date >= DATE '2026-01-01'
GROUP BY 1, 2, 3;
