-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.12 - Diagnostic for 'clustering-key recommendation looks wrong'.
--
  

-- Diagnostic for 'clustering-key recommendation looks wrong'.

-- 1. What exactly did PO recommend and why?
SELECT current_clustering_columns,
       recommended_clustering_columns,
       recommendation_reason,
       recommendation_time
FROM   system.predictive_optimization.recommendations
WHERE  catalog_name = 'main'
  AND  schema_name  = 'retail'
  AND  table_name   = 'orders'
ORDER BY recommendation_time DESC
LIMIT 5;

-- 2. What did the actual query history look like for that table?
SELECT filter_columns, COUNT(*) AS filter_count, AVG(duration_ms) AS avg_ms
FROM   system.query.history
WHERE  read_tables LIKE '%main.retail.orders%'
  AND  query_start_time > current_timestamp() - INTERVAL 30 DAYS
GROUP BY filter_columns
ORDER BY filter_count DESC
LIMIT 20;

-- 3. If the recommendation truly is wrong for your workload, override it.
ALTER TABLE main.retail.orders CLUSTER BY (order_date, customer_id);
ALTER TABLE main.retail.orders
  SET TBLPROPERTIES ('comment' = 'Manual cluster keys: noisy dashboard in query.history misleads AUTO');
