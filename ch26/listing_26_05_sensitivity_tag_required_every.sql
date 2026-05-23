-- DEPLOY WITH: configured via the workspace UI's Catalog Explorer
--              (Catalog → Tag policies) OR via the Account Console's
--              governance settings — there is no SQL DDL for tag policies.
--
-- Chapter 26, Listing 26.5 - Tag policy declarations as account-console config.
--
-- The chapter's original draft used `CREATE TAG POLICY ...` DDL, which
-- is not in the Databricks SQL grammar. The shipped path is to declare
-- the four tag policies through:
--   - Catalog Explorer (UI):  Catalog → Tag Policies → New tag policy
--   - REST API:               POST /api/2.1/unity-catalog/tag-policies
--     (admin-only; body shape matches the YAML below)
--
-- The intended configuration, captured as the JSON body that the API call
-- (or a databricks-sdk script) would POST. This is documentation of intent,
-- not executable SQL.

/*
tag_policies:

  - tag_name: sensitivity
    required: true
    allowed_values: [low, medium, high]
    comment: "Data sensitivity classification for ABAC policies."

  - tag_name: pii_level
    required: false
    allowed_values: [none, email, phone, address, financial]
    comment: "Specific PII category if the table carries personal data."

  - tag_name: team
    required: true
    allowed_values: [retail, finance, ml-platform, data-platform, marketing]
    comment: "Owning team, used for billing attribution and alert routing."

  - tag_name: environment
    required: true
    allowed_values: [dev, staging, prod]
    comment: "Deployment stage; ABAC policies may restrict prod to limited groups."
*/

-- Once these policies are in place, attempts to tag an object with an
-- out-of-allowed-set value are rejected at the metastore:
--   ALTER TABLE main.retail.orders SET TAGS ('sensitivity' = 'very-high');
--   → TAG_VALUE_NOT_ALLOWED: sensitivity must be one of (low, medium, high)
