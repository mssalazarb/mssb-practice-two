# Input variables for the main Terraform configuration. Every variable is
# documented so a reader (or the report) can explain what it controls and why
# a given default was chosen.

variable "prefix" {
  description = "Naming prefix applied to every resource created by this configuration."
  type        = string
  default     = "casopractico2"
}

variable "location" {
  description = "Azure region for all resources. Must support AKS and be reachable within the student subscription's quota."
  type        = string
  default     = "westeurope"
}

variable "admin_username" {
  description = "Administrator username created on the Linux virtual machine."
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key" {
  description = "Contents (not a file path) of the SSH public key used to authenticate to the VM. Ansible (and GitHub Actions) connect using the matching private key."
  type        = string
}

variable "vm_size" {
  description = "VM size for the Podman host. Standard_B1s (1 vCPU) keeps well within the student subscription's 4-vCPU-per-VM-family quota."
  type        = string
  default     = "Standard_B1s"
}

variable "aks_node_vm_size" {
  description = "VM size used by the single AKS worker node. Standard_B2s (2 vCPU) is a different VM family than the Podman VM, so both quotas (per-family and per-region) stay respected."
  type        = string
  default     = "Standard_B2s"
}

variable "aks_node_count" {
  description = "Number of nodes in the AKS default node pool. The assignment only requires a single worker."
  type        = number
  default     = 1
}

variable "acr_sku" {
  description = "SKU of the Azure Container Registry (Basic is enough for this coursework scenario)."
  type        = string
  default     = "Basic"
}

variable "kubernetes_version" {
  description = "Kubernetes version for AKS. Leave null so Azure picks its current default supported version."
  type        = string
  default     = null
}
