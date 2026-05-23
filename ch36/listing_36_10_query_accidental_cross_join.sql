-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.10 - A query with an accidental cross join.
--
  

-- A query with an accidental cross join.
SELECT o.order_id, r.return_id
FROM main_prod.retail.gold_orders   o
JOIN main_prod.retail.gold_returns  r                  -- no ON clause!
WHERE o.order_date = '2026-04-01';

-- EXPLAIN FORMATTED reveals the danger:
--   +- BroadcastNestedLoopJoin BuildRight, Inner       <-- Cartesian
--      +- FileScan delta gold_orders (300M rows today after filter)
--      +- BroadcastExchange IdentityBroadcastMode
--         +- FileScan delta gold_returns (5M rows)

-- 300M x 5M = 1.5 quadrillion intermediate rows. Kill the query.

-- The fix: add the intended join condition.
SELECT o.order_id, r.return_id
FROM main_prod.retail.gold_orders   o
JOIN main_prod.retail.gold_returns  r
  ON  o.order_id = r.order_id                          -- <-- was missing
WHERE o.order_date = '2026-04-01';

-- EXPLAIN now shows:
--   +- BroadcastHashJoin [order_id], [order_id], Inner, BuildRight
