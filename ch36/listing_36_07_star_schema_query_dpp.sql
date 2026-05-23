-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.7 - A star-schema query that DPP should handle.
--
  

-- A star-schema query that DPP should handle.
SELECT o.order_date, SUM(o.total_amount) AS revenue
FROM main_prod.retail.gold_orders o         -- 10B rows, clustered by region_id
JOIN main_prod.retail.dim_region  r
  ON  o.region_id = r.region_id
WHERE r.region_name = 'EMEA'
GROUP BY o.order_date;

-- EXPLAIN FORMATTED shows the DPP machinery at work:
--
-- +- Project [...]
--    +- BroadcastHashJoin [region_id#40], [region_id#15], Inner, BuildRight
--       :- FileScan delta main_prod.retail.gold_orders,
--       :     PartitionFilters: [
--       :         dynamicpruningexpression(region_id#40 IN subquery#0)
--       :     ]                                          <-- DPP firing here
--       :     ReadSchema: struct<order_date,region_id,total_amount>
--       +- BroadcastExchange HashedRelationBroadcastMode
--          +- ReusedExchange [region_id#15]              <-- reused from subquery
--          +- Filter (region_name = 'EMEA')
--             +- FileScan delta main_prod.retail.dim_region
