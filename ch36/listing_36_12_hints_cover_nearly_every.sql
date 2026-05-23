-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.12 - Three hints cover nearly every forced-strategy case.
--
  

-- Three hints cover nearly every forced-strategy case.

-- 1. BROADCAST: force broadcast hash join. Use when Catalyst's size
--    estimate is wrong (stats stale) but you know the table fits.
SELECT /*+ BROADCAST(r) */
    o.order_date, r.region_name, SUM(o.total_amount) AS revenue
FROM main_prod.retail.gold_orders o
JOIN main_prod.retail.dim_region  r ON o.region_id = r.region_id
GROUP BY o.order_date, r.region_name;

-- 2. MERGE: force sort-merge, even if one side would fit broadcast.
--    Rare; use when a broadcast side is borderline and OOM risk is real.
SELECT /*+ MERGE(o, r) */
    o.order_date, r.region_name, SUM(o.total_amount) AS revenue
FROM main_prod.retail.gold_orders o
JOIN main_prod.retail.dim_region  r ON o.region_id = r.region_id
GROUP BY o.order_date, r.region_name;

-- 3. SHUFFLE_HASH: force shuffle hash join. Use when sort-merge's sort
--    step dominates and the smaller side's partition fits in memory.
SELECT /*+ SHUFFLE_HASH(r) */
    o.order_date, r.region_name, SUM(o.total_amount) AS revenue
FROM main_prod.retail.gold_orders o
JOIN main_prod.retail.dim_region  r ON o.region_id = r.region_id
GROUP BY o.order_date, r.region_name;

-- A negative hint: NO_BROADCAST_HASH disables broadcast on a specific side.
--    Occasionally useful when Catalyst keeps picking broadcast on a
--    table that is actually too big under real data.
SELECT /*+ NO_BROADCAST_HASH(r) */
    o.order_date, r.region_name, SUM(o.total_amount) AS revenue
FROM main_prod.retail.gold_orders o
JOIN main_prod.retail.dim_region  r ON o.region_id = r.region_id
GROUP BY o.order_date, r.region_name;
