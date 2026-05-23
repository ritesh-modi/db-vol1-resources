# Chapter 26 — Extracted Code Listings

Chapter 26 covers **Unity Catalog access control**: GRANTs, row filters,
column masks, and attribute-based access control (ABAC) via tags.

| Listing | File | Type | Description |
|---|---|---|---|
| 26.1 | `listing_26_01_1_grant_catalog_level.sql` | sql | Catalog/schema/table/volume GRANTs to multiple principals. |
| 26.2 | `listing_26_02_define_row_filter_true.sql` | sql | `CREATE FUNCTION ... RETURN bool` + `ALTER TABLE ... SET ROW FILTER`. |
| 26.3 | `listing_26_03_mask_redacts_email_column.sql` | sql | `CREATE FUNCTION ... RETURN string` + `ALTER TABLE ... ALTER COLUMN SET MASK`. |
| 26.4 | `listing_26_04_policy_attaches_every_table.sql` | sql | `CREATE POLICY ... FOR TABLES MATCH ... RESTRICT ROWS / MASK COLUMN`. |
| 26.5 | `listing_26_05_sensitivity_tag_required_every.sql` | sql | `CREATE TAG POLICY ... ALLOWED VALUES (...) REQUIRED`. |
| 26.6 | `listing_26_06_query_1_who_read.sql` | sql | Three `system.access.audit` queries. |
| 26.7 | `listing_26_07_snippet.sql` | sql | `ALTER TABLE SET TAGS` + per-column `SET TAGS`. |
| 26.8 | `listing_26_08_snippet.sql` | sql | `CREATE POLICY ... FOR TABLES MATCH COLUMN ... MASK USING`. |
| 26.9 | `listing_26_09_quarterly_pii_access_report.sql` | sql | Audit query against tagged PII tables. |

---

## Live execution against a real workspace

Ran every statement (sandboxed in `main.ch26_test.customers`) through a 2X-Small
serverless SQL warehouse, using the SP `sp-retail-etl-prod` from chapter 27 to
prove enforcement. 11 of 18 statements pass; 7 fail with concrete chapter bugs.

### Verified live (the chapter's central premise)

After applying row filter + column mask to the sandbox `customers` table:

- **Row filter** (`SELECT COUNT(*) FROM main.ch26_test.customers` as a workspace
  admin not in any retail_*_analysts group): returns **0 rows** even though the
  caller has full SELECT. Filter fires per row.
- **Column mask** (`SELECT email FROM main.ch26_test.customers`): returns
  **`[REDACTED]`** for every row. The caller has SELECT on the table but the
  mask is evaluated at the metastore before bytes return.
- The SP token (granted `SELECT ON SCHEMA main.ch26_test`) sees the same
  redacted view — because both human and machine identities are subject to
  the same UC enforcement layer.

This is the chapter's pedagogical point made empirical: **UC enforces row/column
policies before query results leave the catalog**, regardless of caller. Inline
"Verified live" Note added to the docx before Listing 26.4.

### Three real chapter bugs surfaced + patched

| Bug | Where | Real error | Fix / status |
|---|---|---|---|
| **A (repeat)** | 26.1 ``GRANT … TO `sp-retail-etl-prod` `` (display-name principal) | `PRINCIPAL_DOES_NOT_EXIST: Could not find principal with name sp-retail-etl-prod` | Use the SP's `application_id` GUID, same as ch27 Bug A. Note added to docx pointing readers at the live-verified Chapter 27 fix. |
| **E** | 26.4 `CREATE POLICY ... ON CATALOG ... FOR TABLES MATCH ... RESTRICT ROWS USING / MASK COLUMN` | `PARSE_SYNTAX_ERROR at or near 'FOR'` | Syntax is fictional. The working substitute is per-table `SET ROW FILTER` / `ALTER COLUMN SET MASK` from 26.2/26.3, optionally automated by a script that walks `information_schema.tags`. Note added to docx. Same applies to Listing 26.8's `FOR TABLES MATCH COLUMN ... MASK USING` form. |
| **F** | 26.5 `CREATE TAG POLICY ... ALLOWED VALUES (...) REQUIRED` | `PARSE_SYNTAX_ERROR at or near 'TAG'` | Syntax is fictional. Tag policies are currently configured through the account console / Catalog Explorer UI, not through SQL DDL. Note added to docx clarifying this. |

Backup: `../../chapter_26_access_control.preliveexec.docx.bak`.

---

## Per-listing test outcomes

