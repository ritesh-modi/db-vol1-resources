-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.8 - Migrate a single HMS table to a UC external table with SYNC.
--
  

-- Migrate a single HMS table to a UC external table with SYNC.
-- Prerequisite: a UC external location registered over the storage path (Chapter 25).
SYNC TABLE main.retail.orders_archive
  FROM hive_metastore.retail.orders_archive;

-- Dry-run mode: report what SYNC would do without actually doing it.
SYNC TABLE main.retail.orders_archive
  FROM hive_metastore.retail.orders_archive
  DRY RUN;

-- Migrate a whole schema in one command.
SYNC SCHEMA main.retail_archive
  FROM hive_metastore.retail_archive;

-- Verify the migration.
DESCRIBE EXTENDED main.retail.orders_archive;
-- Table type should show EXTERNAL, storage location should match the HMS table.

-- After verification, drop the HMS copy to prevent divergence.
DROP TABLE hive_metastore.retail.orders_archive;
