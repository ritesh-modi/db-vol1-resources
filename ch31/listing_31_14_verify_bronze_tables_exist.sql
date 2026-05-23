-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 31, Listing 31.14 - Verify the three bronze tables exist with the expected shapes.
--
  

-- Verify the three bronze tables exist with the expected shapes.
SELECT table_name,
       CASE WHEN table_name = 'bronze_orders' THEN 'Auto Loader (cloudFiles)'
            WHEN table_name LIKE 'bronze_salesforce_%' THEN 'Lakeflow Connect (Salesforce)'
            WHEN table_name = 'bronze_product_feed' THEN 'File-arrival job'
       END AS expected_source
FROM   main.information_schema.tables
WHERE  table_schema = 'retail'
  AND  table_name LIKE 'bronze_%'
ORDER BY table_name;

-- Inspect the lineage edges UC captured.
SELECT source_table_full_name, target_table_full_name, MAX(event_time) AS last_write
FROM   system.access.table_lineage
WHERE  target_table_full_name LIKE 'main.retail.bronze_%'
  AND  event_time > current_timestamp() - INTERVAL 24 HOURS
GROUP BY 1, 2
ORDER BY target_table_full_name;

-- Row counts (sanity check).
SELECT 'bronze_orders'                AS tbl, COUNT(*) AS rows FROM main.retail.bronze_orders
UNION ALL
SELECT 'bronze_salesforce_accounts'   AS tbl, COUNT(*) AS rows FROM main.retail.bronze_salesforce_accounts
UNION ALL
SELECT 'bronze_salesforce_contacts'   AS tbl, COUNT(*) AS rows FROM main.retail.bronze_salesforce_contacts
UNION ALL
SELECT 'bronze_product_feed'          AS tbl, COUNT(*) AS rows FROM main.retail.bronze_product_feed;
