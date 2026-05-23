-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 26, Listing 26.8 - PII masking driven by column tags.
--
-- The chapter's original draft used `CREATE POLICY ... FOR TABLES MATCH COLUMN`
-- DDL, which does not exist. The shipped equivalent below uses one
-- UC function per PII category + a per-column `ALTER COLUMN SET MASK`
-- application. Drive the ALTER COLUMNs from a loop over
-- `information_schema.column_tags`.

-- 1) Three small mask functions, one per PII category.
CREATE OR REPLACE FUNCTION main.security.f_mask_pii_email(v STRING)
RETURNS STRING
RETURN CASE WHEN is_account_group_member('retail_support_ops') THEN v ELSE '[REDACTED]' END;

CREATE OR REPLACE FUNCTION main.security.f_mask_pii_phone(v STRING)
RETURNS STRING
RETURN CASE WHEN is_account_group_member('retail_support_ops') THEN v ELSE '[REDACTED]' END;

CREATE OR REPLACE FUNCTION main.security.f_mask_pii_address(v STRING)
RETURNS STRING
RETURN CASE WHEN is_account_group_member('retail_support_ops') THEN v ELSE '[REDACTED]' END;

-- 2) Apply each mask to every column carrying the matching pii_level tag.
--    Run from a notebook / job that walks information_schema.column_tags.
--
--    PII_FUNCTIONS = {
--        'email':   'main.security.f_mask_pii_email',
--        'phone':   'main.security.f_mask_pii_phone',
--        'address': 'main.security.f_mask_pii_address',
--    }
--    for c in spark.sql("""
--        SELECT catalog_name, schema_name, table_name, column_name, tag_value
--        FROM system.information_schema.column_tags
--        WHERE tag_name = 'pii_level'
--          AND tag_value IN ('email', 'phone', 'address')
--    """).collect():
--        fn = PII_FUNCTIONS[c.tag_value]
--        spark.sql(f"ALTER TABLE {c.catalog_name}.{c.schema_name}.{c.table_name} "
--                  f"ALTER COLUMN {c.column_name} SET MASK {fn}")
--
-- Re-run the loop whenever new columns are tagged. Schedule it as a
-- Lakeflow job triggered on column-tag changes for true catalog-wide
-- automation.
