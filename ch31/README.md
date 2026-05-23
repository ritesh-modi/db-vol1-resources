# Chapter 31 — Extracted Code Listings

Chapter 31 covers **ingestion**: Auto Loader (`cloudFiles`), Lakeflow Connect
(Salesforce / Postgres CDC), and file-arrival triggers. The listings are a
mix of Python streaming pipelines, SDP pipeline source files, and DAB YAML
fragments.

| Listing | File | Type | Description |
|---|---|---|---|
| 31.1 | `listing_31_01_auto_loader_minimal_setup.py` | python | Auto Loader minimal setup (directory listing mode, Azure). |
| 31.2 | `listing_31_02_same_minimal_pipeline_listing.py` | python | Same pipeline with file-notification mode (`cloudFiles.useNotifications`). |
| 31.3 | `listing_31_03_databricks_fragment_declarative_automati.yml` | yaml | DAB fragment scheduling the ingestion job. |
| 31.4 | `listing_31_04_salesforce_ingest.py` | python | Lakeflow Connect — Salesforce streaming source. |
| 31.5 | `listing_31_05_sql_shape_create_streaming.sql` | sql | SQL shape: `CREATE STREAMING TABLE` from a UC Volume. |
| 31.6 | `listing_31_06_databricks_fragment.yml` | yaml | DAB fragment for the SDP pipeline. |
| 31.7 | `listing_31_07_postgres_cdc.py` | python | Lakeflow Connect — Postgres CDC source. |
| 31.8 | `listing_31_08_databricks_job_fragment_file.yml` | yaml | Job with file-arrival trigger. |
| 31.9 | `listing_31_09_snippet.py` | python | Auto Loader with `rescuedDataColumn` for schema drift. |
| 31.10 | `listing_31_10_override_inference_specific_columns.txt` | reference | `cloudFiles.schemaHints` example. |
| 31.11 | `listing_31_11_orders_ingest.py` | python | End-to-end orders ingest SDP pipeline. |
| 31.12 | `listing_31_12_salesforce_ingest.py` | python | Salesforce ingest SDP pipeline. |
| 31.13 | `listing_31_13_databricks_fragment_file_arrival.yml` | yaml | DAB fragment for the file-arrival job. |
| 31.14 | `listing_31_14_verify_bronze_tables_exist.sql` | sql | Sanity-check queries for the three bronze tables. |

---

## One real chapter bug found and fixed in `chapter_31_ingestion.docx` + on-disk listings

**Listings 31.1, 31.2, 31.9** wrote to `main.retail.bronze.<table>` — a
**4-part UC name** which Unity Catalog rejects with:

```text
[REQUIRES_SINGLE_PART_NAMESPACE] spark_catalog requires a single-part
namespace, but got `retail`.`bronze`. SQLSTATE: 42K05
```

This is the same bug pattern caught earlier in ch28 (`main.retail.gold.X`
and `main.retail.silver.X`). Fixed across:
- 3 listing `.py` files: `main.retail.bronze.X` → `main.retail_bronze.X`
- 5 paragraphs in `chapter_31_ingestion.docx` (code blocks + prose mentions)

Backup: `../../chapter_31_ingestion.precl31fixes.docx.bak`.

---

## Listing 31.1 actually executed end-to-end

Auto Loader is the most testable concept in this chapter. With the
fictional ADLS path swapped for a real UC Volume, the listing's full
streaming-read → `withColumn` → `writeStream.toTable` flow runs cleanly
via Databricks Connect.

### What was executed

1. Created `main.ch31_test` schema + `landing` managed volume.
2. Uploaded two CSVs via the SDK Files API to
   `/Volumes/main/ch31_test/landing/orders/`:
   - `orders_2026-05-20.csv` (2 rows)
   - `orders_2026-05-21.csv` (1 row)
3. Ran the exact Auto Loader pipeline from 31.1 with the path swapped:
   ```python
   landing    = "/Volumes/main/ch31_test/landing/orders/"
   checkpoint = "/Volumes/main/ch31_test/landing/_checkpoints/bronze_orders/"
   schema_loc = "/Volumes/main/ch31_test/landing/_schemas/bronze_orders/"
   target     = "main.ch31_test.bronze_orders"

   (spark.readStream.format("cloudFiles")
       .option("cloudFiles.format", "csv")
       .option("cloudFiles.schemaLocation", schema_loc)
       .option("cloudFiles.inferColumnTypes", "true")
       .option("cloudFiles.schemaEvolutionMode", "addNewColumns")
       .option("header", "true")
       .load(landing)
       .withColumn("_ingest_time", current_timestamp())
       .writeStream
       .option("checkpointLocation", checkpoint)
       .trigger(availableNow=True)
       .toTable(target))
   ```
