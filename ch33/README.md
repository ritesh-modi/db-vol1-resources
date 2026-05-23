# Chapter 33 — Extracted Code Listings

The 38 listings in this chapter teach Lakeflow Jobs and external
orchestration. They span six file types:

| Type | Count | Use |
|---|---|---|
| `.yml` (DAB fragments) | 24 | Paste into your `databricks.yml` bundle, under `resources.jobs.<name>:` |
| `.py` (SDK) | 6 | Run with `databricks-sdk` installed, against a workspace PAT |
| `.sh` (CLI / REST) | 6 | Run from a shell with `databricks` CLI installed and authenticated |
| `.sql` | 1 | Run against a DBSQL warehouse |
| `.json` (ADF) | 1 | Paste as the Web activity definition in Azure Data Factory |

| Listing | File | Type | Description |
|---|---|---|---|
| 33.1 | `listing_33_01_databricks_job_fragment_task.yml` | yaml fragment | One-task nightly Job. |
| 33.2 | `listing_33_02_databricks_job_four_task.yml` | yaml fragment | Four task types chained sequentially. |
| 33.3 | `listing_33_03_snippet.yml` | yaml fragment | Task-type cheat sheet. |
| 33.4 | `listing_33_04_option_reference_stored_query.yml` | yaml fragment | Reference a stored DBSQL query by id. |
| 33.5 | `listing_33_05_task_declaration_databricks.yml` | yaml fragment | Notebook task declaration. |
| 33.6 | `listing_33_06_snippet.yml` | yaml fragment | Notebook task with parameters. |
| 33.7 | `listing_33_07_note_no_cluster_block.yml` | yaml fragment | SDP pipeline task (no cluster block). |
| 33.8 | `listing_33_08_snippet.yml` | yaml fragment | spark_python_task. |
| 33.9 | `listing_33_09_snippet.yml` | yaml fragment | python_wheel_task. |
| 33.10 | `listing_33_10_sql_query_writes_row.yml` | yaml fragment | SQL task writes row count to `taskValues`. |
| 33.11 | `listing_33_11_static_list_inputs_can.yml` | yaml fragment | for_each task. |
| 33.12 | `listing_33_12_conditional_branch_pass_dashboard.yml` | yaml fragment | Conditional branch (pass / fail). |
| 33.13 | `listing_33_13_four_common_scheduled_trigger.yml` | yaml fragment | Four Quartz cron patterns. |
| 33.14 | `listing_33_14_table_update_trigger_job.yml` | yaml fragment | Table-update trigger. |
| 33.15 | `listing_33_15_external_rest_caller_fires.sh` | bash | External REST caller (`/api/2.1/jobs/run-now`). |
| 33.16 | `listing_33_16_databricks_job_level_parameter.yml` | yaml fragment | Job-level parameters with template defaults. |
| 33.17 | `listing_33_17_quality_check_notebook_runs.py` | python | Quality-check notebook (`dbutils.jobs.taskValues`). |
| 33.18 | `listing_33_18_snippet.yml` | yaml fragment | Reference `taskValues` in downstream task. |
| 33.19 | `listing_33_19_databricks_job_level_notifications.yml` | yaml fragment | Email + webhook notifications + health rules. |
| 33.20 | `listing_33_20_query_1_last_30.sql` | sql | Three queries against `system.lakeflow.job_run_timeline` / `job_task_run_timeline`. |
| 33.21 | `listing_33_21_databricks_job_level_scaffolding.yml` | yaml fragment | Full Job-resource scaffolding. |
| 33.22 | `listing_33_22_same_job_resource_tasks.yml` | yaml fragment | `tasks:` list referenced from 33.21. |
| 33.23 | `listing_33_23_snippet.yml` | yaml fragment | Branch tasks (refresh dashboards / alert on-call). |
| 33.24 | `listing_33_24_snippet.yml` | yaml fragment | Notifications + health rules block. |
| 33.25 | `listing_33_25_deploy_bundle.sh` | bash | `databricks bundle deploy --target dev`. |
| 33.26 | `listing_33_26_time_setup_authenticate_yourself.sh` | bash | OAuth U2M authentication. |
| 33.27 | `listing_33_27_step_1_get_oauth.sh` | bash | OAuth M2M token from Entra. |
| 33.28 | `listing_33_28_pip_install_databricks_sdk.py` | python | SDK install + first `jobs.run_now`. |
| 33.29 | `listing_33_29_backfill_serial_backfill_day.py` | python | Serial backfill loop. |
| 33.30 | `listing_33_30_sdk_repair_run_987654321.py` | python | `jobs.repair_run` — re-run only failed tasks. |
| 33.31 | `listing_33_31_cli_fire_forget_cancel.sh` | bash | `databricks jobs cancel-run`. |
| 33.32 | `listing_33_32_after_run_terminates_find.py` | python | Find `task_run_id` for a finished task. |
| 33.33 | `listing_33_33_inside_retail_nightly_pipeline.yml` | yaml fragment | Add ML scoring task to nightly Job. |
| 33.34 | `listing_33_34_snippet.yml` | yaml fragment | Wheel-package task with PyPI dependency. |
| 33.35 | `listing_33_35_retail_ci.yml` | yaml | GitHub Actions workflow — fires Job after merge. |
| 33.36 | `listing_33_36_azure_data_factory_web.json` | json | Azure Data Factory Web activity definition. |
| 33.37 | `listing_33_37_servicenow_outbound_webhook_business.py` | python | ServiceNow outbound webhook to Databricks. |
| 33.38 | `listing_33_38_local_development_loop.sh` | bash | Local edit → bundle deploy → run-now loop. |

