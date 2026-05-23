-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.11 - Dry-run every retail HMS schema.
--
  

-- Dry-run every retail HMS schema.
-- Repeat for each schema; script this in the CLI for twenty-seven schemas.
SYNC SCHEMA main.retail_archive FROM hive_metastore.retail_archive DRY RUN;
SYNC SCHEMA main.retail_dim     FROM hive_metastore.retail_dim     DRY RUN;
-- ... etc

-- Run the real SYNC after DRY RUN output is reviewed.
SYNC SCHEMA main.retail_archive FROM hive_metastore.retail_archive;
SYNC SCHEMA main.retail_dim     FROM hive_metastore.retail_dim;
-- ... etc

-- Verify: every HMS table now has a UC external-table counterpart.
SELECT hms.table_schema, hms.table_name
FROM   hive_metastore.information_schema.tables hms
LEFT JOIN main.information_schema.tables uc
  ON   uc.table_schema = hms.table_schema
  AND  uc.table_name = hms.table_name
WHERE  uc.table_name IS NULL;
-- Rows in the output are un-synced; investigate each.
