# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 33, Listing 33.31 - CLI: fire-and-forget cancel.
#
# Extracted from the chapter generator script.

# CLI: fire-and-forget cancel.
databricks jobs cancel-run 987654321

# SDK: cancel and wait for the run to finish terminating.
from databricks.sdk import WorkspaceClient
w = WorkspaceClient()
w.jobs.cancel_run_and_wait(run_id=987654321)

# REST: POST /api/2.1/jobs/runs/cancel with {"run_id": 987654321}
curl -X POST \
    "https://adb-<workspace-id>.azuredatabricks.net/api/2.1/jobs/runs/cancel" \
    -H "Authorization: Bearer ${TOKEN}" \
    -H "Content-Type: application/json" \
    --data '{"run_id": 987654321}'
