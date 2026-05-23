"""
Chapter 35, Listing 35.13 - A post-deploy verification script the deploy-prod workflow runs.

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


# A post-deploy verification script the deploy-prod workflow runs.
# It waits for tonight's scheduled run to complete, then checks the
# Lakehouse Monitoring assessment for main_prod.retail.gold_orders.

from databricks.sdk import WorkspaceClient
import datetime, time, sys

w = WorkspaceClient()
JOB_ID   = 987654321
GOLD_TBL = "main_prod.retail.gold_orders"

# 1. Wait for tonight's run (fires at 02:00 UTC) to finish.
deadline = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=4)
while True:
    runs = list(w.jobs.list_runs(job_id=JOB_ID, limit=1))
    if runs and runs[0].state and runs[0].state.result_state:
        state = runs[0].state.result_state.value
        if state == "SUCCESS":
            print(f"Tonight's run succeeded: run_id={runs[0].run_id}")
            break
        elif state in ("FAILED", "CANCELED", "TIMEDOUT"):
            print(f"Tonight's run ended with {state}; failing verify.")
            sys.exit(1)
    if datetime.datetime.now(datetime.timezone.utc) > deadline:
        print("Timed out waiting for tonight's run."); sys.exit(1)
    time.sleep(60)

# 2. Ask Lakehouse Monitoring for the latest assessment on the gold table.
#    The monitor was created separately via DAB; here we only READ it.
monitor = w.quality_monitors.get(table_name=GOLD_TBL)
refreshes = (w.quality_monitors.list_refreshes(table_name=GOLD_TBL).refreshes) or []
if not refreshes:
    print(f"No monitor refreshes yet for {GOLD_TBL}; cannot verify."); sys.exit(1)
assessment = max(refreshes, key=lambda r: r.start_time_ms or 0)

if assessment.state.value != "SUCCESS":
    print(f"Monitor FAILED for {GOLD_TBL}: {assessment.message}")
    sys.exit(1)

print(f"Monitor green for {GOLD_TBL}. Pipeline healthy post-deploy.")
