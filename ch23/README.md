# Chapter 23 — Extracted Code Listings

| Listing | File | Type | Description |
|---|---|---|---|
| 23.1 | `listing_23_01_snippet.sql` | sql | `%pip`, `%run`, `%fs`, `%sql` magic-command examples. |
| 23.2 | `listing_23_02_cell_1_declare_widgets.py` | python | Declare three widgets at the top of the notebook and use them to filter `samples.tpch.orders`. |
| 23.3 | `listing_23_03_cell_1_read_job.py` | python | Five-cell tour of `dbutils.fs`, `dbutils.notebook.run`, `dbutils.secrets`, and `dbutils.fs.put`. |
| 23.4 | `listing_23_04_databricks_notebook_source.py` | python | Source layout of a Databricks `.ipynb` — markdown cell, `%sql` cell, widget-driven aggregation. |
| 23.5 | `listing_23_05_snippet.txt` | tree | `dbutils.*` API surface tree. |

`_runtime.py` provides local fallbacks for `spark` and `dlt` so the Python
listings import cleanly outside Databricks. `_setup_chapter.py` creates the
`main.retail` catalog/schema and the `main.retail.orders` sample table.

---

## Prerequisites

### 1. Databricks workspace credentials

A workspace URL and a personal access token (PAT) are required. Either set the
two env vars in your shell, or put them in a `.env` file (the `databricks/.env`
file in this repo is already configured for the author's workspace).

```bash
export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
export DATABRICKS_TOKEN=dapi...
```

Or load from `.env`:

```bash
set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
```

### 2. Python environment

Use the project virtualenv (Python 3.13) and install the SDK + PySpark:

```bash
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
pip install pyspark databricks-sdk nbformat
```

### 3. Run the chapter bootstrap once

Creates the `main` catalog, the `main.retail` schema, and seeds
`main.retail.orders` + `main.retail.daily_revenue`. Idempotent.

```bash
cd /Users/riteshmodi/books/new_spark/sparkbook/databricks/v3/code/ch23
python _setup_chapter.py
```

### 4. Per-listing workspace resources

Listing 23.3 references resources that must already exist in the workspace.
Create them once (one-time admin setup) before running 23.3:

| Resource | Path / scope | Used by |
|---|---|---|
| Volume + day folder + sample file | `/Volumes/main/retail/landing/<run_date>/orders.csv` | 23.3 cell 1 (`dbutils.fs.ls`) |
| Helper notebook | `<workspace>/helpers/validate_landing` (sibling of the listing's parent dir, so `../helpers/validate_landing` resolves to it) | 23.3 cell 2 (`dbutils.notebook.run`) |
| Secret scope + key | scope `prod-credentials`, key `snowflake-password` | 23.3 cell 3 (`dbutils.secrets.get`) |

The helper notebook should accept `landing_path` and `run_date` widgets and
exit with a JSON string via `dbutils.notebook.exit(...)`. See the in-workspace
notebook at `/Users/<you>/helpers/validate_landing` for the reference shape.

---

## Running the listings

### Locally (syntax / import smoke test only)

The `.py` listings import the `_runtime` shim, so they parse and partially
execute outside Databricks but cannot reach `dbutils` or `spark.read.table(...)`:

```bash
python -c "import listing_23_02_cell_1_declare_widgets"   # imports, then fails at dbutils
```

### On Databricks (recommended)

Upload the `.ipynb` files to the workspace and run on serverless notebook
compute. Minimal SDK script:

```python
import base64, pathlib
from databricks.sdk import WorkspaceClient
from databricks.sdk.service.workspace import ImportFormat
from databricks.sdk.service import jobs

w = WorkspaceClient()
me = w.current_user.me().user_name

local  = pathlib.Path("listing_23_02_cell_1_declare_widgets.ipynb")
remote = f"/Users/{me}/sparkbook-tests/{local.stem}"

w.workspace.mkdirs(f"/Users/{me}/sparkbook-tests")
w.workspace.import_(
    path=remote,
    content=base64.b64encode(local.read_bytes()).decode(),
    format=ImportFormat.JUPYTER,
    overwrite=True,
)

run = w.jobs.submit(
    run_name=f"test-{local.stem}",
    tasks=[jobs.SubmitTask(
        task_key="run_nb",
        notebook_task=jobs.NotebookTask(notebook_path=remote),
    )],   # no cluster spec => serverless
)
print(f"submitted run_id={run.run_id}")
print(run.result(timeout=__import__('datetime').timedelta(minutes=15)).state)
```

### Verified test runs

| Listing | Compute | Duration | Result |
|---|---|---|---|
| 23.2 | Serverless | ~41 s | SUCCESS |
| 23.3 | Serverless | ~66 s | SUCCESS (requires resources from prereq #4) |

---

## Known fixes applied

- **23.2** — `dbutils.widgets.multiselect` default value must be a single member
  of the choices list (the API rejects a CSV like `"1-URGENT,2-HIGH"` with
  `DefaultValueNotInChoicesList`). The default is now `"1-URGENT"`; the
  multi-value selection still works through the UI and arrives as a CSV in
  `dbutils.widgets.get(...)`.