`_runtime.py` provides a local `spark` fallback. `_setup_chapter.py` is the
chapter bootstrap (catalog, schemas, sample tables); call `bootstrap()` once
before running any python listing that touches `main.retail.*`.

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

### 2. Python environment (for `.py` listings)

```bash
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
pip install databricks-sdk pyyaml sqlparse
```

### 3. Databricks CLI (for `.sh` listings + DAB deploy)

```bash
brew install databricks/tap/databricks       # macOS
databricks --version                          # confirm >= 0.230
databricks auth login --host "$DATABRICKS_HOST"   # configures ~/.databrickscfg
```

### 4. DAB bundle project (for `.yml` fragments)

The 24 YAML listings are **fragments**, not standalone bundles. To deploy:

```bash
mkdir my-retail-jobs && cd my-retail-jobs
databricks bundle init default-python         # creates databricks.yml skeleton
# Paste a listing's content under `resources.jobs.<name>:` in databricks.yml
databricks bundle validate
databricks bundle deploy --target dev
```

### 5. Workspace resources referenced by listings

Most listings reference resources that must already exist in your workspace.
None are auto-created by `_setup_chapter.bootstrap()`:

| Resource | Used by | Notes |
|---|---|---|
| Notebooks at `/Workspace/retail/ops/*` | 33.12, 33.17, 33.23 | Upload your own or substitute paths |
| DBSQL warehouse `retail_ops` | 33.10, 33.21–33.22 | Substitute `${resources.warehouses.retail_ops.id}` with an existing warehouse ID |
| Stored query `gold_sanity_check` | 33.4, 33.10 | Create via UC or via the bundle's `resources.queries:` |
| Notification destinations (PagerDuty, Slack) | 33.19, 33.24 | Create via Account console → Notification destinations |
| `system.lakeflow.*` schema enabled + granted | 33.20 | Requires account admin (`GRANT USE SCHEMA ON SCHEMA system.lakeflow`) |
| Target table `main.retail.gold_customer_ltv` | 33.14 | For table-update trigger |

### 6. OAuth setup (for 33.26, 33.27)

These walk through OAuth U2M (user) and M2M (service principal) flows.
M2M needs an Entra (Azure AD) service principal with a client secret —
created in the Azure portal, not via Databricks CLI.

---

## Running the listings

### Validate a YAML fragment standalone

```bash
python -c "import yaml; yaml.safe_load(open('listing_33_03_snippet.yml'))"
```

### Validate the full bundle (after pasting fragments into databricks.yml)

```bash
databricks bundle validate --target dev
```

### Run an SDK Python listing

```bash
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
python listing_33_29_backfill_serial_backfill_day.py    # substitute real job_id first
```

### Run the SQL listing (33.20) against a DBSQL warehouse

Requires `system.lakeflow` to be enabled and `USE SCHEMA` granted. From a
DBSQL editor:

```sql
SELECT * FROM system.lakeflow.job_run_timeline LIMIT 5;   -- access check
```

### Verified parse / syntax status

| Listing(s) | Status | Notes |
|---|---|---|
| All 24 YAML fragments | ✓ parse cleanly as YAML | Full validation needs `databricks bundle validate` in a bundle project |
| All 6 Python files | ✓ AST-valid | End-to-end run needs real Job IDs / OAuth credentials |
| 33.20 | ✓ syntax | Returns `INSUFFICIENT_PERMISSIONS` on `system.lakeflow` without account-admin grant |
| 33.36 | ✓ valid JSON (post-fix) | ADF Web Activity fragment |
| All 6 `.sh` | n/a | Manual review; `databricks` CLI + OAuth context required to execute |

---

## Known fixes applied

These five bugs surfaced during testing and have been patched in this folder
(and, where applicable, in `chapter_33_jobs.docx`):

- **33.20** — `system.workflow.*` → `system.lakeflow.*`. The Workflows →
  Lakeflow rename moved the system schema. `system.workflow` returns
  `TABLE_NOT_FOUND`; `system.lakeflow` is the current name. Patched in `.sql`
  (3 refs) and chapter docx (7 refs, incl. 4 in prose mentions).
- **33.23** — YAML fragment was over-indented (inherited 8 leading spaces
  from a nested context) and didn't parse standalone. Dedented to col 0;
  header now reads "Fragment: paste under a job's `tasks:` key". Docx
  unchanged (the fragment is rendered in context with the `tasks:` parent
  visible).
- **33.24** — Same kind of indentation drift: `email_notifications:` at col 0
  but sibling keys `webhook_notifications:`/`health:` at col 6. Re-indented
  to a consistent col-0 root with 2-space children. Docx unchanged.
- **33.28** — Missing `import datetime`. The listing calls
  `datetime.timedelta(hours=2)` inside the `wait_get_run_job_terminated_or_skipped(...)`
  call but never imports the module. AST parses fine; runtime fails with
  `NameError: name 'datetime' is not defined`. Added `import datetime` to
  both the docx code block (p277) and the on-disk `.py`. The sibling
  listing 33.29 already imports it; 33.28 just dropped the line.
- **33.36** — Stripped the leading `#` header comments and the inline `//`
  annotation that made the file fail strict JSON parsing. Now valid JSON
  (`json.loads()` ✓). Docx unchanged — the chapter prose frames it as an
  ADF fragment where the inline annotation is pedagogically useful.

Backups of the pre-patch chapter docx:
- `../../chapter_33_jobs.docx.prepatch.bak` (prior session)
- `../../chapter_33_jobs.precl33fixes.docx.bak` (this session — 33.28 import fix)

---

## See also

- `databricks/DATABRICKS_EXECUTION_LESSONS.md` — workspace-wide lessons that
  apply across all chapter listings (Scala-on-serverless trap, system-table
  enablement, `.ipynb` format compliance, etc.).
