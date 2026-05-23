-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.10 - Part A: list every HMS table with its size and last-modified time.
--
  

-- Part A: list every HMS table with its size and last-modified time.
WITH tables AS (
    SELECT table_schema, table_name
    FROM   hive_metastore.information_schema.tables
    WHERE  table_type = 'MANAGED' OR table_type = 'EXTERNAL'
)
SELECT
    CONCAT('hive_metastore.', table_schema, '.', table_name) AS hms_name,
    -- size and last-modified come from DESCRIBE DETAIL; shown here as a template
    0 AS size_bytes_placeholder,
    '-' AS last_modified_placeholder
FROM tables;

-- Part B: join with query history to attribute write counts.
-- Production variant uses system.query.history and extracts table names from read_tables.
SELECT
    LOWER(SUBSTRING(read_tables[0], 1, 255)) AS touched_table,
    COUNT(*)                                  AS query_count,
    COUNT(CASE WHEN statement_text LIKE 'INSERT%' THEN 1 END) AS write_count,
    COUNT(CASE WHEN statement_text LIKE 'MERGE%'  THEN 1 END) AS merge_count
FROM   system.query.history
WHERE  query_start_time > current_timestamp() - INTERVAL 30 DAYS
  AND  size(read_tables) > 0
GROUP BY touched_table
ORDER BY query_count DESC;
