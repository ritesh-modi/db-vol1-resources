-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 28, Listing 28.7 - Create a certified monthly_revenue metric view.
--
  

-- Create a certified monthly_revenue metric view.
-- Unity Catalog namespaces are exactly 3 parts (catalog.schema.object); the
-- chapter's earlier draft used `main.retail.gold.X` (4 parts) which UC
-- rejects with REQUIRES_SINGLE_PART_NAMESPACE. We use `main.retail_gold.X`
-- and `main.retail_silver.X` (schema-name encoding) instead.
CREATE METRIC VIEW main.retail_gold.monthly_revenue
AS
  WITH src AS (
    SELECT
      date_trunc('month', order_date) AS month,
      region,
      product_category,
      total_amount,
      customer_id
    FROM main.retail_silver.orders_clean
    WHERE order_status = 'completed'
  )
  SELECT * FROM src
DIMENSIONS (
  month             TIMESTAMP,
  region            STRING,
  product_category  STRING
)
MEASURES (
  revenue          SUM(total_amount)                    COMMENT 'Completed orders only',
  order_count      COUNT(*),
  unique_customers COUNT(DISTINCT customer_id),
  avg_order_value  SUM(total_amount)   / COUNT(*)
)
COMMENT 'Certified monthly revenue metric, owned by retail-analytics team.';

-- Consumers query it like any other view.
SELECT region, revenue, unique_customers
FROM   main.retail_gold.monthly_revenue
WHERE  month = '2026-04-01'
ORDER BY revenue DESC;
