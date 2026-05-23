-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 26, Listing 26.6 - Query 1: who read main.finance.salaries in the last 90 days.
--
  

-- Query 1: who read main.finance.salaries in the last 90 days.
SELECT
  event_date,
  user_identity.email       AS caller,
  action_name,
  workspace_id,
  request_params.statement  AS statement_preview
FROM system.access.audit
WHERE event_date > current_date - INTERVAL 90 DAYS
  AND action_name = 'getTable'
  AND request_params.full_name_arg = 'main.finance.salaries'
ORDER BY event_date DESC;

-- Query 2: every GRANT or REVOKE on any table tagged pii_level != 'none' in the last quarter.
SELECT
  a.event_date,
  a.user_identity.email                AS admin_who_granted,
  a.action_name,
  a.request_params.securable_full_name AS object,
  t.tag_value                          AS pii_level
FROM system.access.audit          a
JOIN main.information_schema.tags t
  ON a.request_params.securable_full_name = CONCAT(t.catalog_name,'.',t.schema_name,'.',t.table_name)
WHERE a.event_date > current_date - INTERVAL 90 DAYS
  AND a.action_name IN ('grant','revoke')
  AND t.tag_key = 'pii_level'
  AND t.tag_value != 'none';

-- Query 3: who read any file in the main.retail.landing volume last week.
SELECT
  event_date,
  user_identity.email  AS caller,
  request_params.path  AS file_path,
  response.status_code AS status
FROM system.access.audit
WHERE event_date > current_date - INTERVAL 7 DAYS
  AND action_name = 'readFile'
  AND request_params.path LIKE '/Volumes/main/retail/landing/%'
ORDER BY event_date DESC;
