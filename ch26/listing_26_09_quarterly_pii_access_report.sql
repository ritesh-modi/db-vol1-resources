-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 26, Listing 26.9 - Quarterly PII access report.
--
  

-- Quarterly PII access report.
WITH pii_tables AS (
  SELECT DISTINCT catalog_name, schema_name, table_name
  FROM main.information_schema.column_tags
  WHERE tag_key = 'pii_level' AND tag_value != 'none'
)
SELECT
  a.event_date,
  a.user_identity.email            AS caller,
  CONCAT(p.catalog_name, '.', p.schema_name, '.', p.table_name) AS pii_table,
  a.action_name,
  COUNT(*)                         AS n_events
FROM system.access.audit a
JOIN pii_tables p
  ON a.request_params.full_name_arg = CONCAT(p.catalog_name, '.', p.schema_name, '.', p.table_name)
WHERE a.event_date BETWEEN '2026-01-01' AND '2026-03-31'
  AND a.action_name IN ('getTable', 'readFile')
GROUP BY 1, 2, 3, 4
ORDER BY a.event_date DESC, caller;
