# Chapter 35 — Extracted Code Listings

Chapter 35 is the **CI/CD with GitHub Actions** chapter. Almost every listing
is a deploy-time artifact: GitHub workflow YAML, pyproject TOML, shell
runbook snippets, narrative `.txt`. Only two are real application code:
the dashboard SQL (35.12) and the post-deploy verification script (35.13).

| Listing | File | Type | Description |
|---|---|---|---|
| 35.1 | `listing_35_01_snippet.txt` | tree | Standard repo layout for CI/CD: `src/`, `.github/workflows/`, `databricks.yml`. |
| 35.2 | `listing_35_02_pyproject.toml` | toml | Project metadata + pinned dev dependencies. |
| 35.3 | `listing_35_03_time_setup_github_repo.txt` | narrative | One-time setup per (repo, workflow, environment). |
| 35.4 | `listing_35_04_github_workflows_deploy_staging.yml` | yaml | `deploy-staging.yml` excerpt — OIDC permissions + Azure login block. |
| 35.5 | `listing_35_05_pr_validate.yml` | yaml | `pr-validate.yml` — bundle validate + lint + unit tests on PR. |
| 35.6 | `listing_35_06_deploy_staging.yml` | yaml | Full `deploy-staging.yml` workflow. |
| 35.7 | `listing_35_07_time_configuration_github_repository.txt` | narrative | GitHub repo UI configuration steps. |
| 35.8 | `listing_35_08_deploy_prod.yml` | yaml | `deploy-prod.yml` — tag-triggered, gated by review. |
| 35.9 | `listing_35_09_rollback_manual_deliberate_runbook.sh` | bash | Deliberate-rollback runbook commands. |
| 35.10 | `listing_35_10_databricks_partial_secret_scope.yml` | yaml | DAB fragment: secret-scope permissions block. |
| 35.11 | `listing_35_11_add_summarise_step_deploy.yml` | yaml | Post-deploy "summarise" step calling the Python script in 35.13. |
| 35.12 | `listing_35_12_dashboard_backing_sql_query.sql` | sql | Two queries against `system.lakeflow.job_run_timeline`. |
| 35.13 | `listing_35_13_post_deploy_verification_script.py` | python | Post-deploy verify — waits for tonight's run, checks Lakehouse Monitoring assessment. |
| 35.14 | `listing_35_14_edit_src_retail_transformations.sh` | bash | Local development loop commands. |
| 35.15 | `listing_35_15_snippet.txt` | narrative | Reviewer comment list. |
| 35.16 | `listing_35_16_retail_platform_lead_reviews.txt` | narrative | Code-review feedback transcript. |
| 35.17 | `listing_35_17_retail_platform_lead_cuts.sh` | bash | Tagging + release-cut commands. |

`_runtime.py` and `_setup_chapter.py` are present but most ch35 listings
don't touch the workspace.

---

## Two real chapter bugs found and fixed in `chapter_35_cicd.docx` + on-disk files

| Listing | Bug | Fix | How surfaced |
|---|---|---|---|
| 35.12 | `system.workflow.job_run_timeline` (twice) | `system.lakeflow.job_run_timeline` | Same Workflows→Lakeflow rename caught in ch33 (§9.x). The chapter prose at p114 also referenced the old name; both fixed. |
| 35.13 | `w.quality_monitors.get_refresh(table_name=..., refresh_id=monitor.latest_monitor_failure_msg)` | `list_refreshes(...)` then `max(refreshes, key=lambda r: r.start_time_ms or 0)`; compare `assessment.state.value` | `MonitorInfo.latest_monitor_failure_msg` is a **string** (the most recent failure message), not an integer refresh ID. The SDK signature is `get_refresh(table_name: str, refresh_id: int)`; passing a message string would TypeError at runtime. The fix uses `list_refreshes` to pick the most recent refresh by `start_time_ms` and compares the state enum's `.value` to `"SUCCESS"`. |

