-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 37, Listing 37.8 - In a SQL notebook or DBSQL query.
--
-- Real form of `FROM METRIC(view)` is a plain `FROM <view>`. Use
-- MEASURE(<measure_name>) to aggregate by the metric view's canonical
-- measure expression.

-- Top 5 regions by revenue this quarter.
SELECT
    dim.region_name,
    MEASURE(revenue) AS q_revenue
FROM main_prod.retail.monthly_revenue m
JOIN main_prod.retail.dim_region dim
    ON m.region_id = dim.region_id
WHERE m.month >= DATE_TRUNC('quarter', CURRENT_DATE())
GROUP BY dim.region_name
ORDER BY q_revenue DESC
LIMIT 5;

-- Compose multiple metric views in one query.
SELECT
    r.month,
    MEASURE(revenue)    AS revenue,
    MEASURE(cost)       AS cost,
    MEASURE(revenue) - MEASURE(cost)                          AS margin,
    (MEASURE(revenue) - MEASURE(cost)) / NULLIF(MEASURE(revenue), 0) AS margin_pct
FROM main_prod.retail.monthly_revenue r
JOIN main_prod.retail.monthly_cogs    c
    USING (month, region_id)
WHERE r.month >= '2026-01-01'
GROUP BY r.month;
