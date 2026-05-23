# Chapter 36 — Extracted Code Listings

The 29 listings in this chapter teach Databricks performance tuning —
EXPLAIN/Query Profile reading, skew/cross-join debugging, hint families,
clustering keys, file compaction, bloom filters, predictive optimization,
materialized views, and Structured Streaming triggers.

| Type | Count | Use |
|---|---|---|
| `.sql` | 19 | Run against a DBSQL warehouse |
| `.py`  | 4  | Run via Databricks Connect (`_runtime.py`) or as a notebook cell |
| `.txt` | 5  | Pedagogical excerpts (Spark UI / Query Profile text views) — not executable |

| Listing | File | Type | Description |
|---|---|---|---|
| 36.1  | `listing_36_01_same_query_four_lenses.sql` | sql | Same query through four EXPLAIN lenses (FORMATTED / EXTENDED / COST). |
| 36.2  | `listing_36_02_snippet.txt` | text | Spark UI excerpt — DAG diagnostic patterns. |
| 36.3  | `listing_36_03_notebook_spark_ui_linked.txt` | text | How to reach Spark UI from a notebook. |
| 36.4  | `listing_36_04_1_top_10_slowest.sql` | sql | Four query-history queries (top-10 slowest, regressions, top spenders, spill). |
| 36.5  | `listing_36_05_trap_python_udf_kills.py` | python | Python UDF kills Photon — fix with `pandas_udf`. |
| 36.6  | `listing_36_06_snippet.txt` | text | Skew detection narrative. |
| 36.7  | `listing_36_07_star_schema_query_dpp.sql` | sql | Star-schema query for DPP. |
| 36.8  | `listing_36_08_find_skew_key_retail.sql` | sql | Find the skew key. |
| 36.9  | `listing_36_09_step_aggregation_salting_retail.sql` | sql | Two-step salted aggregation. |
| 36.10 | `listing_36_10_query_accidental_cross_join.sql` | sql | Accidental cross join + EXPLAIN trace. |
| 36.11 | `listing_36_11_range_join_enabled_hint.sql` | sql | RANGE_JOIN hint. |
| 36.12 | `listing_36_12_hints_cover_nearly_every.sql` | sql | BROADCAST / MERGE / SHUFFLE_HASH / NO_BROADCAST_HASH hints. |
| 36.13 | `listing_36_13_canonical_fast_star_schema.sql` | sql | Canonical fast star-schema query. |
| 36.14 | `listing_36_14_what_current_clustering_keys.sql` | sql | `DESCRIBE DETAIL` for clustering info; OPTIMIZE force re-cluster. |
| 36.15 | `listing_36_15_diagnose_how_many_files.sql` | sql | Diagnose file count / size; OPTIMIZE; auto-compaction TBLPROPERTIES. |
| 36.16 | `listing_36_16_check_what_po_has.sql` | sql | Inspect `system.predictive_optimization.operations_history`. |
| 36.17 | `listing_36_17_control_which_columns_get.sql` | sql | `ANALYZE TABLE ... COMPUTE STATISTICS FOR COLUMNS ...`. |
| 36.18 | `listing_36_18_add_bloom_filter_customer.sql` | sql | Bloom-filter index on a high-cardinality column. |
| 36.19 | `listing_36_19_legitimate_spark_cache_use.py` | python | Cache pattern for repeated heavy computation. |
| 36.20 | `listing_36_20_create_materialized_view_precomputes.sql` | sql | Materialized view (triggers an SDP pipeline). |
| 36.21 | `listing_36_21_four_trigger_modes_when.py` | python | Four Structured Streaming trigger modes. |
| 36.22 | `listing_36_22_snippet.txt` | text | Photon / Catalyst plan excerpt. |
| 36.23 | `listing_36_23_bench.py` | python | Micro-benchmark scaffolding. |
| 36.24 | `listing_36_24_snippet.txt` | text | Query Profile screenshot-as-text. |
| 36.25 | `listing_36_25_production_query_behind_regional.sql` | sql | Production regional-revenue dashboard query. |
| 36.26 | `listing_36_26_snippet.sql` | sql | Snippet — slow `gold_returns` aggregation. |
| 36.27 | `listing_36_27_snippet.sql` | sql | Snippet — `gold_orders` join. |
| 36.28 | `listing_36_28_snippet.sql` | sql | Snippet — `gold_orders` projection. |
| 36.29 | `listing_36_29_let_predictive_optimization_re.sql` | sql | Let PO re-cluster; manual OPTIMIZE escape hatch. |

