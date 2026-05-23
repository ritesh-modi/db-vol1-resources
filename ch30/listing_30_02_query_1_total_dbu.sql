-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.2 - Query 1: total DBU spend by team, last 30 days.
--
  

-- Query 1: total DBU spend by team, last 30 days.
SELECT
    custom_tags.team                                      AS team,
    SUM(usage_quantity * list_price_usd)                  AS total_usd,
    SUM(usage_quantity)                                   AS total_dbus
FROM   system.billing.usage
WHERE  usage_date > current_date - INTERVAL 30 DAYS
  AND  custom_tags.team IS NOT NULL
GROUP BY custom_tags.team
ORDER BY total_usd DESC;

-- Query 2: top 10 workloads (jobs, warehouses, endpoints) by cost this week.
SELECT
    identity_metadata.run_as                              AS ran_as,
    sku_name,
    workspace_id,
    SUM(usage_quantity * list_price_usd)                  AS week_usd,
    MIN(usage_date)                                       AS first_seen,
    MAX(usage_date)                                       AS last_seen
FROM   system.billing.usage
WHERE  usage_date > current_date - INTERVAL 7 DAYS
GROUP BY identity_metadata.run_as, sku_name, workspace_id
ORDER BY week_usd DESC
LIMIT 10;

-- Query 3: untagged cost, the chargeback cleanup target.
SELECT
    sku_name,
    workspace_id,
    SUM(usage_quantity * list_price_usd)                  AS untagged_usd
FROM   system.billing.usage
WHERE  usage_date > current_date - INTERVAL 30 DAYS
  AND  (custom_tags.team IS NULL OR custom_tags.team = '')
GROUP BY sku_name, workspace_id
ORDER BY untagged_usd DESC;
