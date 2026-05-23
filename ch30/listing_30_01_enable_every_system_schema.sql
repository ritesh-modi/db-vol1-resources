-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.1 - Enable every system schema a production account cares about.
--
  

-- Enable every system schema a production account cares about.
-- Run as account admin, once per metastore.
SYSTEM SCHEMA ENABLE access;
SYSTEM SCHEMA ENABLE billing;
SYSTEM SCHEMA ENABLE compute;
SYSTEM SCHEMA ENABLE query;
SYSTEM SCHEMA ENABLE lakeflow;
SYSTEM SCHEMA ENABLE predictive_optimization;

-- Verify what is enabled and what is still dormant.
SELECT * FROM system.information_schema.schemata
WHERE  catalog_name = 'system';

-- Grant SELECT on the observability tables to the platform-ops group only.
-- Audit and billing data carry enough sensitivity that broad SELECT is unsafe.
GRANT USE CATALOG ON CATALOG system TO platform_ops;
GRANT USE SCHEMA  ON SCHEMA system.billing TO platform_ops;
GRANT USE SCHEMA  ON SCHEMA system.query   TO platform_ops;
GRANT USE SCHEMA  ON SCHEMA system.compute TO platform_ops;
GRANT SELECT      ON TABLE  system.billing.usage          TO platform_ops;
GRANT SELECT      ON TABLE  system.query.history          TO platform_ops;
GRANT SELECT      ON TABLE  system.compute.warehouse_events TO platform_ops;

-- Audit is stricter: grant to security-ops only, because it carries statement text.
GRANT USE SCHEMA ON SCHEMA system.access        TO security_ops;
GRANT SELECT     ON TABLE  system.access.audit  TO security_ops;
