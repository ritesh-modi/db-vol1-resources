# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 27, Listing 27.3 - Prerequisite: the Key Vault exists and the Databricks workspace's
#
# Extracted from the chapter generator script.

# Prerequisite: the Key Vault exists and the Databricks workspace's
# managed identity has Key Vault Secrets User role on it.
# (Granted once via Azure IAM on the Vault resource.)

# Step 1, admin creates a secret-scope pointer in Databricks to the Vault.
databricks secrets create-scope prod-sp \
    --scope-backend-type AZURE_KEYVAULT \
    --backend-azure-keyvault '{
        "resource_id": "/subscriptions/AAAA/resourceGroups/retail-rg/providers/Microsoft.KeyVault/vaults/retailprodkv",
        "dns_name":    "https://retailprodkv.vault.azure.net/"
    }'

# Step 2, admin populates the secret INSIDE the Vault (not Databricks).
# Done through az cli, the Azure portal, or a rotation policy. This is the
# value dbutils.secrets.get(...) will return from inside a notebook.
az keyvault secret set \
    --vault-name retailprodkv \
    --name retail-etl-client-secret \
    --value "xxxxxxxxxxxxxxxxxxxx"

# Step 3, admin grants the SP (or group) read access on the Databricks scope.
# Entra IAM on the Vault still applies; the Databricks ACL is the second gate.
databricks secrets put-acl prod-sp \
    --principal sp-retail-etl-prod \
    --permission READ

# Step 4, verify from a notebook.
# > value = dbutils.secrets.get("prod-sp", "retail-etl-client-secret")
# > print(len(value))      # prints the length; the value is redacted.
