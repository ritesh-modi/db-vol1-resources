-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.7 - View 1: top 10 expensive queries, rolling 24 hours.
--
  

-- View 1: top 10 expensive queries, rolling 24 hours.
CREATE OR REPLACE VIEW platform_ops.reports.top_expensive_queries AS
SELECT
    query_start_time,
    executed_by.email          AS user,
    compute_id,
    ROUND(duration_ms / 1000.0, 1) AS duration_sec,
    ROUND(query_cost, 2)       AS query_cost_dbus,
    LEFT(statement_text, 200)  AS preview
FROM   system.query.history
WHERE  query_start_time > current_timestamp() - INTERVAL 24 HOURS
  AND  status = 'SUCCESS'
ORDER BY query_cost DESC
LIMIT 10;

-- View 2: DBU cost by team, rolling 30 days, excluding untagged.
CREATE OR REPLACE VIEW platform_ops.reports.cost_by_team_30d AS
SELECT
    custom_tags.team AS team,
    ROUND(SUM(usage_quantity * list_price_usd), 2) AS total_usd,
    ROUND(SUM(usage_quantity), 0)                  AS total_dbus
FROM   system.billing.usage
WHERE  usage_date > current_date - INTERVAL 30 DAYS
  AND  custom_tags.team IS NOT NULL
GROUP BY custom_tags.team
ORDER BY total_usd DESC;

-- View 3: recent reads of sensitivity=high tables.
CREATE OR REPLACE VIEW platform_ops.reports.sensitive_reads_7d AS
SELECT
    a.event_date,
    a.user_identity.email                AS caller,
    a.request_params.full_name_arg       AS target,
    COUNT(*)                             AS reads
FROM   system.access.audit a
JOIN   main.information_schema.tags t
  ON   a.request_params.full_name_arg =
       CONCAT(t.catalog_name, '.', t.schema_name, '.', t.table_name)
WHERE  a.event_date > current_date - INTERVAL 7 DAYS
  AND  a.action_name IN ('getTable', 'readFile')
  AND  t.tag_key = 'sensitivity' AND t.tag_value = 'high'
GROUP BY 1, 2, 3
ORDER BY a.event_date DESC, reads DESC;
