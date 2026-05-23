-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 37, Listing 37.6 - A Lakeview chart's underlying SQL.
--
-- The chapter's original draft showed `FROM METRIC(metric_view) AS m`. The
-- shipped form is just `FROM <metric_view_name> AS m` — a metric view is
-- a plain queryable view. Wrap measure expressions in MEASURE() when you
-- want to aggregate by the metric's canonical measure name.

SELECT
    dim.region_name,
    m.month,
    MEASURE(revenue) AS revenue
FROM main_prod.retail.monthly_revenue AS m
JOIN main_prod.retail.dim_region      AS dim
    ON m.region_id = dim.region_id
WHERE m.month >= DATE '2026-01-01'
GROUP BY dim.region_name, m.month
ORDER BY m.month, dim.region_name;

-- Three things to notice about this generated SQL:
--   1. No aggregation arithmetic is written by the user — MEASURE() picks
--      up the metric view's measure definition.
--   2. The metric view participates in JOINs and filters like any view.
--   3. A change to the metric view's underlying SELECT flows through
--      here on next refresh, without editing the dashboard.
