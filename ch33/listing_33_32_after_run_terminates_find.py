"""
Chapter 33, Listing 33.32 - After the run terminates, find the task_run_id for the task you care about.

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


from databricks.sdk import WorkspaceClient
w = WorkspaceClient()

# After the run terminates, find the task_run_id for the task you care about.
run = w.jobs.get_run(run_id=987654321)
for task_run in run.tasks:
    if task_run.task_key == "count_partner_rows":
        output = w.jobs.get_run_output(run_id=task_run.run_id)
        # output.notebook_output.result is the string passed to dbutils.notebook.exit()
        rows_loaded = int(output.notebook_output.result)
        print(f"Partner sent {rows_loaded} rows")
        break

# Equivalent via CLI:
# databricks jobs get-run-output --run-id <TASK-run-id>
# (uses the TASK's run_id, not the JOB's run_id; easy to confuse)