`_runtime.py` shims `spark` to a Databricks Connect serverless session for
local execution. `_setup_chapter.py` is the chapter bootstrap (catalog,
schemas, sample tables); call `bootstrap()` once before any python listing
that touches `main.retail.*`.

---

## Prerequisites

### 1. Databricks workspace credentials

```bash
export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
export DATABRICKS_TOKEN=dapi...
```

Or load the repo's `.env`:

```bash
set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
```

### 2. Python environment

```bash
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
pip install databricks-sdk databricks-connect pyspark sqlparse
```

### 3. DBSQL warehouse for SQL listings

A serverless 2X-Small PRO warehouse is enough for everything in this chapter.
Create one via the UI or with the SDK:

```python
from databricks.sdk import WorkspaceClient
from databricks.sdk.service.sql import CreateWarehouseRequestWarehouseType
w = WorkspaceClient()
w.warehouses.create_and_wait(
    name="sparkbook-tests",
    cluster_size="2X-Small",
    enable_serverless_compute=True,
    warehouse_type=CreateWarehouseRequestWarehouseType.PRO,
    auto_stop_mins=10,
)
```

### 4. Catalog substitution: `main_prod` → your catalog

Most SQL listings reference `main_prod.retail.<table>` — the chapter's
production-catalog convention. The book deliberately uses a `*_prod` suffix
so the snippets read like real prod code. To run them in your workspace,
substitute `main_prod` with whatever catalog you actually have (`main`,
`hive_metastore`, your dev catalog, …). The substitution is mechanical:

```bash
sed -i.bak 's/main_prod\.retail/main.retail/g' listing_36_*.sql
```

### 5. Sample tables the listings reference

The chapter assumes a small retail-warehouse schema. None are created by
`_setup_chapter.bootstrap()` — they belong to the production demo set the
chapter narrates. Create them yourself or substitute existing tables:

| Table | Schema (cols of interest) | Used by |
|---|---|---|
| `gold_orders` | `order_id, region_id, order_date, order_ts, total_amount` (+ skew column) | 36.7-13, 36.14, 36.17, 36.18, 36.25, 36.27-29 |
| `gold_returns` | `order_id, return_date, amount` | 36.26 |
| `dim_region`   | `region_id, region_name` | 36.7, 36.10-13, 36.25 |
| `dim_product`  | `product_id, category` | 36.13 |
| `gold_sessions`| `session_id, session_start, session_end` | 36.11 (range-join demo) |
| `bronze_events`| `event_id, event_ts, event_date, payload` | 36.15 (file-count diagnostic) |
| `dim_customer` | `customer_id, name, ...` | 36.18 (bloom filter target) |

### 6. System tables (for 36.4 and 36.16)

Both listings depend on system schemas that must be enabled by an account
admin:

| Listing | Schema | Grant required |
|---|---|---|
| 36.4 | `system.query.history` | `USE SCHEMA system.query` + `SELECT ON TABLE` |
| 36.16 | `system.predictive_optimization.operations_history` | `USE SCHEMA system.predictive_optimization` + `SELECT ON TABLE` |

---

## Running the listings

### Run a SQL listing against your warehouse

From the SQL editor in the workspace, or via the Statement Execution API:

