# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 27, Listing 27.8 - Create the scope (one-time admin action).
#
# Extracted from the chapter generator script.

# Create the scope (one-time admin action).
databricks secrets create-scope prod-retail-etl \
    --scope-backend-type AZURE_KEYVAULT \
    --backend-azure-keyvault '{
        "resource_id": "/subscriptions/AAAA/resourceGroups/retail-rg/providers/Microsoft.KeyVault/vaults/retailprodkv",
        "dns_name":    "https://retailprodkv.vault.azure.net/"
    }'

# Put the password into the Vault (rotation happens here forever after).
az keyvault secret set \
    --vault-name retailprodkv \
    --name retail-ops-pg-password \
    --value "<the actual password>"

# Grant the SP read access on the Databricks scope.
databricks secrets put-acl prod-retail-etl \
    --principal sp-retail-etl-prod \
    --permission READ
