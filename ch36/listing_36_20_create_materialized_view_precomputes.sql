-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.20 - Create a materialized view that precomputes monthly revenue per region.
--
  

-- Create a materialized view that precomputes monthly revenue per region.
CREATE MATERIALIZED VIEW main_prod.retail.mv_monthly_revenue_by_region
    SCHEDULE CRON '0 0 3 * * ?' AT TIME ZONE 'Europe/London'   -- rebuild at 03:00 daily
    AS
SELECT
    DATE_TRUNC('month', o.order_date)   AS month,
    r.region_name,
    SUM(o.total_amount)                 AS revenue,
    COUNT(*)                            AS orders
FROM main_prod.retail.gold_orders o
JOIN main_prod.retail.dim_region  r ON o.region_id = r.region_id
GROUP BY 1, 2;

-- Dashboards and ad-hoc queries hit the MV directly.
SELECT *
FROM main_prod.retail.mv_monthly_revenue_by_region
WHERE month = '2026-04-01';
-- This query reads about 100 rows and finishes in under a second,
-- regardless of the underlying fact table's size.

-- Automatic query rewriting: Databricks can also transparently rewrite a
-- query against the base tables to use the MV, when it knows the MV is
-- equivalent. You still write SQL against gold_orders; the optimizer
-- substitutes the MV when it matches.
