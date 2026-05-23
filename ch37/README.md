# Chapter 37 — Extracted Code Listings

Chapter 37 covers **Unity Catalog Metrics** — the certified-metric surface
that powers Genie, Lakeview dashboards, and consumer notebooks. Every SQL
listing here uses the metric-specific DDL family: `CREATE METRIC`,
`ALTER METRIC ... SET TAGS`, `GRANT ... ON METRIC`, and the `METRIC(...)`
table-valued function for reads.

| Listing | File | Type | Description |
|---|---|---|---|
| 37.1 | `listing_37_01_unity_catalog_metric_s.sql` | sql | `CREATE METRIC` skeleton showing owner + tags. |
| 37.2 | `listing_37_02_full_create_metric_monthly.sql` | sql | Full `CREATE METRIC` for `monthly_revenue` (measures + dimensions). |
| 37.3 | `listing_37_03_composed_metric_gross_margin.sql` | sql | Composed metric: `gross_margin` references two primitives via `METRIC(...)`. |
| 37.4 | `listing_37_04_grant_read_access_certified.sql` | sql | `GRANT SELECT ON METRIC` + introspection of `information_schema.metrics`. |
| 37.5 | `listing_37_05_extra_hints_metric_so.sql` | sql | `ALTER METRIC SET TAGS` for Genie synonyms + examples. |
| 37.6 | `listing_37_06_lakeview_chart_s_underlying.sql` | sql | The auto-generated SQL a Lakeview chart runs. |
| 37.7 | `listing_37_07_python_notebook_read_metric.py` | python | Read a metric as a DataFrame from Python; join with a dimension; save features. |
| 37.8 | `listing_37_08_sql_notebook_dbsql_query.sql` | sql | Two consumer queries: top-N regions, composed metrics. |
| 37.9 | `listing_37_09_breaking_change_revenue_now.sql` | sql | Major-version migration playbook (create v2, deprecate v1). |
| 37.10 | `listing_37_10_nightly_reconciliation_metric_vs.sql` | sql | Nightly reconciliation against finance's GL. |
| 37.11 | `listing_37_11_1_monthly_revenue_gross.sql` | sql | Four primitive metrics for the retail bundle. |
| 37.12 | `listing_37_12_5_gross_margin_revenue.sql` | sql | Composed metric: `gross_margin`. |
| 37.13 | `listing_37_13_github_workflows_metrics_reconcile.yml` | yaml | Scheduled GitHub Actions workflow that fires the reconciliation Job. |

---

## Two real chapter bugs found and fixed in `chapter_37_metrics.docx` + on-disk file

### Listing 37.7 — `spark.read.metric(...)` is not a PySpark API

`spark.read` exposes table/csv/json/jdbc/etc. readers but **no `metric`
reader** — neither in classic PySpark nor in Spark Connect. Verified
directly:

```python
import pyspark.sql, pyspark.sql.connect.readwriter
[m for m in dir(pyspark.sql.DataFrameReader)        if 'metric' in m.lower()]  # []
[m for m in dir(pyspark.sql.connect.readwriter.DataFrameReader) if 'metric' in m.lower()]  # []
```

The working substitute is the SQL table-valued function `METRIC(...)`
wrapped in `spark.sql(...)`:

```python
monthly_rev = spark.sql(
    "SELECT * FROM METRIC(main_prod.retail.monthly_revenue)"
)
```

### Listing 37.7 — Join keys reference columns the metric doesn't expose

The listing originally joined `monthly_rev` to `dim_customer` on
`customer_id` and aggregated `F.countDistinct("order_id")`. But the
`monthly_revenue` metric defined in 37.2 has only three dimensions
(`month`, `region_id`, `product_id`) and three measures (`revenue`,
`orders`, `active_customers`). `customer_id` and `order_id` are inside
the metric's inner CTE, not in its public surface. Both references would
fail at runtime.

The fix re-anchors the join on a column the metric actually exposes
(`region_id`) and uses the pre-aggregated `orders` measure instead of
`countDistinct("order_id")`. Same pedagogical point — read a metric, join
a dimension, save a feature table — but the code now references real
columns.

