-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.26 - extracted listing
--
  

SELECT order_id, COUNT(*)
FROM main_prod.retail.gold_returns
GROUP BY order_id
ORDER BY 2 DESC
LIMIT 5;

--   order_id            count
--   -------------       --------
--   NULL                1,200,000,000    <-- found it
--   ORD-2026-04-15-0001            7
--   ORD-2026-04-15-0002            6
--   ...

-- NULL order_id is a placeholder for 'unknown return' and the join
-- matches every NULL in gold_orders against every NULL in gold_returns.
-- 60M NULLs in orders x 1.2B NULLs in returns = 72 quadrillion logical
-- comparisons, all for a row with no meaningful join match.
