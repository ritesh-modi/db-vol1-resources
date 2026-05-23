-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.6 - Baseline query. Run twice; use the second run's time as the warm-cache baseline.
--
  

-- Baseline query. Run twice; use the second run's time as the warm-cache baseline.
SELECT customer_id, SUM(total_amount) AS three_month_spend
FROM   main.retail.orders_legacy
WHERE  customer_id BETWEEN 100000 AND 100100
  AND  order_date BETWEEN DATE'2026-01-01' AND DATE'2026-03-31'
GROUP BY customer_id
ORDER BY three_month_spend DESC;

-- Capture before-state.
DESCRIBE DETAIL main.retail.orders_legacy;
-- Observe: numFiles, sizeInBytes, partitionColumns, clusteringColumns, etc.

-- Capture files actually read from the Spark UI for the baseline query.
-- Typical before-numbers on this example:
--   files_read      = 6,400 of 48,000 files (partition pruning worked; Z-Order helped some)
--   bytes_read      = 380 GB of 2.4 TB
--   wall_clock_time = 92 seconds (warm cache)
