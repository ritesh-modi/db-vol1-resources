-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 37, Listing 37.3 - A composed metric view: gross_margin references two upstream metric views.
--
-- The chapter's original draft used `CREATE METRIC ...` (no VIEW) +
-- `FROM METRIC(view) AS r`. Neither exists in Databricks SQL. The real
-- forms are `CREATE METRIC VIEW <name> AS SELECT ...` and a plain
-- `FROM <metric_view_name> r` — metric views are queryable like any view.

CREATE METRIC VIEW main_prod.retail.gross_margin
    COMMENT 'Revenue minus cost of goods sold, by month and region.'
    TBLPROPERTIES ('owner' = 'retail-analytics@corp.com')
AS
SELECT
    r.month,
    r.region_id,
    r.revenue - c.cost AS gross_margin,
    r.revenue          AS revenue,
    c.cost             AS cost
FROM main_prod.retail.monthly_revenue r
JOIN main_prod.retail.monthly_cogs    c
    USING (month, region_id);

-- Key points:
--   1. Metric views are read like any view; no special METRIC(...) call needed.
--   2. If monthly_revenue's underlying definition changes, gross_margin
--      reflects it on the next refresh.
--   3. Genie and dashboards see gross_margin as a first-class metric
--      with its own dimensions and measures.