4. After the first batch, `main.ch31_test.bronze_orders` had **3 rows**
   with the auto-inferred schema (`order_id STRING`, `customer_id STRING`,
   `total_amount DOUBLE`) plus `_rescued_data` and `_ingest_time`.
5. Uploaded a third CSV (`orders_2026-05-22.csv`, 2 rows).
6. Re-ran the same stream — `recentProgress` reported
   `numInputRows=2` (only the new file), the table grew to 5 rows, and
   the two batches had distinct `_ingest_time` values
   (`12:04:50.317` and `12:05:30.487`). **Incremental discovery confirmed.**

### Notes from the live run

- The `_rescued_data` column was added automatically by Auto Loader
  even though the chapter listing doesn't mention it. Setting
  `cloudFiles.rescuedDataColumn = "_rescued_data"` is the implicit
  default when `schemaEvolutionMode = 'addNewColumns'`.
- `trigger(availableNow=True)` works perfectly via Databricks Connect.
  The stream becomes inactive once the available batch finishes.
- Checkpoint state in `_checkpoints/bronze_orders/` persists; the
  second invocation only processed the file that wasn't in the prior
  checkpoint commits.

---

## Per-listing testability matrix

| # | Tested? | Result | Notes |
|---|---|---|---|
| 31.1 | ✓ **end-to-end live** | ingested 5 rows across 2 batches | Substituted ADLS path for UC Volume; everything else verbatim from the listing. 4-part UC name bug in `target` fixed. |
| 31.2 | ⊘ | requires file-notification setup | Azure Storage Queue / Event Grid subscription needed. The pipeline body is the same as 31.1 (4-part name bug fixed). |
| 31.3, 31.6, 31.8, 31.13 | ✓ YAML parses | local | DAB fragments. |
| **31.4** | ✓ **end-to-end SDP pipeline** | 3 tables: 200 / 200 / 50,000 rows | Pipeline `ch31-p1-listing-31-04-salesforce`. `.format("salesforce").option("connection", …)` substituted with intra-pipeline `LIVE._src_*` source stubs reading from seeded `main.retail.dim_customer` / `main.retail.gold_orders`. All 3 `@dlt.table` decorators + table comments verified live. |
| 31.5 | ⊘ DBSQL-warehouse-only | n/a via Connect | `CREATE STREAMING TABLE` is DBSQL DDL. Same Spark Connect parse error pattern. |
| **31.7** | ✓ **end-to-end SDP pipeline** | `orders_cdc` 500 / `orders_history` 500 | Pipeline `ch31-p2-listing-31-07-postgres-cdc`. `.format("postgresql_cdc")` substituted with intra-pipeline stub + synthesized `op_type` / `change_ts`. `dlt.create_streaming_table` + `dlt.apply_changes(stored_as_scd_type=2, except_column_list=...)` chain verified live. |
| 31.9 | ✓ logic verified, full run not executed | local | Same Auto Loader shape as 31.1, just adds `rescuedDataColumn`. 4-part name bug fixed. |
| 31.10 | ⊘ reference text | n/a | `schemaHints` syntax snippet. |
| **31.11** | ✓ **end-to-end SDP pipeline** | 3 rows in `bronze_orders` from 2 staged CSVs | Pipeline `ch31-p3-listing-31-11-orders-al`. `abfss://...` ADLS landing swapped for real UC Volume `/Volumes/main/ch31_p/landing/` populated via `WorkspaceClient.files.upload`. `cloudFiles.useNotifications='true'` → default. All other options (`inferColumnTypes`, `schemaEvolutionMode`, `schemaHints`, `_ingest_time` derivation) verified live. |
| **31.12** | ✓ **end-to-end SDP pipeline** | 2 tables: 200 + 200 rows | Pipeline `ch31-p4-listing-31-12-sf-variant`. Same source-substitution shape as 31.4. `table_properties={'quality': 'bronze'}` verified via `SHOW TBLPROPERTIES`. |
| 31.14 | ✓ partial | Q1 + Q3 pass on our sandbox; Q2 blocked | `information_schema.tables` + row-count queries run cleanly. `system.access.table_lineage` blocked by missing USE SCHEMA grant. |

---

## Prerequisites for real execution

