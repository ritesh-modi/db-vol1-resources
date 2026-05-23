-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.10 - Verify PO is active against the migrated table.
--
  

-- Verify PO is active against the migrated table.
SELECT operation_type, start_time, end_time, usage_quantity, bytes_written
FROM   system.predictive_optimization.operations
WHERE  catalog_name = 'main'
  AND  schema_name  = 'retail'
  AND  table_name   = 'orders_legacy'
  AND  end_time > current_timestamp() - INTERVAL 7 DAYS
ORDER BY end_time DESC;

-- Expected: at least a few OPTIMIZE rows per week, bytes_written trending down
-- over time as the table's workload stabilizes.
