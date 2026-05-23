-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 37, Listing 37.9 - A breaking change: "revenue" now excludes returns within 30 days of purchase.
--
  

-- A breaking change: "revenue" now excludes returns within 30 days of purchase.
-- The number goes down 3%. This is a MAJOR version bump.

-- Step 1: create the new version as a new metric.
CREATE METRIC VIEW main_prod.retail.monthly_revenue_v2
    COMMENT 'Revenue excluding returns within 30 days (v2 definition).'
    OWNER 'retail-analytics@corp.com'
    TAGS ('certified' = 'true', 'version' = '2.0.0')
AS
    SELECT ...;

-- Step 2: mark the old metric deprecated; point to the replacement.
ALTER METRIC main_prod.retail.monthly_revenue SET TAGS (
    'deprecated'          = 'true',
    'deprecation_date'    = '2026-08-01',
    'replacement'         = 'main_prod.retail.monthly_revenue_v2',
    'migration_notes'     = 'v2 excludes sub-30-day returns; re-baseline dashboards.'
);

-- Step 3: emit a warning to every consumer via the deprecation banner in Genie
-- and Catalog Explorer. Every read on monthly_revenue now shows the warning.

-- Step 4: after the deprecation date, the metric moves to archived state.
-- It still resolves (so old dashboards do not break mid-quarter), but it
-- returns a clear "ARCHIVED: replaced by monthly_revenue_v2" note.
