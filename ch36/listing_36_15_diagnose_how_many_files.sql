-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.15 - Diagnose: how many files, what average size?
--
  

-- Diagnose: how many files, what average size?
-- DESCRIBE DETAIL is a standalone statement on Databricks SQL; the
-- "SELECT ... FROM (DESCRIBE DETAIL ...)" subquery form is a parse error.
-- Read numFiles and sizeInBytes off the single result row; the average is
-- sizeInBytes / numFiles / (1024*1024).
DESCRIBE DETAIL main_prod.retail.bronze_events;

--   numFiles   sizeInBytes           ⇒  avg_file_mb   total_gb
--   --------   -----------              -----------   --------
--   120,000    86,000,000,000           0.68          80.1     <-- way too many files

-- Fix: OPTIMIZE compacts small files into files of the target size.
-- With Liquid Clustering enabled, OPTIMIZE also re-clusters at the same time.
OPTIMIZE main_prod.retail.bronze_events;

-- Target the newer files only (last 7 days), for a running maintenance
-- schedule. Useful on huge tables where a full OPTIMIZE is expensive.
OPTIMIZE main_prod.retail.bronze_events
WHERE event_date >= CURRENT_DATE() - INTERVAL 7 DAYS;

-- Prevent it recurring: configure auto-compaction on the table.
ALTER TABLE main_prod.retail.bronze_events
SET TBLPROPERTIES (
    'delta.autoOptimize.optimizeWrite' = 'true',    -- write-side compaction
    'delta.autoOptimize.autoCompact'   = 'true'     -- post-write merge
);

-- With Predictive Optimization enabled (Chapter 29), the platform runs
-- OPTIMIZE on its own schedule; you rarely run it by hand.