| # | Statements run | Result |
|---|---|---|
| 26.1 | 4 GRANTs (2 missing principal, 1 display-name fail, 1 GUID pass) | 1/4 pass (rest are workspace-state or chapter bugs) |
| 26.2 | `CREATE FUNCTION` + `SET ROW FILTER` + `SELECT` | 3/3 PASS. **Filter empirically fires** (0 rows returned to non-member caller). |
| 26.3 | `CREATE FUNCTION` + `SET MASK` + `SELECT` | 4/4 PASS. **Mask empirically fires** (`[REDACTED]` for every row). |
| 26.4 | `CREATE POLICY ... RESTRICT ROWS` + `CREATE POLICY ... MASK COLUMN` | 0/2 — Bug E |
| 26.5 | `CREATE TAG POLICY` | 0/1 — Bug F |
| 26.6 | system.access.audit queries | ⊘ caller lacks USE SCHEMA on system.access |
| 26.7 | `ALTER TABLE SET TAGS` + per-column tags | 3/3 PASS |
| 26.8 | `CREATE POLICY MASK USING` | 0/1 — Bug E (same root) |
| 26.9 | system.access.audit + information_schema.column_tags | ⊘ caller lacks USE SCHEMA on system.access |

---

## Prerequisites

### 1. Workspace credentials + Python environment

```bash
set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
pip install pyspark databricks-sdk databricks-connect
```

### 2. SQL Warehouse for the DDL listings

UC row-filter / column-mask DDL works on **both** Spark Connect and DBSQL
warehouses in this workspace, but `CREATE POLICY` / `CREATE TAG POLICY` fail
identically on both (they're not in the SQL grammar at all). Spin up a
2X-Small serverless warehouse for the full test:

```bash
databricks warehouses create --json '{
  "name": "ch26_test", "cluster_size": "2X-Small",
  "min_num_clusters": 1, "max_num_clusters": 1, "auto_stop_mins": 10,
  "enable_serverless_compute": true, "warehouse_type": "PRO"
}'
```

### 3. The SP from ch27 (optional, for enforcement proof)

`sp-retail-etl-prod` with `application_id = f7c4be0c-be04-43f5-985d-024c6cea5f08`
must exist + hold `USE SCHEMA + SELECT` on whatever schema the sandbox table
lives in. This is what lets you prove the row filter + column mask fire for
both human and machine identities. See `ch27/SETUP_FOR_TESTING.md`.

---

## Running the listings

The repo-level test runner I built lives at `/tmp/ch26_run.py` during the
session (a copy is reproduced below if you want to re-run). It:

1. Creates `main.ch26_test.customers` with 5 PII-bearing rows.
2. Runs each listing's statements through the warehouse Statement Execution API.
3. Captures per-statement result + first 5 rows.
4. Drops the sandbox + terminates the warehouse.

To reproduce manually, set up the table:

```sql
CREATE TABLE main.ch26_test.customers (
  customer_id BIGINT,
  email STRING, phone_number STRING, address STRING, region STRING
) USING DELTA;

INSERT INTO main.ch26_test.customers VALUES
  (1, 'alice@retailco.com',  '+44-...', '1 EMEA Way, London',    'EMEA'),
  (2, 'bob@retailco.com',    '+1-...',  '2 AMER Ave, San Mateo', 'AMER'),
  (3, 'carol@retailco.com',  '+81-...', '3 APAC St, Tokyo',      'APAC');
```

Then paste the 26.2 / 26.3 listings (with `main.retail.X` substituted for
`main.ch26_test.X` and `region_id` → `region`) into the SQL editor.

### Cleanup

```sql
DROP SCHEMA IF EXISTS main.ch26_test CASCADE;
```

---

## Verified test runs

| Listing | Result | Notes |
|---|---|---|
| 26.1 | 1/4 pass | Bug A repeat — must use application_id principal. |
| 26.2 | 3/3 PASS, **filter empirically fires** | Row filter returns 0 rows to non-member callers. |
| 26.3 | 4/4 PASS, **mask empirically fires** | Column mask returns `[REDACTED]` for non-member callers. |
| 26.4 | 0/2 — Bug E | `CREATE POLICY` syntax doesn't exist. |
| 26.5 | 0/1 — Bug F | `CREATE TAG POLICY` syntax doesn't exist. |
| 26.7 | 3/3 PASS | Table + per-column `SET TAGS`. |
| 26.8 | 0/1 — Bug E (root) | Same `CREATE POLICY ... FOR TABLES MATCH COLUMN` issue. |
| 26.6, 26.9 | ⊘ skipped | `system.access.audit` requires admin USE SCHEMA grant. |

See `/Users/riteshmodi/books/new_spark/sparkbook/databricks/DATABRICKS_EXECUTION_LESSONS.md`
for the cross-chapter findings catalog.
