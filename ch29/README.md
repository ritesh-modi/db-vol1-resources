# Chapter 29 — Extracted Code Listings

| Listing | File | Type | Description |
|---|---|---|---|
| 29.1 | `listing_29_01_snippet.sql` | sql | CREATE TABLE with `CLUSTER BY (customer_id, order_date)`, INSERT from samples, OPTIMIZE. |
| 29.2 | `listing_29_02_step_1_drop_old.sql` | sql | ALTER TABLE CLUSTER BY on an existing legacy table; OPTIMIZE; OPTIMIZE FULL. |
| 29.3 | `listing_29_03_fresh_table_automatic_clustering.sql` | sql | Fresh table with `CLUSTER BY AUTO`; convert an explicitly-clustered table to AUTO; DESCRIBE DETAIL. |
| 29.4 | `listing_29_04_query_1_what_po.sql` | sql | Three diagnostic queries against `system.predictive_optimization.*` and `system.billing.usage`. |
| 29.5 | `listing_29_05_enable_catalog_level_every.sql` | sql | Catalog-level / schema-level / per-table PO toggles; per-table inspection. |
| 29.6 | `listing_29_06_baseline_query_run_twice.sql` | sql | Baseline customer-spend query + DESCRIBE DETAIL to capture before-state. |
| 29.7 | `listing_29_07_snippet.sql` | sql | Switch an existing table to Liquid clustering + enable PO + verify with DESCRIBE DETAIL. |
| 29.8 | `listing_29_08_time_full_rewrite_skip.sql` | sql | One-time `OPTIMIZE ... FULL` rewrite + check numFiles/sizeInBytes. |
| 29.9 | `listing_29_09_rerun_baseline_query.sql` | sql | Rerun the baseline query post-migration to compare wall-clock time. |
| 29.10 | `listing_29_10_verify_po_active_against.sql` | sql | Query `system.predictive_optimization.operations` for the migrated table. |
| 29.11 | `listing_29_11_diagnostic_po_not_running.sql` | sql | Four-query diagnostic: DESCRIBE DETAIL/EXTENDED + system.predictive_optimization + system.query.history. |
| 29.12 | `listing_29_12_diagnostic_clustering_key_recommendation.sql` | sql | Three-step diagnostic for misjudged auto recommendations + manual override. |

Test runner (added during validation):

| Helper | Notes |
|---|---|
| `_test_all.py` | Reads every listing, remaps `main.retail*` → `main.ch29_test*`, substitutes the fictional `samples.tpch.orders_normalized` with a CTE over `samples.tpch.orders`, skips system-table statements that need privileges this workspace doesn't grant. |

`_runtime.py` provides local fallbacks for `spark` and `dlt`. `_setup_chapter.py`
creates the base `main.retail` schema.

---

## Two real chapter bugs found and fixed in `chapter_29_clustering_po.docx`

1. **`ALTER TABLE … SET CLUSTER BY AUTO`** — wrong syntax. Databricks SQL rejects
   it with `PARSE_SYNTAX_ERROR: Syntax error at or near 'CLUSTER'`. The
   correct form is **`ALTER TABLE … CLUSTER BY AUTO`** (no `SET`). Fixed in
   Listing 29.3, the prose around it, and the Try-It-Yourself exercise.

2. **`SET TBLPROPERTIES ('delta.predictiveOptimization' = 'true'/'false')`** —
   not a valid table property. Databricks rejects it with
   `DELTA_UNKNOWN_CONFIGURATION: Unknown configuration was specified:
   delta.predictiveOptimization`. The correct DDL is dedicated keywords:

   ```sql
   ALTER TABLE t ENABLE  PREDICTIVE OPTIMIZATION;   -- force on for this table
   ALTER TABLE t DISABLE PREDICTIVE OPTIMIZATION;   -- force off for this table
   ALTER TABLE t INHERIT PREDICTIVE OPTIMIZATION;   -- fall back to catalog/schema setting
   ```

   Fixed in Listings 29.5 (opt-out line) and 29.7 (opt-in line) and the surrounding prose.

