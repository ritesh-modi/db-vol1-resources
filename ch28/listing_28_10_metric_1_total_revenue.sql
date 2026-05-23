-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 28, Listing 28.10 - Metric 1: total_revenue, completed-order revenue by month and region.
--
  

-- Metric 1: total_revenue, completed-order revenue by month and region.
CREATE METRIC VIEW main.retail_gold.total_revenue
AS
  SELECT
    order_month, priority,
    total_amount, customer_id
  FROM main.retail_silver.orders_clean
  WHERE order_status = 'completed'
DIMENSIONS (
  order_month   TIMESTAMP,
  priority      STRING
)
MEASURES (
  revenue       SUM(total_amount),
  order_count   COUNT(*),
  avg_order     SUM(total_amount) / NULLIF(COUNT(*), 0)
)
COMMENT 'Certified total-revenue metric (owner: retail-analytics).';

-- Metric 2: active_customers, distinct purchasing customers per month.
CREATE METRIC VIEW main.retail_gold.active_customers
AS
  SELECT
    order_month, priority, customer_id
  FROM main.retail_silver.orders_clean
  WHERE order_status = 'completed'
DIMENSIONS (
  order_month   TIMESTAMP,
  priority      STRING
)
MEASURES (
  active_count  COUNT(DISTINCT customer_id)
)
COMMENT 'Certified active-customers metric.';

-- Metric 3: churn_rate, customers present last month absent this month.
CREATE METRIC VIEW main.retail_gold.churn_rate
AS
  WITH monthly AS (
    SELECT DISTINCT order_month, customer_id
    FROM main.retail_silver.orders_clean
    WHERE order_status = 'completed'
  ),
  churn_calc AS (
    SELECT
      m2.order_month,
      COUNT(DISTINCT m1.customer_id) AS prev_month_customers,
      COUNT(DISTINCT CASE
        WHEN m3.customer_id IS NULL THEN m1.customer_id END) AS churned
    FROM monthly m1
    JOIN monthly m2 ON m2.order_month = add_months(m1.order_month, 1)
    LEFT JOIN monthly m3
      ON m3.order_month = m2.order_month
     AND m3.customer_id = m1.customer_id
    GROUP BY m2.order_month
  )
  SELECT order_month,
         churned,
         prev_month_customers,
         churned AS churned_for_measure,
         prev_month_customers AS prev_for_measure
  FROM churn_calc
DIMENSIONS (
  order_month   TIMESTAMP
)
MEASURES (
  churn_rate    SUM(churned_for_measure) / NULLIF(SUM(prev_for_measure), 0)
)
COMMENT 'Certified monthly churn rate, retail gold tier.';
