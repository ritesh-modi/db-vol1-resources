-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 37, Listing 37.2 - A full CREATE METRIC VIEW for monthly_revenue.
--
-- Real DDL is `CREATE METRIC VIEW`. Owner is set via `ALTER ... OWNER TO`
-- after creation; tags go in TBLPROPERTIES.

CREATE METRIC VIEW main_prod.retail.monthly_revenue
    COMMENT 'Gross revenue excluding refunds, aggregated monthly.'
    TBLPROPERTIES (
        'certified' = 'true',
        'version'   = '1.2.0'
    )
AS
WITH base AS (
    SELECT
        order_id,
        region_id,
        product_id,
        customer_id,
        total_amount,
        order_date,
        order_status
    FROM main_prod.retail.gold_orders
    WHERE order_status = 'completed'            -- filter: only completed
      AND is_test_order = FALSE                 -- filter: exclude test
      AND NOT EXISTS (
          SELECT 1
          FROM main_prod.retail.gold_refunds r
          WHERE r.original_order_id = gold_orders.order_id
      )                                          -- filter: exclude refunded
)
SELECT
    -- measure(s): the aggregatable numbers
    SUM(total_amount)           AS revenue,
    COUNT(DISTINCT order_id)    AS orders,
    COUNT(DISTINCT customer_id) AS active_customers,

    -- dimension(s): the breakdowns
    DATE_TRUNC('month', order_date) AS month,
    region_id,
    product_id
FROM base
GROUP BY month, region_id, product_id;

-- After CREATE: transfer ownership to the analytics group.
-- ALTER VIEW main_prod.retail.monthly_revenue
--     OWNER TO `retail-analytics@corp.com`;
