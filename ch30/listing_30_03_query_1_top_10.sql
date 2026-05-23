-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.3 - Query 1: top 10 most expensive queries this week.
--
  

-- Query 1: top 10 most expensive queries this week.
SELECT
    query_start_time,
    executed_by.email                     AS user,
    compute_id,
    duration_ms,
    query_cost,
    LEFT(statement_text, 120)             AS preview
FROM   system.query.history
WHERE  query_start_time > current_timestamp() - INTERVAL 7 DAYS
  AND  status = 'SUCCESS'
ORDER BY query_cost DESC
LIMIT 10;

-- Query 2: queries with high spill ratios (signals memory pressure).
SELECT
    query_start_time,
    compute_id,
    duration_ms,
    bytes_read,
    bytes_spilled,
    ROUND(bytes_spilled / NULLIF(bytes_read, 0), 2) AS spill_ratio,
    LEFT(statement_text, 120) AS preview
FROM   system.query.history
WHERE  query_start_time > current_timestamp() - INTERVAL 24 HOURS
  AND  bytes_spilled > 10 * 1024 * 1024 * 1024   -- more than 10 GB spill
ORDER BY spill_ratio DESC
LIMIT 10;

-- Query 3: statement shapes that fail most often (pattern discovery).
-- Normalize by grouping on the first 80 chars after stripping literals.
WITH normalized AS (
    SELECT
        regexp_replace(regexp_replace(
            LEFT(statement_text, 120),
            "'[^']*'", "'?'"),        -- collapse string literals
            "[0-9]+", "?"             -- collapse numeric literals
        )                    AS shape,
        status,
        error_message
    FROM   system.query.history
    WHERE  query_start_time > current_timestamp() - INTERVAL 7 DAYS
)
SELECT
    shape,
    COUNT(*)                                           AS total_runs,
    SUM(CASE WHEN status = 'FAILED' THEN 1 ELSE 0 END) AS fails,
    ROUND(SUM(CASE WHEN status = 'FAILED' THEN 1 ELSE 0 END)
          / NULLIF(COUNT(*), 0), 3)                    AS fail_rate,
    MAX(error_message)                                 AS sample_error
FROM   normalized
GROUP BY shape
HAVING fail_rate > 0.1 AND total_runs > 10
ORDER BY fail_rate DESC, total_runs DESC
LIMIT 20;
