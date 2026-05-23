-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.13 - Identify every downstream consumer of an HMS table to plan the repoint.
--
  

-- Identify every downstream consumer of an HMS table to plan the repoint.
SELECT DISTINCT
    entity_type,
    entity_run_id,
    target_table_full_name
FROM   system.access.table_lineage
WHERE  source_table_full_name LIKE 'hive_metastore.retail.%'
  AND  event_time > current_timestamp() - INTERVAL 90 DAYS
ORDER BY entity_type, target_table_full_name;
