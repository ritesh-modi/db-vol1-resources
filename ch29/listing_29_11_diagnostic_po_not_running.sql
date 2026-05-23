-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.11 - Diagnostic for 'PO is not running': run these four queries in order.
--
  

-- Diagnostic for 'PO is not running': run these four queries in order.

-- 1. Is the table UC-managed or external?
DESCRIBE DETAIL main.retail.some_table;
-- Look at 'location': UC-managed paths contain 'catalogs/' in the URL.

-- 2. What is the table's effective PO state?
DESCRIBE EXTENDED main.retail.some_table;
-- Look for 'predictiveOptimization' in the table properties output.

-- 3. Has PO actually done anything against this table in the last month?
SELECT operation_type, start_time, end_time
FROM   system.predictive_optimization.operations
WHERE  catalog_name = 'main' AND schema_name = 'retail' AND table_name = 'some_table'
  AND  start_time > current_timestamp() - INTERVAL 30 DAYS
ORDER BY start_time DESC
LIMIT 50;

-- 4. Has the table had any recent query activity for PO to base decisions on?
SELECT COUNT(*) AS queries_last_7d
FROM   system.query.history
WHERE  read_tables LIKE '%main.retail.some_table%'
  AND  query_start_time > current_timestamp() - INTERVAL 7 DAYS;
