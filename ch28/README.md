# Chapter 28 — Extracted Code Listings

| Listing | File | Type | Description |
|---|---|---|---|
| 28.1 | `listing_28_01_pattern_1_create_table.sql` | sql | CREATE TABLE (Delta), CTAS from `samples.tpch`, CTL clone of a schema. |
| 28.2 | `listing_28_02_create_uc_managed_iceberg.sql` | sql | CREATE TABLE USING ICEBERG, INSERT, SELECT, DESCRIBE EXTENDED, DESCRIBE HISTORY. |
| 28.3 | `listing_28_03_create_table_uniform_enabled.sql` | sql | UniForm: CREATE Delta with `enableIcebergCompatV2`, then ALTER an existing Delta to UniForm. |
| 28.4 | `listing_28_04_trino_catalog_definition_etc.txt` | reference | Trino `etc/catalog/uc.properties` config — not directly executable. |
| 28.5 | `listing_28_05_trino_uc_iceberg_tables.sql` | sql (Trino) | SELECT against `uc.main.retail.orders_ice` — runs in Trino, not Databricks. |
| 28.6 | `listing_28_06_create_table_uses_every.sql` | sql | Iceberg v3 features: VARIANT, row lineage, deletion vectors v2. |
| 28.7 | `listing_28_07_create_certified_monthly_revenue.sql` | sql | CREATE METRIC VIEW for monthly revenue. |
| 28.8 | `listing_28_08_snippet.sql` | sql | Bronze tier: CREATE Delta + INSERT from `samples.tpch.orders`. |
| 28.9 | `listing_28_09_snippet.sql` | sql | Silver tier: CREATE Delta + MERGE from bronze. |
| 28.10 | `listing_28_10_metric_1_total_revenue.sql` | sql | Three METRIC VIEWs: revenue, active_customers, churn_rate. |
| 28.11 | `listing_28_11_dashboard_widget_genie_space.sql` | sql | Dashboard-style query + `system.access.column_lineage` lookup. |
| 28.12 | `listing_28_12_exchange_sp_client_secret.py` | python | SP → Entra OAuth → DuckDB Iceberg REST against UC. |
| 28.13 | `listing_28_13_query_alice_types.sql` | sql | Simple SELECT against `main.retail_gold.total_revenue`. |

Test runner (added during validation):

| Helper | Notes |
|---|---|
| `_test_all.py` | Reads every SQL listing, remaps `main.retail*` → `main.ch28_test*` sandbox, executes statement-by-statement via Databricks Connect, reports pass/fail. Skips 28.4 / 28.5 / 28.12. |

`_runtime.py` provides local fallbacks for `spark` and `dlt`. `_setup_chapter.py`
creates the base `main.retail_bronze` schema.

---

## Per-listing testability matrix

| # | Tested? | Result | Notes |
|---|---|---|---|
| 28.1 | ✓ | 3/3 PASS | All three CREATE patterns work. |
| 28.2 | ✓ | 5/5 PASS | UC-managed Iceberg + INSERT + SELECT + DESCRIBE EXTENDED + DESCRIBE HISTORY all work end-to-end. |
| 28.3 | ⚠ | 2/3 — ALTER fails | CREATE + INSERT work. ALTER fails on Delta tables that have `delta.enableDeletionVectors=true` (the default for new tables in 2026). UniForm + DV are mutually exclusive. The chapter docx has been patched with a Note explaining this. |
| 28.4 | ⊘ skipped | — | Trino config file, not executable. |
| 28.5 | ⊘ skipped | — | Runs in Trino, not Databricks. |
| 28.6 | ✓ | 3/3 PASS after patches | CREATE TABLE works as-is. **Two real bugs patched in the `.sql` during a later DBSQL-warehouse drift pass** (the prior session had only patched the docx): (a) `WHERE payload:priority = 'urgent'` → `WHERE cast(payload:priority AS STRING) = 'urgent'` (VARIANT `=` not supported). (b) `SELECT _iceberg_row_id` → `SELECT _metadata.row_id AS row_id` (`_iceberg_row_id` column does not exist; the lineage id surfaces via `_metadata.row_id`). After patches: both queries return real rows against a seeded VARIANT payload. |
| 28.7 | ⚠ | bug fixed + platform limit | Listing had 4-part UC names `main.retail.gold.monthly_revenue` and `main.retail.silver.orders_clean` — UC namespaces are 3-part. **Now patched in the `.sql`** (prior session had only patched the docx) to `main.retail_gold.monthly_revenue` / `main.retail_silver.orders_clean`. Even with the fix, `CREATE METRIC VIEW` itself is parser-gated on Spark Connect — run via a DBSQL SQL Warehouse. |
| 28.8 | ✓ | 2/2 PASS | Bronze tier writes work as-is. |
| 28.9 | ✓ | 2/2 PASS | MERGE INTO works as-is. |
| 28.10 | ⊘ platform limit | — | Three CREATE METRIC VIEW statements. Fails via Spark Connect (PARSE_SYNTAX_ERROR at `METRIC`). Run via a SQL Warehouse instead. |
| 28.11 | ⊘ cascade + permission | — | Statement 1 depends on 28.10's metric views. Statement 2 reads `system.access.column_lineage` — default workspace denies USE SCHEMA on system.access. |
| 28.12 | ⊘ skipped | — | Needs SP client secret + DuckDB Iceberg extension + UC Iceberg REST. |
| 28.13 | ⊘ cascade | — | Depends on 28.10. Run after the metric view exists. |

