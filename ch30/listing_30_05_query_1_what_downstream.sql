-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.5 - Query 1: what downstream tables depend on main.retail.bronze.orders?
--
  

-- Query 1: what downstream tables depend on main.retail.bronze.orders?
SELECT
    target_table_full_name,
    entity_type,
    COUNT(DISTINCT event_time::DATE) AS active_days_last_90,
    MAX(event_time)                  AS last_write
FROM   system.access.table_lineage
WHERE  source_table_full_name = 'main.retail.bronze.orders'
  AND  event_time > current_timestamp() - INTERVAL 90 DAYS
GROUP BY target_table_full_name, entity_type
ORDER BY active_days_last_90 DESC;

-- Query 2: trace a gold column back to its bronze origin (PII inheritance).
WITH RECURSIVE lineage(source_col, target_col, depth, path) AS (
    SELECT
        source_table_full_name || '.' || source_column_name,
        target_table_full_name || '.' || target_column_name,
        0,
        ARRAY(target_table_full_name || '.' || target_column_name)
    FROM   system.access.column_lineage
    WHERE  target_table_full_name = 'main.retail.gold.customer_ltv'
      AND  target_column_name     = 'ltv_90d'
    UNION ALL
    SELECT
        t.source_table_full_name || '.' || t.source_column_name,
        l.target_col,
        l.depth + 1,
        array_append(l.path, t.source_table_full_name || '.' || t.source_column_name)
    FROM   system.access.column_lineage t
    JOIN   lineage l
      ON   t.target_table_full_name || '.' || t.target_column_name = l.source_col
    WHERE  l.depth < 10
)
SELECT DISTINCT source_col, depth, path
FROM   lineage
ORDER BY depth;

-- Query 3: most-reused source tables (prime optimization targets).
SELECT
    source_table_full_name,
    COUNT(DISTINCT target_table_full_name) AS distinct_downstreams,
    COUNT(*)                               AS total_write_events
FROM   system.access.table_lineage
WHERE  event_time > current_timestamp() - INTERVAL 30 DAYS
GROUP BY source_table_full_name
ORDER BY distinct_downstreams DESC
LIMIT 20;
