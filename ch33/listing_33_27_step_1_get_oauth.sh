# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 33, Listing 33.27 - Step 1: get an OAuth M2M token from Entra (Chapter 27 Section 27.3).
#
# Extracted from the chapter generator script.

# Step 1: get an OAuth M2M token from Entra (Chapter 27 Section 27.3).
# AZURE_TENANT_ID, DATABRICKS_CLIENT_ID, DATABRICKS_CLIENT_SECRET from env / Key Vault.
TOKEN=$(curl -s -X POST \
    "https://login.microsoftonline.com/${AZURE_TENANT_ID}/oauth2/v2.0/token" \
    -d "grant_type=client_credentials" \
    -d "client_id=${DATABRICKS_CLIENT_ID}" \
    -d "client_secret=${DATABRICKS_CLIENT_SECRET}" \
    -d "scope=https://azuredatabricks.net/.default" \
    | jq -r '.access_token')

# Step 2: fire a Job run with parameters.
RUN_ID=$(curl -s -X POST \
    "https://adb-<workspace-id>.azuredatabricks.net/api/2.1/jobs/run-now" \
    -H "Authorization: Bearer ${TOKEN}" \
    -H "Content-Type: application/json" \
    --data '{
        "job_id": 123456789,
        "job_parameters": {
            "run_date": "2026-04-21",
            "region":   "EMEA"
        }
    }' | jq -r '.run_id')
echo "Started run ${RUN_ID}"

# Step 3: poll until the run reaches a terminal state.
while true; do
    STATE=$(curl -s \
        "https://adb-<workspace-id>.azuredatabricks.net/api/2.1/jobs/runs/get?run_id=${RUN_ID}" \
        -H "Authorization: Bearer ${TOKEN}" \
        | jq -r '.state.life_cycle_state')
    echo "Current state: ${STATE}"
    if [ "${STATE}" = "TERMINATED" ] || [ "${STATE}" = "INTERNAL_ERROR" ]; then
        break
    fi
    sleep 30   # back off 30 seconds between polls
done

# Step 4: read the result.
RESULT=$(curl -s \
    "https://adb-<workspace-id>.azuredatabricks.net/api/2.1/jobs/runs/get?run_id=${RUN_ID}" \
    -H "Authorization: Bearer ${TOKEN}" \
    | jq -r '.state.result_state')
echo "Final result: ${RESULT}"
[ "${RESULT}" = "SUCCESS" ] || exit 1
