-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 27, Listing 27.5 - Create a UC Connection to an Azure PostgreSQL database.
--
  

-- Create a UC Connection to an Azure PostgreSQL database.
CREATE CONNECTION retail_ops_pg
  TYPE POSTGRESQL
  OPTIONS (
    host     'retail-ops.postgres.database.azure.com',
    port     '5432',
    user     'readonly_svc',
    password secret('prod-sp', 'retail-ops-pg-password'),
    sslmode  'require'
  )
  COMMENT 'Read-only replica of the retail operational database.';

-- Grant EXECUTE on the connection to the team that needs federated access.
GRANT USE CONNECTION ON CONNECTION retail_ops_pg TO retail_analysts;

-- From now on, any query can reference the Postgres tables as three-level names.
-- The password never appears in user code.
SELECT order_id, customer_id, last_updated
FROM   retail_ops_pg.public.orders
WHERE  order_date >= CURRENT_DATE - INTERVAL 7 DAYS;
