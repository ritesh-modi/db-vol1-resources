-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 34, Listing 34.19 - Run in staging's SQL editor or as a databricks sql query.
--
  

-- Run in staging's SQL editor or as a databricks sql query.
SELECT
    MAX(order_ts)            AS latest_order,
    COUNT(DISTINCT order_id) AS orders_today,
    SUM(total_amount)        AS revenue_today
FROM main_staging.retail.gold_orders
WHERE order_date = CURRENT_DATE();

-- Expected shape: latest_order is within the last hour; orders_today is
-- in the thousands (not zero, not millions); revenue_today is sane.

-- Then notify the QA team.
--   Slack message to #retail-qa: "staging-retail v2.3.1 deployed and verified.
--   main_staging.retail.gold_orders has today's data. Please run your smoke tests."
