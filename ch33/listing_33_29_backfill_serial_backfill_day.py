"""
Chapter 33, Listing 33.29 - backfillserial backfill, one day at a time.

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


# backfill.py: serial backfill, one day at a time.
import datetime
from databricks.sdk import WorkspaceClient
from databricks.sdk.service import jobs

w = WorkspaceClient()
JOB_ID = 123456789

start = datetime.date(2026, 4, 14)
end   = datetime.date(2026, 4, 21)
day   = start
while day <= end:
    run_date = day.isoformat()
    print(f"Firing {run_date}...")
    run = w.jobs.run_now(
        job_id=JOB_ID,
        job_parameters={"run_date": run_date, "region": "ALL"},
    )
    final = w.jobs.wait_get_run_job_terminated_or_skipped(
        run_id=run.run_id,
        timeout=datetime.timedelta(hours=2),
    )
    status = final.state.result_state.value
    print(f"  {run_date}: {status}")
    if status != "SUCCESS":
        raise RuntimeError(f"Backfill stopped at {run_date} with {status}")
    day += datetime.timedelta(days=1)
