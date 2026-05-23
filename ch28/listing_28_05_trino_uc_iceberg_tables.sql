-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 28, Listing 28.5 - From Trino, the UC Iceberg tables are just another catalog to query.
--
  

-- From Trino, the UC Iceberg tables are just another catalog to query.
SELECT
    priority,
    COUNT(*)                   AS order_count,
    SUM(total_amount)          AS revenue
FROM   uc.main.retail.orders_ice
WHERE  order_date >= DATE'2026-01-01'
GROUP BY priority
ORDER BY revenue DESC;
