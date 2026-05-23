-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.29 - Let Predictive Optimization re-cluster in the background (or run
--
  

ALTER TABLE main_prod.retail.gold_orders
    CLUSTER BY (order_date, region_id, product_id);

-- Let Predictive Optimization re-cluster in the background (or run
-- OPTIMIZE manually on a maintenance window).
-- NOTE: Liquid-clustered tables do NOT accept a WHERE predicate on
--       OPTIMIZE — Databricks returns DELTA_CLUSTERING_WITH_PARTITION_PREDICATE
--       and refuses to run. Run an unrestricted OPTIMIZE; Liquid clustering
--       already targets only the recently-written files internally.
--       (The WHERE form is still valid on legacy partitioned tables.)
OPTIMIZE main_prod.retail.gold_orders;
