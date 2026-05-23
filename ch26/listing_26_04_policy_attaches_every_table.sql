-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 26, Listing 26.4 - Catalog-wide row-filter + column-mask via UC functions.
--
-- The chapter's original draft used `CREATE POLICY ... FOR TABLES MATCH ...`
-- DDL. That syntax does not exist in Databricks SQL. The shipped equivalent
-- pattern below uses standard UC functions + per-table `SET ROW FILTER`
-- / `ALTER COLUMN SET MASK`. To get "policy-like" auto-application across
-- many tables, drive the ALTER TABLEs from a small loop over
-- `information_schema.table_tags` (shown below).
--
-- 1) The shared row-filter function: applied to every table whose
--    `sensitivity` tag is `'high'`.
CREATE OR REPLACE FUNCTION main.security.f_filter_sensitivity_high()
RETURNS BOOLEAN
RETURN is_account_group_member('security-ops');

-- 2) The shared column-mask function: applied to every email column on
--    tables whose `pii_level` tag is `'email'`.
CREATE OR REPLACE FUNCTION main.security.f_mask_email(email_col STRING)
RETURNS STRING
RETURN CASE
  WHEN is_account_group_member('retail_support_ops') THEN email_col
  ELSE '[REDACTED]'
END;

-- 3) Apply the filter to every table tagged sensitivity=high. Run this
--    block as a notebook / job that walks information_schema and emits
--    one ALTER TABLE per matching table.
--
--    for t in spark.sql("""
--        SELECT catalog_name, schema_name, table_name
--        FROM system.information_schema.table_tags
--        WHERE tag_name = 'sensitivity' AND tag_value = 'high'
--    """).collect():
--        spark.sql(f"ALTER TABLE {t.catalog_name}.{t.schema_name}.{t.table_name} "
--                  f"SET ROW FILTER main.security.f_filter_sensitivity_high()")
--
-- 4) Apply the column mask to every email column on tables tagged
--    pii_level=email. Drive it from the same information_schema walk:
--
--    for t in spark.sql("""
--        SELECT t.catalog_name, t.schema_name, t.table_name, c.column_name
--        FROM system.information_schema.table_tags t
--        JOIN system.information_schema.columns c
--          ON c.table_catalog = t.catalog_name
--         AND c.table_schema  = t.schema_name
--         AND c.table_name    = t.table_name
--        WHERE t.tag_name = 'pii_level' AND t.tag_value = 'email'
--          AND c.column_name = 'email'
--    """).collect():
--        spark.sql(f"ALTER TABLE {t.catalog_name}.{t.schema_name}.{t.table_name} "
--                  f"ALTER COLUMN {t.column_name} SET MASK main.security.f_mask_email")
--
-- 5) Applying the tags to a new table now triggers (via the same job
--    re-run, or a Lakeflow trigger on the tag-policy job) both rules.
ALTER TABLE main.finance.salaries
  SET TAGS ('sensitivity' = 'high', 'pii_level' = 'email');

-- After the job re-runs:
--   * main.finance.salaries is visible as rows only to security-ops members
--   * shows [REDACTED] in the email column for everyone except support-ops
-- Per-table GRANT remains the access-control unit for SELECT itself.
