-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.8 - Find the skew key in the retail data.
--
  

-- Find the skew key in the retail data.
SELECT region_id, COUNT(*) AS rows
FROM main_prod.retail.gold_orders
GROUP BY region_id
ORDER BY rows DESC
LIMIT 10;

--   region_id      rows
--   ----------- ---------
--   NULL        120,000,000    <-- 40% of the whole table lives here
--   99            3,200,000
--   42            2,900,000
--   ...