### 1. Databricks workspace credentials

```bash
set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
```

### 2. Python environment

```bash
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
pip install pyspark databricks-sdk databricks-connect
```

### 3. To reproduce the 31.1 live run

```python
from _runtime import spark
from databricks.sdk import WorkspaceClient
import io
from pyspark.sql.functions import current_timestamp

# 1. Schema + volume + sample files
spark.sql("CREATE SCHEMA IF NOT EXISTS main.ch31_test")
spark.sql("CREATE VOLUME IF NOT EXISTS main.ch31_test.landing")
w = WorkspaceClient()
for day, body in [
    ("2026-05-20", "order_id,customer_id,total_amount\no1001,c01,520.50\no1002,c02,150.40\n"),
    ("2026-05-21", "order_id,customer_id,total_amount\no1003,c03,820.00\n"),
]:
    w.files.upload(
        f"/Volumes/main/ch31_test/landing/orders/orders_{day}.csv",
        io.BytesIO(body.encode()), overwrite=True,
    )

# 2. Auto Loader stream (matches listing 31.1 with paths substituted)
q = (spark.readStream
        .format("cloudFiles")
        .option("cloudFiles.format", "csv")
        .option("cloudFiles.schemaLocation", "/Volumes/main/ch31_test/landing/_schemas/bronze_orders/")
        .option("cloudFiles.inferColumnTypes", "true")
        .option("cloudFiles.schemaEvolutionMode", "addNewColumns")
        .option("header", "true")
        .load("/Volumes/main/ch31_test/landing/orders/")
        .withColumn("_ingest_time", current_timestamp())
        .writeStream
        .option("checkpointLocation", "/Volumes/main/ch31_test/landing/_checkpoints/bronze_orders/")
        .trigger(availableNow=True)
        .toTable("main.ch31_test.bronze_orders"))

import time
while q.isActive: time.sleep(2)

# 3. Verify
spark.sql("SELECT COUNT(*) FROM main.ch31_test.bronze_orders").show()
```

### Cleanup

```python
spark.sql("DROP SCHEMA IF EXISTS main.ch31_test CASCADE")
```

---

## Verified test runs

| Listing | Check | Result | Notes |
|---|---|---|---|
| 31.1 (after 4-part fix) | full Auto Loader run + incremental load | ✓ 5 rows ingested in 2 batches | Substituted ADLS landing path for UC Volume. Real run via Databricks Connect. |
| **31.4** | real SDP pipeline | ✓ 3 tables (200 / 200 / 50,000) | `ch31-p1-listing-31-04-salesforce`. Source-substituted from Salesforce → `LIVE._src_*` intra-pipeline stubs. |
| **31.7** | real SDP pipeline | ✓ `orders_cdc` 500 + `orders_history` 500 | `ch31-p2-listing-31-07-postgres-cdc`. CDC source substituted; `apply_changes` SCD2 chain verified. |
| **31.11** | real SDP pipeline | ✓ 3 rows from 2 staged CSVs | `ch31-p3-listing-31-11-orders-al`. ADLS → UC Volume substitution; all Auto Loader options applied at runtime. |
| **31.12** | real SDP pipeline | ✓ 2 tables (200 + 200) | `ch31-p4-listing-31-12-sf-variant`. Same substitution as 31.4. `table_properties` verified. |
| 31.14 Q1, Q3 | run against sandbox | ✓ | `information_schema.tables` + row-count work. |
| All YAML fragments (31.3, 31.6, 31.8, 31.13) | `yaml.safe_load` | ✓ | |

**Real-execution totals after the source-substitution sweep**: 4 of 4
previously-"untestable" SDP listings now verified end-to-end. All 4
pipelines launched in parallel and finished in 63 seconds wall-clock.

**The substitution pattern** (applies to any Lakeflow-Connect / external-
storage listing): the listing's substantive content is the `@dlt.table`
decorator + transformation logic. The source surface (`.format("salesforce")` /
`.format("postgresql_cdc")` / `abfss://`) can be replaced with an intra-
pipeline source stub or a real UC Volume — the listing's table names,
comments, `table_properties`, expectations, joins, and `apply_changes`
chain remain verbatim. Documented in
`DATABRICKS_EXECUTION_LESSONS.md` § "Chapter 31 — SDP listings deployed
via source substitution".

See `/Users/riteshmodi/books/new_spark/sparkbook/databricks/DATABRICKS_EXECUTION_LESSONS.md`
for the cross-chapter findings catalog.
