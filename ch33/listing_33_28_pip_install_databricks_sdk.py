"""
Chapter 33, Listing 33.28 - pip install databricks-sdk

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


# pip install databricks-sdk
import datetime
from databricks.sdk import WorkspaceClient
from databricks.sdk.service import jobs

# Auth: SDK picks up OAuth from env (DATABRICKS_CLIENT_ID / SECRET / HOST)
# or from the standard ~/.databrickscfg profile. No manual token exchange.
w = WorkspaceClient()

# Fire the Job with parameters.
run = w.jobs.run_now(
    job_id=123456789,
    job_parameters={"run_date": "2026-04-21", "region": "EMEA"},
)
print(f"Started run_id={run.run_id}")

# Wait for termination (built-in poll loop with exponential backoff).
# Returns a typed Run object; raises on timeout.
final = w.jobs.wait_get_run_job_terminated_or_skipped(
    run_id=run.run_id,
    timeout=datetime.timedelta(hours=2),
)

# Inspect the outcome.
print(f"Final state: {final.state.result_state.value}")
if final.state.result_state != jobs.RunResultState.SUCCESS:
    # Collect per-task detail for the CI log.
    for task_run in final.tasks:
        print(f"  {task_run.task_key}: {task_run.state.result_state.value}")
    raise RuntimeError(f"Job run {run.run_id} finished with {final.state.result_state.value}")

print("Job succeeded.")
