"""
Chapter 34, Listing 34.12 - archive_stale_jobsweekly sweep to retire jobs unused for 30 days.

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

from _runtime import spark  # injected by Databricks in production

from _setup_chapter import bootstrap
bootstrap()  # create catalogs, schemas, and sample tables this chapter uses

# archive_stale_jobs.py: weekly sweep to retire jobs unused for 30 days.
import datetime, json
from databricks.sdk import WorkspaceClient
from databricks.sdk.service import jobs
from pyspark.sql import SparkSession

w = WorkspaceClient()                         # picks up auth from env / config
spark = SparkSession.builder.getOrCreate()

STALE_DAYS = 30
cutoff = datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=STALE_DAYS)

archived = []
for job in w.jobs.list():                     # auto-paginates
    # Find the most recent run (none is fine: a Job can have never run).
    runs = list(w.jobs.list_runs(job_id=job.job_id, limit=1))
    last_end_epoch = runs[0].end_time if runs else 0
    last_end = datetime.datetime.fromtimestamp(last_end_epoch / 1000, tz=datetime.timezone.utc)

    if last_end < cutoff:
        # Save the full Job definition before deletion (for archive table).
        definition = w.jobs.get(job.job_id).as_dict()
        archived.append({
            "job_id":        job.job_id,
            "name":          job.settings.name,
            "last_run_ts":   last_end.isoformat(),
            "definition":    json.dumps(definition),
            "archived_at":   datetime.datetime.now(datetime.timezone.utc).isoformat(),
        })
        # Destructive: delete. Gated by the stale-days filter; still, log it first.
        print(f"Archiving job_id={job.job_id} name={job.settings.name}")
        w.jobs.delete(job_id=job.job_id)

# Persist the archive records to a Delta table so we can un-archive if needed.
if archived:
    df = spark.createDataFrame(archived)
    (df.write
       .format("delta")
       .mode("append")
       .saveAsTable("ops.archived_jobs"))

print(f"Archived {len(archived)} jobs.")
