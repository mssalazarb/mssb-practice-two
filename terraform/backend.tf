# Remote state backend (Azure Storage Account), created once by
# terraform/bootstrap/. This block is intentionally left as a *partial*
# backend configuration: the actual values (which include a per-deployment
# random storage account name) are supplied at `terraform init` time via
# -backend-config, so no per-student value needs to be hardcoded or
# committed to the repository.
#
# Local usage example:
#   terraform init \
#     -backend-config="resource_group_name=rg-casopractico2-tfstate" \
#     -backend-config="storage_account_name=<from bootstrap output>" \
#     -backend-config="container_name=tfstate" \
#     -backend-config="key=casopractico2.tfstate"
#
# In CI (.github/workflows/deploy.yml) these same values are passed in from
# GitHub Secrets/variables.
terraform {
  backend "azurerm" {}
}
