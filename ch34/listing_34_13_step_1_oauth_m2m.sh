# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.13 - Step 1: OAuth M2M token against Entra (client_credentials grant).
#
# Extracted from the chapter generator script.

# Step 1: OAuth M2M token against Entra (client_credentials grant).
TOKEN=$(curl -s -X POST \
    "https://login.microsoftonline.com/${AZURE_TENANT_ID}/oauth2/v2.0/token" \
    -d "grant_type=client_credentials" \
    -d "client_id=${DATABRICKS_CLIENT_ID}" \
    -d "client_secret=${DATABRICKS_CLIENT_SECRET}" \
    -d "scope=https://azuredatabricks.net/.default" \
    | jq -r '.access_token')

# Step 2: call the REST endpoint with the Bearer token.
curl -s \
    "https://adb-WS.azuredatabricks.net/api/2.1/unity-catalog/catalogs" \
    -H "Authorization: Bearer ${TOKEN}" \
    | jq '.catalogs[] | {name, owner, created_at}'

# Step 3: a more complex POST, creating a new schema under main_prod.
curl -s -X POST \
    "https://adb-WS.azuredatabricks.net/api/2.1/unity-catalog/schemas" \
    -H "Authorization: Bearer ${TOKEN}" \
    -H "Content-Type: application/json" \
    --data '{
        "name":         "retail_ops",
        "catalog_name": "main_prod",
        "comment":      "Operational tables for the retail pipeline",
        "properties":   {"owner_team": "retail-data-eng"}
    }'

# Step 4: pagination. List endpoints return a next_page_token when output
# is truncated. Loop until it is empty.
NEXT=""
while true; do
    RESP=$(curl -s \
        "https://adb-WS.azuredatabricks.net/api/2.1/jobs/list?limit=100&page_token=${NEXT}" \
        -H "Authorization: Bearer ${TOKEN}")
    echo "${RESP}" | jq '.jobs[]'
    NEXT=$(echo "${RESP}" | jq -r '.next_page_token // empty')
    [ -z "${NEXT}" ] && break
done
