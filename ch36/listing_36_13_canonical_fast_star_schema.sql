-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.13 - The canonical fast star-schema query.
--
  

-- The canonical fast star-schema query.

-- Preparation (one time, when the fact table is created or re-clustered):
ALTER TABLE main_prod.retail.gold_orders
    CLUSTER BY (region_id, product_id);

-- Optional: make sure stats are fresh on the dimensions.
ANALYZE TABLE main_prod.retail.dim_region  COMPUTE STATISTICS FOR ALL COLUMNS;
ANALYZE TABLE main_prod.retail.dim_product COMPUTE STATISTICS FOR ALL COLUMNS;

-- The query.
SELECT
    r.region_name,
    p.category,
    SUM(o.total_amount) AS revenue
FROM main_prod.retail.gold_orders o
JOIN main_prod.retail.dim_region  r ON o.region_id  = r.region_id
JOIN main_prod.retail.dim_product p ON o.product_id = p.product_id
WHERE r.region_name IN ('EMEA', 'APAC')      -- selective dimension filter
  AND p.is_active = TRUE
  AND o.order_date >= DATE '2026-01-01'
GROUP BY r.region_name, p.category;

-- EXPLAIN FORMATTED signals to check:
--   1. BroadcastHashJoin on each dimension      <-- dimensions broadcast
--   2. dynamicpruningexpression on the fact scan <-- DPP firing
--   3. ReusedExchange nodes                      <-- pruning subquery reuse
--   4. AQEShuffleRead coalesced on the groupBy   <-- AQE coalesce after aggregate
--   5. Photon prefixes on every operator         <-- Photon all the way through
