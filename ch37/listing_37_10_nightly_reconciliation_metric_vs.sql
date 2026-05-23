-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 37, Listing 37.10 - Nightly reconciliation: metric vs finance's independent calculation.
-- Runs in a Lakeflow Job at 05:00 daily, alerts on >0.5% divergence.

WITH metric_rollup AS (
    SELECT month, MEASURE(revenue) AS metric_total
    FROM main_prod.retail.monthly_revenue
    WHERE month >= CURRENT_DATE() - INTERVAL 7 DAYS
    GROUP BY month
),
finance_rollup AS (
    SELECT month, SUM(gl_revenue) AS finance_total
    FROM main_prod.finance.gl_monthly_close
    WHERE month >= CURRENT_DATE() - INTERVAL 7 DAYS
    GROUP BY month
)
SELECT
    m.month,
    m.metric_total,
    f.finance_total,
    (m.metric_total - f.finance_total) / f.finance_total AS divergence_pct
FROM metric_rollup m
JOIN finance_rollup f USING (month)
WHERE ABS((m.metric_total - f.finance_total) / f.finance_total) > 0.005  -- 0.5%
ORDER BY m.month DESC;
-- Any rows returned means the two sources disagree. Pager fires.