---

## Per-listing testability matrix

| # | Tested? | Result | Notes |
|---|---|---|---|
| 29.1 | ✓ | 3/3 PASS | After substituting the fictional `samples.tpch.orders_normalized` (does not exist on this workspace) with a CTE over `samples.tpch.orders`. |
| 29.2 | ✓ | 3/3 PASS | ALTER + OPTIMIZE + OPTIMIZE FULL all work. |
| 29.3 | ⚠ | 2/3 — **bug fixed** | `SET CLUSTER BY AUTO` syntax error (see above). CREATE works; DESCRIBE works. |
| 29.4 | ⊘ | 3/3 skipped | All three queries hit `system.predictive_optimization.*` (not provisioned on this workspace) or `system.billing.usage` (no USE SCHEMA). |
| 29.5 | ⊘ + ⚠ | 1 pass, 1 fail, 3 skip | CATALOG/SCHEMA-level DDL needs metastore admin (skipped). The `delta.predictiveOptimization` property bug surfaced here too — fixed in docx. DESCRIBE DETAIL works. |
| 29.6 | ✓ | 2/2 PASS | Baseline query + DESCRIBE DETAIL. |
| 29.7 | ⚠ | 2/3 — **bug fixed** | `SET TBLPROPERTIES('delta.predictiveOptimization'...)` rejected. Other two statements (ALTER CLUSTER BY, DESCRIBE DETAIL) work. |
| 29.8 | ✓ | 2/2 PASS | OPTIMIZE FULL + DESCRIBE DETAIL. |
| 29.9 | ✓ | 1/1 PASS | Rerun of baseline. |
| 29.10 | ⊘ | 1/1 skip | system.predictive_optimization.operations not provisioned. |
| 29.11 | ⊘ + ✓ | 2 pass, 2 skip | DESCRIBE DETAIL/EXTENDED pass; system.predictive_optimization + system.query.history skipped. |
| 29.12 | ⊘ + ✓ | 2 pass, 2 skip | The override `ALTER TABLE ... CLUSTER BY (cols)` works; the recommendations/query.history reads are skipped. |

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

The test runner creates `main.ch29_test` on each run and drops it at the end.
The base `main` catalog and `samples.tpch.orders` must be reachable (always on
default workspaces).

If you actually need the `system.predictive_optimization.*` tables, they must
be enabled by an account admin and you must hold `USE SCHEMA` on
`system.predictive_optimization`. Same applies to `system.query.history` and
`system.billing.usage`.

---

## Running the listings

### All Databricks-runnable listings in one shot

```bash
cd /Users/riteshmodi/books/new_spark/sparkbook/databricks/v3/code/ch29
python _test_all.py
```

### Cleanup

```python
from _runtime import spark
spark.sql("DROP SCHEMA IF EXISTS main.ch29_test CASCADE")
```

---

## Verified test runs

| Listing | Result | Compute | Notes |
|---|---|---|---|
| 29.1 | 3/3 PASS | Databricks Connect / serverless | After CTE substitution for `samples.tpch.orders_normalized`. |
| 29.2 | 3/3 PASS | Databricks Connect / serverless | |
| 29.3 | 2/3, 1 bug fixed | Databricks Connect / serverless | `SET CLUSTER BY AUTO` syntax bug fixed in chapter docx. |
| 29.6, 29.8, 29.9 | all PASS | Databricks Connect / serverless | |
| 29.7 | 2/3, 1 bug fixed | Databricks Connect / serverless | `delta.predictiveOptimization` TBLPROPERTIES bug fixed in chapter docx. |

See `/Users/riteshmodi/books/new_spark/sparkbook/databricks/DATABRICKS_EXECUTION_LESSONS.md`
for the cross-chapter findings catalog.
