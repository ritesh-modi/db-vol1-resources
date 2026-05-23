-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.4 - 1. Top-10 slowest queries in the last 24 hours.
--
  

-- 1. Top-10 slowest queries in the last 24 hours.
SELECT
    statement_id,
    executed_by,
    statement_text,
    total_duration_ms / 1000 AS seconds,
    read_bytes / 1e9         AS gb_read
FROM system.query.history
WHERE start_time >= CURRENT_TIMESTAMP() - INTERVAL 24 HOURS
  AND status = 'FINISHED'
ORDER BY total_duration_ms DESC
LIMIT 10;

-- 2. Queries that regressed: slower this week vs last week for the same
--    statement_hash (Databricks provides a hash of normalised SQL text).
WITH this_week AS (
    SELECT statement_hash, AVG(total_duration_ms) AS avg_ms_this
    FROM system.query.history
    WHERE start_time >= CURRENT_TIMESTAMP() - INTERVAL 7 DAYS
    GROUP BY statement_hash
),
last_week AS (
    SELECT statement_hash, AVG(total_duration_ms) AS avg_ms_last
    FROM system.query.history
    WHERE start_time >= CURRENT_TIMESTAMP() - INTERVAL 14 DAYS
      AND start_time  < CURRENT_TIMESTAMP() - INTERVAL  7 DAYS
    GROUP BY statement_hash
)
SELECT t.statement_hash, t.avg_ms_this, l.avg_ms_last,
       (t.avg_ms_this - l.avg_ms_last) / l.avg_ms_last AS regression_ratio
FROM this_week t
JOIN last_week l USING (statement_hash)
WHERE t.avg_ms_this > l.avg_ms_last * 1.5          -- 50% slower
ORDER BY regression_ratio DESC
LIMIT 20;

-- 3. Most expensive user this month (bytes read; cost proxy).
SELECT
    executed_by,
    COUNT(*)                AS queries,
    SUM(read_bytes) / 1e12  AS tb_read
FROM system.query.history
WHERE start_time >= DATE_TRUNC('month', CURRENT_DATE())
GROUP BY executed_by
ORDER BY tb_read DESC
LIMIT 20;

-- 4. Queries with spill: where executor memory is undersized for the workload.
SELECT
    statement_id,
    executed_by,
    total_duration_ms / 1000            AS seconds,
    spilled_local_bytes / 1e9           AS gb_spilled,
    read_bytes / 1e9                    AS gb_read
FROM system.query.history
WHERE start_time >= CURRENT_TIMESTAMP() - INTERVAL 7 DAYS
  AND spilled_local_bytes > 10 * 1024 * 1024 * 1024   -- 10 GB
ORDER BY spilled_local_bytes DESC
LIMIT 20;
