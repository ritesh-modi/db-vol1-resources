# Chapter 25 — Extracted Code Listings

| Listing | File | Type | Description |
|---|---|---|---|
| 25.1 | `listing_25_01_1_user_runs_query.txt` | narrative | 9-step pseudocode walkthrough of how UC handles a `SELECT` — parse, catalog lookup, permission check, OAuth token vend, file read, audit. Not directly runnable. |
| 25.2 | `listing_25_02_managed_volume_derived_artifacts.sql` | sql + python | Managed + external volume creation, GRANT, Python read via `/Volumes/`, model artifact write, `ai_parse_document` teaser. Mixed-language as printed. |
| 25.3 | `listing_25_03_step_1_create_dedicated.sql` | sql | UC drill against `main.ch25_sandbox` — schema, table, view, volume, tags, info-schema queries. Self-contained and idempotent. |

Runnable companions (added during testing):

| Listing | Runnable file | Notes |
|---|---|---|
| 25.1 | `listing_25_01_runnable.py` | Creates `main.retail.raw_orders` from `samples.tpch.orders`, runs the SELECT, surfaces metastore record, tries audit-log lookup (skips on permission denial). |
| 25.2 | `listing_25_02_runnable.py` | Skips `CREATE EXTERNAL VOLUME` (no ADLS path), reuses managed `main.retail.landing`, skips `GRANT ... TO analysts` (group missing), uses `_metadata.file_path` instead of `input_file_name()` (see UC quirk below), skips `ai_parse_document` (no PDF). |
| 25.3 | (none needed) | The original SQL runs as-is via Databricks Connect — see §12 of `DATABRICKS_EXECUTION_LESSONS.md`. |

`_runtime.py` provides local fallbacks for `spark` and `dlt` so the Python
listings import cleanly outside Databricks. `_setup_chapter.py` creates the
`main.retail` catalog/schema, the `main.retail.orders` sample table, and the
`main.retail.landing` managed volume.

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

### 3. Workspace state expected

The runnable variants assume `_setup_chapter.py` has been run at least once
against the workspace (creates `main.retail` schema + tables + the `landing`
volume). All other UC objects are created on the fly by the runnable scripts.

```bash
cd /Users/riteshmodi/books/new_spark/sparkbook/databricks/v3/code/ch25
python _setup_chapter.py
```

---

## Running the listings

### Listing 25.1 (runnable)

```bash
python listing_25_01_runnable.py
```

Output walks through every step of the narrative with real Spark calls.
Step 8 (audit log read-back) is gracefully skipped on workspaces that deny
`USE SCHEMA system.access` (the default).

### Listing 25.2 (runnable)

```bash
python listing_25_02_runnable.py
```

The script documents every substitution it makes vs. the printed listing.
The CSV-read-with-source-path step uses `_metadata.file_path` instead of
`input_file_name()` — see the UC quirk note below.

### Listing 25.3 (original SQL, runnable as-is)

```bash
python -c "
import sys; sys.path.insert(0,'.')
from _runtime import spark
sql = open('listing_25_03_step_1_create_dedicated.sql').read()
for stmt in [s.strip() for s in sql.split(';') if s.strip() and not s.strip().startswith('--')]:
    print('EXEC:', stmt.split(chr(10))[0][:80])
    spark.sql(stmt).show(50, truncate=False) if any(stmt.upper().lstrip().startswith(k) for k in ('SELECT','SHOW','DESCRIBE')) else spark.sql(stmt)
"
```

### Cleanup

```python
from _runtime import spark
# 25.1
spark.sql("DROP TABLE IF EXISTS main.retail.raw_orders")
# 25.2
spark.sql("DROP VOLUME IF EXISTS main.retail.model_artifacts")
# (then delete /Volumes/main/retail/landing/vendor_a/ via Catalog Explorer)
# 25.3
spark.sql("DROP SCHEMA IF EXISTS main.ch25_sandbox CASCADE")
```

---

## Known UC quirks affecting Chapter 25

### `input_file_name()` is not supported in Unity Catalog

The printed Listing 25.2 includes:

```python
.withColumn("source_file", input_file_name())
```

This fails on UC reads with:

> `UC_COMMAND_NOT_SUPPORTED.WITH_RECOMMENDATION`: The command(s)
> `input_file_name` are not supported in Unity Catalog. Please use
> `_metadata.file_path` instead.

The fix is one line — substitute the hidden `_metadata` struct column:

```python
from pyspark.sql.functions import col
.withColumn("source_file", col("_metadata.file_path"))
```

The `_metadata` struct also exposes `file_size`, `file_modification_time`,
and `file_block_start` — strictly more capable than the legacy function.
`Chapter 25.docx` has been patched with an inline Note describing this.

### External volumes / GRANTs require real workspace state

Listing 25.2 demonstrates `CREATE EXTERNAL VOLUME` against an ADLS path and
`GRANT READ VOLUME ... TO analysts`. Both require real workspace
infrastructure (a configured storage credential + external location, and an
existing user group). The runnable variant substitutes a managed volume and
skips the GRANT; the substitution preserves the chapter's pedagogical point
(volume paths look identical to user code) while making it executable on a
default workspace.

### `databricks-sdk` file uploads need a file-like object

`w.files.upload(path, bytes, overwrite=True)` raises
`AttributeError: 'bytes' object has no attribute 'seekable'`. Wrap with
`io.BytesIO(...)` instead.

---

## Verified test runs

| Listing | Compute | Result | Notes |
|---|---|---|---|
| 25.1 (runnable) | Databricks Connect / serverless | SUCCESS | Audit log step skips on permission denial. |
| 25.2 (runnable) | Databricks Connect / serverless | SUCCESS | After `_metadata.file_path` substitution. |
| 25.3 (original) | Databricks Connect / serverless | SUCCESS | All 11 statements pass. |

See `/Users/riteshmodi/books/new_spark/sparkbook/databricks/DATABRICKS_EXECUTION_LESSONS.md`
for the cross-chapter findings catalog, including a section dedicated to
UC-incompatible legacy Spark APIs.
