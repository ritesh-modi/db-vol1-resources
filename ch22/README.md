# Chapter 22 — Extracted Code Listings

| Listing | File | Type | Description |
|---|---|---|---|
| 22.1 | `listing_22_01_identical_volume_2_listing.py` | python | Volume 2 Listing 7.3 ported to Databricks — reads `samples.tpch.orders`, aggregates revenue by priority, writes `main.default.ch22_revenue_by_priority`. |

`_runtime.py` provides local fallbacks for `spark` and `dlt` so the Python
listing imports cleanly outside Databricks. `_setup_chapter.py` is invoked by
the listing itself to ensure the target catalog/schema exist.

---

## Prerequisites

### 1. Databricks workspace credentials

A workspace URL and a personal access token (PAT) are required. Either set the
two env vars in your shell, or put them in a `.env` file (the
`databricks/.env` file in this repo is already configured for the author's
workspace).

```bash
export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
export DATABRICKS_TOKEN=dapi...
```

Or load from `.env`:

```bash
set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
```

### 2. Python environment

Use the project virtualenv (Python 3.13) and install the SDK + Databricks
Connect:

```bash
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
pip install pyspark databricks-sdk databricks-connect
```

### 3. Workspace permissions

The principal behind `DATABRICKS_TOKEN` must hold:

- `USE CATALOG` on `samples` (always granted)
- `USE CATALOG` on `main` and `CREATE SCHEMA` (or an existing schema with
  `CREATE TABLE`)

If `main.default` is not writable, edit `TARGET_CATALOG` / `TARGET_SCHEMA`
near the top of `listing_22_01_identical_volume_2_listing.py`.

---

## Running the listing

The listing connects to the workspace via Databricks Connect (serverless) —
no cluster or warehouse needs to be running.

```bash
cd /Users/riteshmodi/books/new_spark/sparkbook/databricks/v3/code/ch22
python listing_22_01_identical_volume_2_listing.py
```

Expected output: a 5-row preview of `samples.tpch.orders`, then the
aggregated `revenue_by_priority` table, and a confirmation line that the
result was written to `main.default.ch22_revenue_by_priority`.

### Cleanup (optional)

```bash
python -c "
import sys; sys.path.insert(0,'.')
from _runtime import spark
spark.sql('DROP TABLE IF EXISTS main.default.ch22_revenue_by_priority')
"
```
