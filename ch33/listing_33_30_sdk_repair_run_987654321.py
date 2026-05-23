"""
Chapter 33, Listing 33.30 - SDK: repair run 987654321, re-run only the failed task and its downstream.

Extracted from the chapter generator script.
Deploy / run inside a Databricks workspace; outside Databricks the
_runtime shim provides local fallbacks so this file still imports.

TIER B: runs end-to-end with Databricks credentials set and the
chapter-level bootstrap executed first (this file runs it).

Prerequisites:
    export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
    export DATABRICKS_TOKEN=dapi...
    pip install pyspark databricks-sdk

NOTE: this listing provisions or calls managed cloud resources
(endpoints, monitors, feature tables, vector indexes, or similar).
Expect cost for anything long-lived; clean up after use.
"""

from _setup_chapter import bootstrap
bootstrap()  # create catalogs, schemas, and sample tables this chapter uses


# SDK: repair run 987654321, re-run only the failed task and its downstream.
from databricks.sdk import WorkspaceClient

w = WorkspaceClient()

repair_run = w.jobs.repair_run(
    run_id=987654321,
    # Which tasks to re-run. By default, Lakeflow retries the failed + downstream.
    # To force-rerun a specific task, include it explicitly.
    rerun_tasks=["quality_check", "refresh_dashboards"],
    # Optional: override parameters for this repair attempt.
    job_parameters={"run_date": "2026-04-21", "pii_threshold": "5"},
)
print(f"Repair attempt started: run_id={repair_run.repair_id}")

# CLI equivalent.
# databricks jobs repair-run 987654321 \
#     --rerun-tasks '["quality_check","refresh_dashboards"]' \
#     --job-parameters '{"run_date":"2026-04-21"}'

# REST equivalent: POST /api/2.1/jobs/runs/repair
#   { "run_id": 987654321, "rerun_tasks": [...], "job_parameters": {...} }
