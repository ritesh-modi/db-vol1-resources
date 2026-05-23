-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 32, Listing 32.8 - Query 1: last 30 days of pipeline runs with duration and outcome.
--
  

-- Query 1: last 30 days of pipeline runs with duration and outcome.
SELECT
    event_timestamp,
    details:update_id                           AS run_id,
    details:flow_progress.flow_name             AS flow,
    details:flow_progress.status                AS status,
    details:flow_progress.metrics.num_output_rows AS rows_written
FROM   main.retail.silver._sdp_event_log_<pipeline-id>
WHERE  event_type = 'flow_progress'
  AND  event_timestamp > current_timestamp() - INTERVAL 30 DAYS
ORDER BY event_timestamp DESC;

-- Query 2: rows per table per run.
SELECT
    details:update_id        AS run_id,
    details:flow_progress.flow_name AS table_name,
    SUM(details:flow_progress.metrics.num_output_rows) AS total_rows
FROM   main.retail.silver._sdp_event_log_<pipeline-id>
WHERE  event_type = 'flow_progress'
  AND  details:flow_progress.status = 'COMPLETED'
  AND  event_timestamp > current_timestamp() - INTERVAL 7 DAYS
GROUP BY 1, 2
ORDER BY run_id DESC, table_name;

-- Query 3: expectation violations by rule, last 7 days.
SELECT
    details:flow_progress.flow_name    AS table_name,
    expectation.name                   AS rule,
    SUM(expectation.passed_records)    AS passed,
    SUM(expectation.failed_records)    AS failed,
    ROUND(100.0 * SUM(expectation.failed_records)
          / NULLIF(SUM(expectation.passed_records) + SUM(expectation.failed_records), 0), 2)
                                       AS fail_pct
FROM   main.retail.silver._sdp_event_log_<pipeline-id>
LATERAL VIEW EXPLODE(details:flow_progress.data_quality.expectations) e AS expectation
WHERE  event_type = 'flow_progress'
  AND  event_timestamp > current_timestamp() - INTERVAL 7 DAYS
GROUP BY 1, 2
HAVING fail_pct > 0
ORDER BY fail_pct DESC;