---

## Prerequisites

### 1. Databricks workspace credentials

```bash
export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
export DATABRICKS_TOKEN=dapi...
```

Or load from `.env`:

```bash
set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
```

### 2. Python environment

```bash
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
pip install pyspark databricks-sdk databricks-connect
```

### 3. Workspace state

The test runner creates four sandbox schemas (`main.ch28_test`, `main.ch28_test_bronze`,
`main.ch28_test_silver`, `main.ch28_test_gold`) on each run and drops them at the
end. No prior setup is needed beyond a working `main` catalog. `samples.tpch.orders`
must be reachable (always available on every workspace).

---

## Running the listings

### All Databricks-runnable listings in one shot

```bash
cd /Users/riteshmodi/books/new_spark/sparkbook/databricks/v3/code/ch28
python _test_all.py
```

The runner remaps `main.retail.*` references to `main.ch28_test.*` so it does
not interfere with chapter 25/27 state already on the workspace.

### Cleanup

```python
from _runtime import spark
for s in ("main.ch28_test", "main.ch28_test_bronze",
          "main.ch28_test_silver", "main.ch28_test_gold"):
    spark.sql(f"DROP SCHEMA IF EXISTS {s} CASCADE")
```

### Running METRIC VIEW listings (28.7, 28.10)

These require a SQL Warehouse. Three options:

1. Open `listing_28_10_metric_1_total_revenue.sql` in the workspace's
   **SQL editor** with a warehouse attached.
2. `databricks-sql-cli`: `pip install databricks-sql-cli` then
   `dbsqlcli --hostname $DATABRICKS_HOST --http-path /sql/1.0/warehouses/<id> ...`.
3. The **Statement Execution API**: `POST /api/2.0/sql/statements` with
   `warehouse_id` + the SQL body.

This workspace currently has no warehouses; provision one before running.

---

## Verified test runs

| Listing | Result | Compute | Notes |
|---|---|---|---|
| 28.1 | 3/3 PASS | Databricks Connect / serverless | — |
| 28.2 | 5/5 PASS | Databricks Connect / serverless | UC-managed Iceberg works on serverless. |
| 28.3 | 2/3 PASS, 1 ALTER fails on DV-enabled source | Databricks Connect / serverless | Caveat documented in chapter docx. |
| 28.6 | 1/3 PASS, 2 real chapter bugs | Databricks Connect / serverless | Variant equality + `_iceberg_row_id` fixed in chapter docx. |
| 28.8 | 2/2 PASS | Databricks Connect / serverless | — |
| 28.9 | 2/2 PASS | Databricks Connect / serverless | — |

See `/Users/riteshmodi/books/new_spark/sparkbook/databricks/DATABRICKS_EXECUTION_LESSONS.md`
for the cross-chapter findings catalog, including the UC-incompatible-API
section that grew from this test pass.
