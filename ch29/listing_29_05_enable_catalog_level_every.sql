-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.5 - Enable at catalog level; every schema and table inherits.
--
  

-- Enable at catalog level; every schema and table inherits.
-- Use the dedicated ENABLE/DISABLE/INHERIT keywords; the `SET PREDICTIVE
-- OPTIMIZATION ENABLED` and `SET TBLPROPERTIES ('delta.predictiveOptimization'…)`
-- forms are both rejected by the parser / Delta layer.
ALTER CATALOG main ENABLE PREDICTIVE OPTIMIZATION;

-- Enable at schema level; only tables in this schema get PO.
ALTER SCHEMA main.retail ENABLE PREDICTIVE OPTIMIZATION;

-- Opt a specific table OUT even though the schema has PO on.
ALTER TABLE main.retail.raw_audit DISABLE PREDICTIVE OPTIMIZATION;

-- Check the effective state of a table.
DESCRIBE DETAIL main.retail.orders;
-- The `predictiveOptimization` column shows 'ENABLED' or 'DISABLED' with inheritance origin.

-- Monitor what PO has done against a table in the last seven days.
SELECT operation_type, start_time, end_time, usage_quantity
FROM system.predictive_optimization.operations
WHERE catalog_name = 'main'
  AND schema_name  = 'retail'
  AND table_name   = 'orders'
  AND end_time > current_timestamp() - INTERVAL 7 DAYS
ORDER BY end_time DESC;
