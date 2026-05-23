# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 33, Listing 33.26 - One-time setup: authenticate as yourself (OAuth U2M, Chapter 27 Section 27.3).
#
# Extracted from the chapter generator script.

# One-time setup: authenticate as yourself (OAuth U2M, Chapter 27 Section 27.3).
databricks auth login --host https://adb-<workspace-id>.azuredatabricks.net

# List recent Jobs to get the job_id.
databricks jobs list --limit 20

# Fire a run with a parameter override.
databricks jobs run-now \
    --job-id 123456789 \
    --job-parameters '{"run_date": "2026-04-21", "region": "EMEA"}'
# Returns: {"run_id": 987654321, ...}  -- capture the run_id for subsequent commands.

# Check status of a specific run.
databricks jobs get-run 987654321
# Returns JSON including state.life_cycle_state (PENDING / RUNNING / TERMINATED)
# and state.result_state (SUCCESS / FAILED / CANCELED / SKIPPED).

# List the last 10 runs of a Job (for post-run audit).
databricks jobs list-runs --job-id 123456789 --limit 10

# Cancel a misbehaving run.
databricks jobs cancel-run 987654321