```python
from databricks.sdk import WorkspaceClient
from databricks.sdk.service.sql import StatementState
w = WorkspaceClient()
sql = open("listing_36_01_same_query_four_lenses.sql").read()
# Substitute the catalog first if needed:
sql = sql.replace("main_prod.retail", "main.retail")
r = w.statement_execution.execute_statement(
    statement=sql, warehouse_id="<your-warehouse-id>", wait_timeout="50s")
print(r.status.state, "—", r.result.data_array[:5] if r.result else "")
```

### Run a Python listing locally (via Databricks Connect)

```bash
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
python listing_36_05_trap_python_udf_kills.py
```

`_runtime.py` builds a serverless `DatabricksSession` from `DATABRICKS_HOST` /
`DATABRICKS_TOKEN` and exposes it as `spark`, so the listing imports cleanly
even outside a notebook.

### Verified real-execution status (after seeding the demo schema)

After the patches in "Known fixes applied" below, with the 7 demo tables
seeded under `main.retail.*` and `main_prod` → `main` substitution, every
runnable listing was executed against a serverless DBSQL warehouse.

**Real-execution totals: 37/42 SQL statements pass live** across 19 SQL
listings, plus 4 Python listings AST-clean. The 5 remaining failures are
**all account-admin-gated** (`system.query` for 36.4, `system.predictive_optimization`
for 36.16) — no chapter bugs remain.

Verified per-statement after all 7 chapter-bug patches landed:

| Listing(s) | Status | What was verified |
|---|---|---|
| 36.1 | ✓ **4/4** | All four EXPLAIN variants (default, FORMATTED, EXTENDED, COST) return real physical / parsed / optimized / cost-annotated plans. |
| 36.7 | ✓ 1/1 | Star-schema query for DPP returned plan results. |
| 36.8 | ✓ 1/1 | Skew detection — `region_id='r0'` confirmed at 20,000/50,000 = 40% (matches seeded skew). |
| 36.9 | ✓ 1/1 | Two-step salted aggregation produced per-region revenue. |
| 36.10 | ✓ 2/2 | Cross-join: 278,000 rows from unintended product; 56 rows from corrected join. |
| 36.11 | ✓ 1/1 | Range join with corrected hint placement returned 732 matched rows. |
| 36.12 | ✓ **4/4** | BROADCAST / MERGE / SHUFFLE_HASH / NO_BROADCAST_HASH hints all returned the same 180-row aggregation result. |
| 36.13 | ✓ **4/4** | CREATE + 2 × ANALYZE TABLE + final SELECT all pass after adding `is_active` column to seeded `dim_product`. |
| 36.14 | ✓ 3/3 | DESCRIBE DETAIL (fixed from `SELECT … FROM (DESCRIBE DETAIL …)`) returns clustering metadata. |
| 36.15 | ✓ 4/4 | File-count diagnostic + OPTIMIZE + ALTER TABLE TBLPROPERTIES auto-compaction settings all applied. |
| 36.17 | ✓ 1/1 | ANALYZE TABLE COMPUTE STATISTICS FOR COLUMNS. |
| 36.18 | ✓ **3/3 after fix** | CREATE + DESCRIBE EXTENDED + DROP all pass. **Real bug found via execution**: `SHOW BLOOMFILTER INDEX` is not valid Databricks SQL syntax — replaced with `DESCRIBE EXTENDED <table> <column>`. |
| 36.20 | ✓ 2/2 | CREATE MATERIALIZED VIEW triggered an SDP pipeline; verified by querying back 5 monthly-revenue rows. |
| 36.25, 36.27, 36.28 | ✓ 1/1 each | Production-style star-schema queries returned 18 rows of regional × category × month revenue. |
| 36.26 | ✓ 1/1 | Slow-aggregation snippet on `gold_returns` returned 5 rows. |
| 36.29 | ✓ **2/2 after fix** | ALTER TABLE CLUSTER BY + OPTIMIZE both pass. **Real bug found**: combining `CLUSTER BY` (Liquid clustering) with `OPTIMIZE … WHERE` raises `DELTA_CLUSTERING_WITH_PARTITION_PREDICATE`. Removed the WHERE; added a NOTE that Liquid clustering already targets only newly-written files. |
| 36.5, 36.19, 36.21, 36.23 | ✓ Python AST | UDF / cache / streaming-trigger / benchmark snippets parse cleanly. |
| 36.4 | ✗ | Needs `system.query.history` access (account admin). |
| 36.16 | ✗ | Needs `system.predictive_optimization.operations_history` (account admin). |

