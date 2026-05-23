-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.6 - Query 1: warehouse start-stop pattern for the retail-dashboards warehouse.
--
  

-- Query 1: warehouse start-stop pattern for the retail-dashboards warehouse.
SELECT
    event_date,
    event_type,
    COUNT(*)                                          AS event_count,
    MIN(event_time)                                   AS first_event,
    MAX(event_time)                                   AS last_event
FROM   system.compute.warehouse_events
WHERE  warehouse_id = '<warehouse-id>'
  AND  event_date > current_date - INTERVAL 7 DAYS
GROUP BY event_date, event_type
ORDER BY event_date DESC, event_type;

-- Query 2: serverless warehouse time-to-ready distribution.
WITH starts AS (
    SELECT warehouse_id, event_time AS start_time, event_id
    FROM   system.compute.warehouse_events
    WHERE  event_type = 'STARTING'
      AND  event_time > current_timestamp() - INTERVAL 1 DAYS
),
readys AS (
    SELECT warehouse_id, event_time AS ready_time, event_id
    FROM   system.compute.warehouse_events
    WHERE  event_type = 'RUNNING'
      AND  event_time > current_timestamp() - INTERVAL 1 DAYS
)
SELECT
    s.warehouse_id,
    timestamp_diff(MILLISECOND, s.start_time, r.ready_time) AS time_to_ready_ms
FROM   starts s
JOIN   readys r
  ON   s.warehouse_id = r.warehouse_id
  AND  r.ready_time = (SELECT MIN(ready_time) FROM readys r2
                       WHERE r2.warehouse_id = s.warehouse_id
                         AND r2.ready_time > s.start_time)
ORDER BY time_to_ready_ms DESC
LIMIT 20;
