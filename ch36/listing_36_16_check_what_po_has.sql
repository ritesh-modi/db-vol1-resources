-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.16 - Check what PO has been doing for a specific table.
--
  

-- Check what PO has been doing for a specific table.
SELECT
    operation_type,                      -- COMPACTION / CLUSTERING / VACUUM / STATS
    operation_time,
    files_changed,
    bytes_added,
    bytes_removed
FROM system.predictive_optimization.operations_history
WHERE table_name = 'main_prod.retail.gold_orders'
  AND operation_time >= CURRENT_TIMESTAMP() - INTERVAL 30 DAYS
ORDER BY operation_time DESC
LIMIT 50;
