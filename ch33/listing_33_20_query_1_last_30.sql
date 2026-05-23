-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 33, Listing 33.20 - Query 1: last 30 days of runs for the retail nightly Job.
--
  

-- Query 1: last 30 days of runs for the retail nightly Job.
SELECT
    date(start_time)                        AS run_date,
    result_state,
    ROUND(execution_duration / 1000.0, 1)   AS duration_sec,
    setup_duration / 1000                   AS setup_sec,
    cleanup_duration / 1000                 AS cleanup_sec
FROM   system.lakeflow.job_run_timeline
WHERE  job_id = 123456789
  AND  start_time > current_timestamp() - INTERVAL 30 DAYS
ORDER BY start_time DESC;

-- Query 2: slowest tasks in today's run of the retail nightly Job.
SELECT
    task_key,
    ROUND(execution_duration / 1000.0, 1)   AS duration_sec,
    result_state
FROM   system.lakeflow.job_task_run_timeline
WHERE  job_id = 123456789
  AND  date(start_time) = current_date()
ORDER BY execution_duration DESC
LIMIT 5;

-- Query 3: failure frequency by task_key, last 7 days.
SELECT
    task_key,
    COUNT(*)                                                 AS total_runs,
    SUM(CASE WHEN result_state = 'FAILED' THEN 1 ELSE 0 END) AS fails,
    ROUND(SUM(CASE WHEN result_state = 'FAILED' THEN 1 ELSE 0 END)
          / NULLIF(COUNT(*), 0), 3)                          AS fail_rate
FROM   system.lakeflow.job_task_run_timeline
WHERE  job_id = 123456789
  AND  start_time > current_timestamp() - INTERVAL 7 DAYS
GROUP BY task_key
HAVING fails > 0
ORDER BY fail_rate DESC;
