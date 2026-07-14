# Bootstrap configuration.
#
# Creates the Azure Storage Account that will hold the Terraform remote
# state for the main configuration (terraform/../*.tf). This solves the
# chicken-and-egg problem of a remote backend: the storage that holds the
# state cannot itself be tracked in that same state, so it lives in its
# own tiny configuration with local state, run once before anything else.
#
# Usage (once, from a Mac/Linux shell or a dedicated CI step):
#   cd terraform/bootstrap
#   terraform init
#   terraform apply
#
# Take note of the outputs: they feed the "backend" block in
# terraform/backend.tf (storage_account_name, container_name, resource
# group). This is the only Terraform state that is kept locally instead
# of remotely, and it is not meant to change often.

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.116"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {}
}

variable "location" {
  description = "Azure region where the Terraform state storage account is created."
  type        = string
  default     = "westeurope"
}

variable "prefix" {
  description = "Naming prefix used for all bootstrap resources."
  type        = string
  default     = "casopractico2"
}

# Storage Account names must be globally unique across all of Azure, so a
# random suffix is appended to the chosen prefix.
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

resource "azurerm_resource_group" "state" {
  name     = "rg-${var.prefix}-tfstate"
  location = var.location
}

resource "azurerm_storage_account" "state" {
  name                     = "st${var.prefix}${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.state.name
  location                 = azurerm_resource_group.state.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"

  # Blob versioning gives us a safety net against accidental state corruption.
  blob_properties {
    versioning_enabled = true
  }
}

resource "azurerm_storage_container" "tfstate" {
  name                  = "tfstate"
  storage_account_name  = azurerm_storage_account.state.name
  container_access_type = "private"
}

output "resource_group_name" {
  description = "Resource group holding the remote state storage account."
  value       = azurerm_resource_group.state.name
}

output "storage_account_name" {
  description = "Storage account name to reference from terraform/backend.tf."
  value       = azurerm_storage_account.state.name
}

output "container_name" {
  description = "Blob container name to reference from terraform/backend.tf."
  value       = azurerm_storage_container.tfstate.name
}
