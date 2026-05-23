-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 25, Listing 25.3 - Step 1: create a dedicated schema inside the main catalog.
--
  

-- Step 1: create a dedicated schema inside the main catalog.
CREATE SCHEMA IF NOT EXISTS main.ch25_sandbox
  COMMENT 'Chapter 25 hands-on, safe to drop.';

-- Step 2: create a managed Delta table populated from samples.
CREATE OR REPLACE TABLE main.ch25_sandbox.orders_snapshot
  USING DELTA
  COMMENT 'Orders snapshot built from samples.tpch for UC drills.'
  AS
  SELECT
    o_orderkey       AS order_id,
    o_custkey        AS customer_id,
    o_orderdate      AS order_date,
    o_orderpriority  AS priority,
    o_totalprice     AS total_amount
  FROM samples.tpch.orders
  WHERE o_orderdate >= DATE'1998-01-01';

-- Step 3: create a view that masks the total amount below a threshold.
-- (A preview of the row-filter / column-mask mechanics in Chapter 26.)
CREATE OR REPLACE VIEW main.ch25_sandbox.orders_secure AS
  SELECT
    order_id, customer_id, order_date, priority,
    CASE WHEN is_account_group_member('pii_approved')
         THEN total_amount
         ELSE NULL
    END AS total_amount
  FROM main.ch25_sandbox.orders_snapshot;

-- Step 4: create a managed volume for auxiliary files.
CREATE VOLUME IF NOT EXISTS main.ch25_sandbox.artifacts
  COMMENT 'Chapter 25 volume drill, small text files.';

-- Step 5: tag the objects so governance queries can find them.
ALTER SCHEMA main.ch25_sandbox         SET TAGS ('owner'='ch25_lab', 'environment'='dev');
ALTER TABLE main.ch25_sandbox.orders_snapshot SET TAGS ('team'='retail', 'pii_level'='low');
ALTER VOLUME main.ch25_sandbox.artifacts     SET TAGS ('purpose'='learning');

-- Step 6: verify everything UC sees.
SHOW TABLES IN main.ch25_sandbox;
SHOW VOLUMES IN main.ch25_sandbox;
DESCRIBE EXTENDED main.ch25_sandbox.orders_snapshot;
SELECT 'schema' AS object_type, schema_name AS object_name, tag_name, tag_value
  FROM main.information_schema.schema_tags
 WHERE catalog_name = 'main' AND schema_name = 'ch25_sandbox'
UNION ALL
SELECT 'table', table_name, tag_name, tag_value
  FROM main.information_schema.table_tags
 WHERE catalog_name = 'main' AND schema_name = 'ch25_sandbox'
UNION ALL
SELECT 'volume', volume_name, tag_name, tag_value
  FROM main.information_schema.volume_tags
 WHERE catalog_name = 'main' AND schema_name = 'ch25_sandbox';
