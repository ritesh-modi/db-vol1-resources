-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.4 - Query 1: who read main.finance.salaries in the last quarter.
--
  

-- Query 1: who read main.finance.salaries in the last quarter.
SELECT
    event_date,
    user_identity.email                 AS caller,
    action_name,
    source_ip_address,
    workspace_id
FROM   system.access.audit
WHERE  event_date BETWEEN '2026-01-01' AND '2026-03-31'
  AND  action_name IN ('getTable', 'readFile')
  AND  request_params.full_name_arg = 'main.finance.salaries'
ORDER BY event_date DESC;

-- Query 2: denied access attempts against sensitive tables.
-- Every row here is either a misconfigured grant or a security incident worth investigating.
SELECT
    event_date,
    user_identity.email                 AS caller,
    request_params.full_name_arg        AS target,
    action_name,
    response.status_code                AS status,
    response.error_message              AS error
FROM   system.access.audit
WHERE  event_date > current_date - INTERVAL 30 DAYS
  AND  response.status_code = 403
  AND  request_params.full_name_arg LIKE 'main.finance%'
ORDER BY event_date DESC;

-- Query 3: grant/revoke events on sensitive schemas, last 90 days.
-- Essential for audit trail: "who changed access to this table, and when?"
SELECT
    event_date,
    user_identity.email                 AS admin,
    action_name,
    request_params.securable_full_name  AS target,
    request_params.grantee              AS grantee,
    request_params.privileges           AS privileges
FROM   system.access.audit
WHERE  event_date > current_date - INTERVAL 90 DAYS
  AND  action_name IN ('grant', 'revoke', 'updateSecurable')
  AND  request_params.securable_full_name LIKE 'main.finance%'
ORDER BY event_date DESC;