Backup: `../../chapter_35_cicd.precl35fixes.docx.bak`.

---

## Per-listing testability matrix

| # | Tested? | Result | Notes |
|---|---|---|---|
| 35.1, 35.3, 35.7, 35.15, 35.16 | ⊘ | narrative `.txt` | Setup steps / review transcripts, not executable. |
| 35.2 | ✓ | TOML parses | `tomllib.load` clean. |
| 35.4, 35.5, 35.6, 35.8, 35.10, 35.11 | ✓ | YAML parses | All six GitHub Actions / DAB fragments parse via `yaml.safe_load`. End-to-end test requires a GitHub repo with the OIDC federated credentials configured. |
| 35.9, 35.14, 35.17 | ⊘ | bash runbook | Local-edit / rollback commands, manual review only. |
| 35.12 | ⚠ + ✓ after fix | SQL valid | `system.workflow` → `system.lakeflow`. Live query needs USE SCHEMA on `system.lakeflow` (not granted by default). |
| 35.13 | ⚠ + ✓ after fix | AST parses; runtime path now correct | Misused `get_refresh(refresh_id=...)` with a string message; replaced with `list_refreshes` + most-recent pick. Full run needs a Lakehouse Monitor on `main_prod.retail.gold_orders` and a real prod job_id. |

---

## Prerequisites

### 1. Databricks workspace credentials

```bash
export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
export DATABRICKS_TOKEN=dapi...
```

Or `.env`:

```bash
set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
```

### 2. Python environment

```bash
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
pip install databricks-sdk pyyaml
```

### 3. Workspace state expected for an end-to-end run

- `system.lakeflow.*` schema enabled + `USE SCHEMA` grant (needed for 35.12).
- A real `JOB_ID` substituted into `listing_35_13_*.py` (placeholder is `987654321`).
- A Lakehouse Monitor created via DAB on the gold table (35.13 only **reads** it).
- The GitHub repo's OIDC federated credentials configured against the staging
  and prod workspaces (one-time admin task per 35.3 + 35.7).

---

## Running the listings

### YAML + TOML + Python static validation

```bash
cd /Users/riteshmodi/books/new_spark/sparkbook/databricks/v3/code/ch35
python3 -c "
import yaml, tomllib, ast, pathlib
for f in sorted(pathlib.Path('.').glob('listing_35_*.yml')):
    yaml.safe_load_all(open(f).read())
    print('YAML', f.name)
for f in sorted(pathlib.Path('.').glob('listing_35_*.toml')):
    tomllib.load(open(f, 'rb'))
    print('TOML', f.name)
for f in sorted(pathlib.Path('.').glob('listing_35_*.py')):
    ast.parse(open(f).read())
    print('PY  ', f.name)
"
```

### SQL (35.12) against a workspace with `system.lakeflow` access

```sql
SELECT * FROM system.lakeflow.job_run_timeline LIMIT 5;
-- Then run 35.12 verbatim with a real job_id.
```

### Verification script (35.13)

Don't run without substituting the real production `JOB_ID` and confirming
the monitor exists. The script `sys.exit(1)`s the CI pipeline on a single
flaky refresh — design appropriately for your release cadence.

---

## Verified test runs

| Listing | Check | Result | Notes |
|---|---|---|---|
| 35.2 | `tomllib.load` | ✓ | |
| 35.4, 35.5, 35.6, 35.8, 35.10, 35.11 | `yaml.safe_load` | ✓ all six | |
| 35.12 (after fix) | SQL syntax + system-table name | ✓ | Needs USE SCHEMA system.lakeflow to actually execute. |
| 35.13 (after fix) | `ast.parse` + SDK signature check | ✓ | `get_refresh(int)` vs `latest_monitor_failure_msg: str` mismatch resolved. |

See `/Users/riteshmodi/books/new_spark/sparkbook/databricks/DATABRICKS_EXECUTION_LESSONS.md`
for the cross-chapter findings catalog.