Backup: `../../chapter_37_metrics.precl37fixes.docx.bak`.

---

## Per-listing testability matrix

| # | Tested? | Result | Notes |
|---|---|---|---|
| 37.1, 37.2, 37.3, 37.4, 37.5, 37.6, 37.8, 37.9, 37.10, 37.11, 37.12 | ⊘ DBSQL-warehouse-only | n/a | `CREATE METRIC`, `ALTER METRIC`, `GRANT ON METRIC`, `METRIC(...)` are all parsed by the DBSQL warehouse SQL engine, not by Spark Connect (`PARSE_SYNTAX_ERROR at or near 'METRIC'`). Same constraint as §9.6 in `DATABRICKS_EXECUTION_LESSONS.md`. Run via the DBSQL editor or the Statement Execution API with a warehouse ID. |
| 37.7 | ⚠ + ✓ after fix | AST parse OK; API + columns now real | Two interrelated bugs fixed (above). Full execution still requires DBSQL-warehouse compute because `METRIC(...)` is only supported on a warehouse. |
| 37.13 | ✓ | YAML parses | GitHub Actions workflow scheduled at 05:30 UTC daily. End-to-end test requires the GitHub repo's OIDC trust to the prod workspace. |

---

## Prerequisites

### 1. Databricks workspace credentials

```bash
set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
```

### 2. SQL Warehouse for `CREATE METRIC` and `METRIC(...)`

The metric DDL is rejected by Spark Connect (§9.6 of the lessons doc).
Provision a SQL Warehouse (`databricks warehouses create ...`) and run
the SQL listings through:

- The DBSQL editor in the workspace UI, or
- `databricks-sql-cli` (`pip install databricks-sql-cli`), or
- `POST /api/2.0/sql/statements` with `warehouse_id`.

### 3. Tables referenced by the listings

The listings assume `main_prod.retail.*` tables exist:
`gold_orders`, `gold_refunds`, `gold_order_items`, `dim_region`,
`dim_customer`, plus `main_prod.finance.gl_monthly_close`. Substitute
`main_prod` with `main` or your own catalog before running anything for
real, and create stub tables matching the column shapes the listings
expect.

---

## Running the listings

### Static validation (no workspace state changes)

```bash
cd /Users/riteshmodi/books/new_spark/sparkbook/databricks/v3/code/ch37
python3 -c "
import ast, yaml, pathlib
for f in sorted(pathlib.Path('.').glob('listing_37_*.py')):
    ast.parse(open(f).read()); print('PY ', f.name)
for f in sorted(pathlib.Path('.').glob('listing_37_*.yml')):
    yaml.safe_load_all(open(f).read()); print('YML', f.name)
"
```

### SQL listings via a warehouse

```bash
WAREHOUSE_ID=<your-warehouse-id>
for f in listing_37_*.sql; do
  echo "=== $f ==="
  databricks sql query --warehouse-id "$WAREHOUSE_ID" --query "$(cat $f)"
done
```

### Cleanup

```sql
-- After running the CREATE METRIC listings against a real warehouse:
DROP METRIC IF EXISTS main_prod.retail.monthly_revenue;
DROP METRIC IF EXISTS main_prod.retail.gross_margin;
-- ... etc.
```

---

## Verified test runs

| Listing | Check | Result | Notes |
|---|---|---|---|
| 37.7 (after fix) | `ast.parse` + verified `spark.read.metric` doesn't exist + verified metric column surface | ✓ | Code now uses `spark.sql("SELECT * FROM METRIC(...)")` and joins on `region_id`. |
| 37.13 | `yaml.safe_load` | ✓ | |
| 37.1, 37.2, 37.3, 37.4, 37.5, 37.6, 37.8, 37.9, 37.10, 37.11, 37.12 | parse via Spark Connect | ⊘ DBSQL-only DDL | See §9.6 of the cross-chapter lessons. |

See `/Users/riteshmodi/books/new_spark/sparkbook/databricks/DATABRICKS_EXECUTION_LESSONS.md`
for the cross-chapter findings catalog.
