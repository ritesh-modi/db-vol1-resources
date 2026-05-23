"""
Chapter 33, Listing 33.37 - ServiceNow: outbound webhook (Business Rule or Flow Designer) POSTs to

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


# ServiceNow: outbound webhook (Business Rule or Flow Designer) POSTs to
# an Azure Function that forwards to Databricks. Direct ServiceNow -> Databricks
# is possible but awkward because ServiceNow cannot easily refresh OAuth tokens;
# using an Azure Function as the trampoline is the clean pattern.

# The Azure Function (Python) that receives from ServiceNow and fires the Job.
import os, requests, azure.functions as func
from databricks.sdk import WorkspaceClient

def main(req: func.HttpRequest) -> func.HttpResponse:
    payload = req.get_json()
    incident_id = payload.get("incident_id")
    if not incident_id:
        return func.HttpResponse("missing incident_id", status_code=400)

    w = WorkspaceClient()  # reads DATABRICKS_HOST + client creds from env
    run = w.jobs.run_now(
        job_id=int(os.environ["DATABRICKS_JOB_ID"]),
        job_parameters={"incident_id": incident_id, "source": "servicenow"},
    )
    return func.HttpResponse(f'{{"run_id": {run.run_id}}}', status_code=200)
