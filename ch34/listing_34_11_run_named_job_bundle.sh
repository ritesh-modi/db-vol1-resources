# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.11 - Run a named Job from the bundle against the dev target.
#
# Extracted from the chapter generator script.

# Run a named Job from the bundle against the dev target.
databricks bundle run retail_nightly --target dev

# The command:
#   1. resolves retail_nightly to its deployed job_id in the dev workspace;
#   2. calls POST /jobs/run-now with the Job's default parameters;
#   3. tails the run's output (task logs, status updates);
#   4. exits with the Job's final status (0 on SUCCESS, non-zero otherwise).

# Run with parameter overrides (same shape as `databricks jobs run-now`).
databricks bundle run retail_nightly --target dev \
    --params run_date=2026-04-21,region=EMEA

# Run a pipeline resource instead of a job.
databricks bundle run retail_silver_pipeline --target dev

# Destroy: remove every resource the bundle owns in this target.
# CAUTION: destructive. Use on dev; never run against staging or prod from
# a laptop.
databricks bundle destroy --target dev

# Preview what destroy WOULD remove without actually removing it.
databricks bundle destroy --target dev --preview
