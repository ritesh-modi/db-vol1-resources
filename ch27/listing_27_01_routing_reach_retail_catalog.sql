-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 27, Listing 27.1 - Routing: reach the retail catalog + the bronze and silver schemas.
--
  

-- Routing: reach the retail catalog + the bronze and silver schemas.
GRANT USE CATALOG ON CATALOG main TO `sp-retail-etl-prod`;
GRANT USE SCHEMA  ON SCHEMA  main.retail_bronze TO `sp-retail-etl-prod`;
GRANT USE SCHEMA  ON SCHEMA  main.retail_silver TO `sp-retail-etl-prod`;

-- Read the landing zone (volume), write to bronze and silver tables.
GRANT READ VOLUME  ON VOLUME  main.retail_bronze.landing TO `sp-retail-etl-prod`;
GRANT CREATE TABLE ON SCHEMA  main.retail_bronze         TO `sp-retail-etl-prod`;
GRANT CREATE TABLE ON SCHEMA  main.retail_silver         TO `sp-retail-etl-prod`;
GRANT SELECT, MODIFY ON SCHEMA main.retail_bronze TO `sp-retail-etl-prod`;
GRANT SELECT, MODIFY ON SCHEMA main.retail_silver TO `sp-retail-etl-prod`;

-- Explicitly NOT granting: access to the gold schema. The SP is scoped to ingestion.
-- Explicitly NOT granting: MANAGE rights anywhere. The SP cannot re-grant to itself.
-- Explicitly NOT granting: USE CATALOG on finance. Data-plane isolation is automatic.
