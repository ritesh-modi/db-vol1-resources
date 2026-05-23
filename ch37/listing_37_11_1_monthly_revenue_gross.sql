-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 37, Listing 37.11 - 1. monthly_revenue: gross revenue excluding refunds.
--
  

-- 1. monthly_revenue: gross revenue excluding refunds.
CREATE METRIC VIEW main_prod.retail.monthly_revenue
    COMMENT 'Gross revenue by month, region, product.'
    OWNER 'retail-analytics@corp.com'
    TAGS ('certified' = 'true', 'version' = '1.2.0')
AS
SELECT
    SUM(total_amount) AS revenue,
    COUNT(DISTINCT order_id) AS orders,
    DATE_TRUNC('month', order_date) AS month,
    region_id,
    product_id
FROM main_prod.retail.gold_orders
WHERE order_status = 'completed' AND is_test_order = FALSE
GROUP BY month, region_id, product_id;

-- 2. active_customers: unique customers with at least one completed order.
CREATE METRIC VIEW main_prod.retail.active_customers
    COMMENT 'Count of unique customers per month per region.'
    OWNER 'retail-analytics@corp.com'
    TAGS ('certified' = 'true', 'version' = '1.0.0')
AS
SELECT
    COUNT(DISTINCT customer_id) AS active_customers,
    DATE_TRUNC('month', order_date) AS month,
    region_id
FROM main_prod.retail.gold_orders
WHERE order_status = 'completed' AND is_test_order = FALSE
GROUP BY month, region_id;

-- 3. monthly_cogs: cost of goods sold per month per product per region.
CREATE METRIC VIEW main_prod.retail.monthly_cogs
    COMMENT 'Cost of goods sold, tied to order fulfilment.'
    OWNER 'retail-analytics@corp.com'
    TAGS ('certified' = 'true', 'version' = '1.0.0')
AS
SELECT
    SUM(unit_cost * quantity) AS cost,
    DATE_TRUNC('month', order_date) AS month,
    region_id,
    product_id
FROM main_prod.retail.gold_order_items
WHERE order_status = 'completed' AND is_test_order = FALSE
GROUP BY month, region_id, product_id;

-- 4. monthly_returns: refund count and amount per month per region.
CREATE METRIC VIEW main_prod.retail.monthly_returns
    COMMENT 'Returned orders within the month of original purchase.'
    OWNER 'retail-analytics@corp.com'
    TAGS ('certified' = 'true', 'version' = '1.0.0')
AS
SELECT
    SUM(refund_amount) AS refund_total,
    COUNT(DISTINCT order_id) AS returns,
    DATE_TRUNC('month', original_order_date) AS month,
    region_id
FROM main_prod.retail.gold_refunds
GROUP BY month, region_id;
