# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.18 - Fire the Job, override run_date to today, tail logs.
#
# Extracted from the chapter generator script.

# Fire the Job, override run_date to today, tail logs.
databricks bundle run retail_nightly --target staging \
    --params run_date=2026-04-22

# The command blocks, streaming task logs. Exit 0 on SUCCESS, non-zero on
# FAILED/CANCELED/TIMEDOUT. If it exits non-zero, grab the run_id from
# the output and open the Jobs UI in staging for the full trace.
