-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.7 - extracted listing
--
  

ALTER TABLE main.retail.orders_legacy
  CLUSTER BY (customer_id, order_date);

-- Use ENABLE PREDICTIVE OPTIMIZATION; the `SET TBLPROPERTIES
-- ('delta.predictiveOptimization' = 'true')` form is rejected by Delta
-- with DELTA_UNKNOWN_CONFIGURATION.
ALTER TABLE main.retail.orders_legacy ENABLE PREDICTIVE OPTIMIZATION;

DESCRIBE DETAIL main.retail.orders_legacy;
-- partitionColumns now shows: [] (inherits from Liquid Clustering)
-- clusteringColumns now shows: [customer_id, order_date]
-- predictiveOptimization now shows: 'ENABLED'
