-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.17 - Control which columns get stats (best for tables with > 32 columns).
--
  

-- Control which columns get stats (best for tables with > 32 columns).
ALTER TABLE main_prod.retail.gold_orders
SET TBLPROPERTIES (
    'delta.dataSkippingStatsColumns' = 'order_date,region_id,product_id,customer_id,total_amount'
);

-- Check how effective stats are on a specific query. In the Query Profile
-- scan node, look at:
--   filesScanned    = 42
--   filesPruned     = 1958
--   prunedByStats   = 1940    <-- stats alone pruned 97% of files
--   prunedByDv      = 0
--   prunedByOther   = 18
