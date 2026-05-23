# DEPLOY WITH: cd terraform/ && terraform init && terraform plan && terraform apply
#
# Chapter 34, Listing 34.14 - retail-platform/main.tf
#
# Extracted from the chapter generator script.

# retail-platform/main.tf
# Minimal Terraform for the platform layer: catalog, schemas, SP, grants.

terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.50"
    }
  }
  backend "azurerm" {                            # remote state in Azure
    resource_group_name  = "rg-tfstate-prod"
    storage_account_name = "sttfstateprod"
    container_name       = "tfstate"
    key                  = "retail-platform.tfstate"
  }
}

provider "databricks" {
  host = var.workspace_host                     # "https://adb-PROD_WS.azuredatabricks.net"
}

# Account-level service principal for the retail bundle's run_as identity.
resource "databricks_service_principal" "retail_etl" {
  display_name   = "sp-retail-etl-prod"
  allow_cluster_create = true
  allow_instance_pool_create = false
}

# Unity Catalog, owned by the retail-platform team.
resource "databricks_catalog" "main_prod" {
  name    = "main_prod"
  comment = "Production UC catalog for retail analytics"
  owner   = "retail-platform@corp.com"
  properties = {
    "environment" = "prod"
    "owner_team"  = "retail-platform"
  }
}

# Grant the bundle's SP USE CATALOG + CREATE SCHEMA.
resource "databricks_grants" "retail_etl_on_main_prod" {
  catalog = databricks_catalog.main_prod.name
  grant {
    principal  = databricks_service_principal.retail_etl.application_id
    privileges = ["USE_CATALOG", "CREATE_SCHEMA"]
  }
}
