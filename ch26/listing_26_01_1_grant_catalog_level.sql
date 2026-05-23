-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 26, Listing 26.1 - 1. Grant catalog-level routing to the whole retail business unit (an Entra group).
--
  

-- 1. Grant catalog-level routing to the whole retail business unit (an Entra group).
GRANT USE CATALOG ON CATALOG main TO retail_business_unit;

-- 2. Grant schema-level routing + read access to the analyst group inside retail.
--    In Unity Catalog, GRANT SELECT ON SCHEMA cascades to every current and
--    future table in the schema. The legacy "ON ALL TABLES IN SCHEMA" form
--    is Hive-metastore syntax and is rejected by the UC parser.
GRANT USE SCHEMA ON SCHEMA main.retail TO retail_analysts;
GRANT SELECT ON SCHEMA main.retail TO retail_analysts;

-- 3. The ETL service principal needs write access to the bronze and silver schemas.
GRANT USE SCHEMA, SELECT, MODIFY, CREATE TABLE
  ON SCHEMA main.retail_bronze TO `sp-retail-etl-prod`;
GRANT USE SCHEMA, SELECT, MODIFY, CREATE TABLE
  ON SCHEMA main.retail_silver TO `sp-retail-etl-prod`;

-- 4. The ML team needs to execute the scoring model and read feature tables.
GRANT USE SCHEMA ON SCHEMA main.retail_gold TO retail_ml;
GRANT SELECT ON TABLE main.retail_gold.customer_features TO retail_ml;
-- NOTE: GRANT EXECUTE ON MODEL <name> is not yet accepted by the Databricks
-- SQL grammar (rejected by both Spark SQL and DBSQL warehouses). To grant
-- EXECUTE on a registered model in Unity Catalog, use the SDK or REST API:
--   from databricks.sdk import WorkspaceClient
--   from databricks.sdk.service.catalog import (
--       PermissionsChange, SecurableType, Privilege)
--   WorkspaceClient().grants.update(
--       securable_type=SecurableType.FUNCTION,        # registered models are functions in UC
--       full_name="main.retail_gold.ltv_model",
--       changes=[PermissionsChange(principal="retail_ml",
--                                  add=[Privilege.EXECUTE])])

-- 5. Volume for vendor-dropped files, read for analysts, write for ingestion SP.
GRANT READ VOLUME ON VOLUME main.retail.landing TO retail_analysts;
GRANT WRITE VOLUME ON VOLUME main.retail.landing TO `sp-retail-etl-prod`;
