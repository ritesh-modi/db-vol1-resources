-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 26, Listing 26.3 - Mask that redacts the email column unless the caller is in the support-ops group.
--
  

-- Mask that redacts the email column unless the caller is in the support-ops group.
CREATE OR REPLACE FUNCTION main.retail.email_mask(email_in STRING)
RETURN
  CASE
    WHEN is_account_group_member('retail_support_ops') THEN email_in
    WHEN is_account_group_member('retail_analysts')    THEN regexp_replace(email_in,
                                                         '(^.).+(@.+$)', '$1****$2')
    ELSE '[REDACTED]'
  END;

-- Attach the mask to the email column of the customers table.
ALTER TABLE main.retail.customers
  ALTER COLUMN email SET MASK main.retail.email_mask;

-- Query behavior:
--   support-ops member:  SELECT email FROM main.retail.customers
--                        → alice@retailco.com
--   analyst member:      SELECT email FROM main.retail.customers
--                        → a****@retailco.com
--   neither:             SELECT email FROM main.retail.customers
--                        → [REDACTED]
