-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 28, Listing 28.13 - The query Alice types.
--
  

-- The query Alice types.
SELECT order_month, priority, revenue
FROM   main.retail_gold.total_revenue
WHERE  order_month = TIMESTAMP '2026-03-01'
ORDER  BY revenue DESC;