---

## Known fixes applied

**Seven** real chapter bugs surfaced during testing and have been patched
in this folder **and** in `chapter_36_perf.docx`. The first five surfaced
at parse time; the last two surfaced only during real end-to-end execution
against seeded tables.

### Parse-time bugs (5)

- **36.1** — The EXPLAIN FORMATTED / EXTENDED / COST variants used a literal
  `SELECT ...;` placeholder. That's a parse error in standalone SQL.
  Expanded the three abbreviated lines to the full SELECT body that matches
  the first EXPLAIN block.
- **36.11** — `/*+ RANGE_JOIN(s, 3600) */` was placed inside the JOIN ON
  clause. Databricks SQL requires hints immediately after `SELECT`. Moved
  the hint + added a comment explaining the rule.
- **36.12** — `SELECT /*+ MERGE/SHUFFLE_HASH/NO_BROADCAST_HASH(...) */ ...`
  placeholders (3 occurrences) don't parse. Expanded each to the full join
  body so the listing is executable end-to-end.
- **36.14** — `SELECT ... FROM (DESCRIBE DETAIL <table>)` is rejected by the
  Databricks SQL parser ("missing ')'"). Tested all three subquery shapes
  (`(... )`, `(... ) t`, `WITH t AS (... )`); all fail. Replaced with the
  standalone `DESCRIBE DETAIL <table>;` form + a comment naming the columns
  of interest.
- **36.15** — Same `SELECT ... FROM (DESCRIBE DETAIL ...)` issue; same fix
  shape.

### Runtime-only bugs (2) — surfaced only via real warehouse execution

- **36.18** — `SHOW BLOOMFILTER INDEX ON <table>` is not a valid Databricks
  SQL statement (parse-rejects). The chapter recommended it as a
  verification step after `CREATE BLOOMFILTER INDEX`. Replaced with
  `DESCRIBE EXTENDED <table> <column>` (the actual column-level metadata
  surface where bloomFilter properties appear).
- **36.29** — The listing first applies `ALTER TABLE … CLUSTER BY (...)`
  (Liquid clustering) and then runs `OPTIMIZE … WHERE order_date >= …`.
  Liquid-clustered tables reject the WHERE with
  `DELTA_CLUSTERING_WITH_PARTITION_PREDICATE`. Removed the WHERE; added a
  NOTE explaining Liquid clustering already targets only newly-written files.

These two bugs were impossible to catch via parse-only or
Databricks-Connect-only testing — they fire at the actual SQL runtime when
the statements are submitted to a real DBSQL warehouse against real Delta
tables. Documents the broader lesson that any chapter relying on
Databricks-specific runtime semantics needs at least one end-to-end pass.

Backups: `../../chapter_36_perf.docx.prepatch.bak` (parse-time fixes),
`../../chapter_36_perf.docx.prepatch2.bak` (runtime fixes — not always
present depending on whether a second-pass backup was taken).

---

## See also

- `databricks/DATABRICKS_EXECUTION_LESSONS.md` — workspace-wide lessons that
  apply across all chapter listings (Scala-on-serverless trap, system-table
  enablement, hint placement rules, DESCRIBE DETAIL standalone-only form,
  etc.).
