# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 33, Listing 33.15 - External REST caller fires the Job with run-time parameters.
#
# Extracted from the chapter generator script.

# External REST caller fires the Job with run-time parameters.
# The Job definition does not need any special trigger block; Lakeflow accepts
# run-now API calls on every Job unless the caller lacks permission.

# curl example (uses an OAuth M2M token from Chapter 27).
curl -X POST \
  "https://adb-<workspace>.azuredatabricks.net/api/2.1/jobs/run-now" \
  -H "Authorization: Bearer ${DATABRICKS_OAUTH_TOKEN}" \
  -H "Content-Type: application/json" \
  --data '{
    "job_id": 123456789,
    "job_parameters": {
      "run_date": "2026-04-22",
      "region":   "EMEA"
    }
  }'
