-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.4 - Query 1: what PO ran against the retail catalog in the last seven days.
--
  

-- Query 1: what PO ran against the retail catalog in the last seven days.
SELECT
    catalog_name, schema_name, table_name,
    operation_type,
    SUM(usage_quantity)      AS total_dbus,
    COUNT(*)                 AS run_count,
    MAX(end_time)            AS last_run
FROM system.predictive_optimization.operations
WHERE catalog_name = 'main'
  AND schema_name LIKE 'retail%'
  AND end_time > current_timestamp() - INTERVAL 7 DAYS
GROUP BY 1, 2, 3, 4
ORDER BY total_dbus DESC;

-- Query 2: tables where PO is recommending a clustering-key change.
SELECT
    catalog_name, schema_name, table_name,
    current_clustering_columns,
    recommended_clustering_columns,
    recommendation_time,
    recommendation_reason
FROM system.predictive_optimization.recommendations
WHERE catalog_name = 'main'
  AND recommendation_time > current_timestamp() - INTERVAL 14 DAYS
  AND current_clustering_columns != recommended_clustering_columns;

-- Query 3: PO cost attribution against billing.
SELECT
    custom_tags.team,
    SUM(usage_quantity * list_price) AS po_cost_dollars
FROM system.billing.usage
WHERE product_features.sku_name = 'PREDICTIVE_OPTIMIZATION'
  AND usage_date > current_date - INTERVAL 30 DAYS
GROUP BY 1
ORDER BY 2 DESC;
