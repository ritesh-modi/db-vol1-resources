-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.9 - Rerun the baseline query.
--
  

-- Rerun the baseline query.
SELECT customer_id, SUM(total_amount) AS three_month_spend
FROM   main.retail.orders_legacy
WHERE  customer_id BETWEEN 100000 AND 100100
  AND  order_date BETWEEN DATE'2026-01-01' AND DATE'2026-03-31'
GROUP BY customer_id
ORDER BY three_month_spend DESC;

-- Typical after-numbers on this example:
--   files_read      = 400 of 12,000 files
--   bytes_read      = 22 GB of 2.0 TB (the table shrunk a bit from better compression)
--   wall_clock_time = 25 seconds (warm cache)
-- Improvements:
--   files_read      : 16x reduction
--   bytes_read      : 17x reduction
--   wall_clock_time : 3.7x speedup
