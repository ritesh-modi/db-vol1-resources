-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 28, Listing 28.11 - A dashboard widget or Genie space would run something equivalent to this.
--
  

-- A dashboard widget or Genie space would run something equivalent to this.
SELECT order_month, priority, revenue, order_count, avg_order
FROM   main.retail_gold.total_revenue
WHERE  order_month >= date_trunc('month', current_date()) - INTERVAL 12 MONTHS
ORDER BY order_month DESC, revenue DESC;

-- Inspect lineage: the metric view's column_lineage traces back to bronze.
SELECT source_table_full_name,
       source_column_name,
       target_table_full_name,
       target_column_name
FROM   system.access.column_lineage
WHERE  target_table_full_name = 'main.retail_gold.total_revenue'
ORDER BY source_table_full_name;
