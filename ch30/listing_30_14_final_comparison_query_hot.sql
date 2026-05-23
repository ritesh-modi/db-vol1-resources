-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.14 - Final comparison query per hot table.
--
  

-- Final comparison query per hot table.
SELECT
    (SELECT COUNT(*) FROM main.retail.orders)                      AS uc_count,
    (SELECT COUNT(*) FROM hive_metastore.retail.orders)            AS hms_count,
    (SELECT SUM(total_amount) FROM main.retail.orders)             AS uc_sum,
    (SELECT SUM(total_amount) FROM hive_metastore.retail.orders)   AS hms_sum;

-- Drop HMS tables in a batched script after verification.
DROP TABLE hive_metastore.retail.orders;

-- Confirm PO has started running against the new UC table.
SELECT operation_type, end_time, usage_quantity
FROM   system.predictive_optimization.operations
WHERE  catalog_name = 'main' AND table_name = 'orders'
  AND  end_time > current_timestamp() - INTERVAL 7 DAYS
ORDER BY end_time DESC;
