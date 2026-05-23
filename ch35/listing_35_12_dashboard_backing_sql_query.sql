-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 35, Listing 35.12 - A dashboard-backing SQL query that surfaces the last 14 days of
--
  

-- A dashboard-backing SQL query that surfaces the last 14 days of
-- production runs for the retail_nightly Job.

SELECT
    DATE(period_start_time)                        AS run_date,
    result_state,
    TIMESTAMPDIFF(MINUTE, period_start_time,
                  period_end_time)                 AS duration_minutes,
    run_id
FROM system.lakeflow.job_run_timeline
WHERE workspace_id = 1234567890123
  AND job_id       = 987654321                     -- retail_nightly in prod
  AND period_start_time >= CURRENT_DATE() - INTERVAL 14 DAYS
ORDER BY period_start_time DESC;

-- Paired alert query, runs every hour: has the Job run in the last 24h?
WITH latest AS (
    SELECT MAX(period_start_time) AS last_run_ts
    FROM system.lakeflow.job_run_timeline
    WHERE job_id = 987654321
)
SELECT
    CASE
        WHEN last_run_ts < CURRENT_TIMESTAMP() - INTERVAL 25 HOURS
        THEN 'ALERT: retail_nightly has not run in the last 25 hours'
        ELSE 'OK'
    END AS status,
    last_run_ts
FROM latest;
