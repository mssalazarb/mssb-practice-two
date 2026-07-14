# Azure Container Registry and Azure Kubernetes Service, plus the outputs
# consumed by the Docker build/push step and by the Ansible playbooks.

# --- Azure Container Registry ----------------------------------------------
# Public network access + admin credentials satisfy "accessible from the
# Internet" and "access requires authentication". Two image folders
# (webapp/, flaskapp/) are pushed into this same registry by CI.

resource "azurerm_container_registry" "main" {
  name                          = "acr${replace(var.prefix, "-", "")}"
  resource_group_name           = azurerm_resource_group.main.name
  location                      = azurerm_resource_group.main.location
  sku                           = var.acr_sku
  admin_enabled                 = true
  public_network_access_enabled = true
}

# --- Azure Kubernetes Service -----------------------------------------------
# Single worker node, as required. Uses a system-assigned managed identity.

resource "azurerm_kubernetes_cluster" "main" {
  name                = "aks-${var.prefix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  dns_prefix          = "${var.prefix}-aks"
  kubernetes_version  = var.kubernetes_version

  default_node_pool {
    name           = "default"
    node_count     = var.aks_node_count
    vm_size        = var.aks_node_vm_size
    vnet_subnet_id = azurerm_subnet.aks.id
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin = "kubenet"
  }
}

# Grants the AKS kubelet managed identity permission to pull from ACR. This
# is complementary to the explicit imagePullSecret that Ansible configures
# inside the cluster (the assignment explicitly asks for registry
# credentials to be configured, not just relying on this role assignment).
resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id
}

# --- Outputs -----------------------------------------------------------
# Consumed by .github/workflows/deploy.yml to build/push images, generate
# the Ansible inventory, and write the AKS kubeconfig.

output "resource_group_name" {
  description = "Resource group containing every resource created by this configuration."
  value       = azurerm_resource_group.main.name
}

output "acr_login_server" {
  description = "ACR login server (registry hostname) used to tag and push images."
  value       = azurerm_container_registry.main.login_server
}

output "acr_admin_username" {
  description = "ACR admin username, used for docker/podman login."
  value       = azurerm_container_registry.main.admin_username
  sensitive   = true
}

output "acr_admin_password" {
  description = "ACR admin password, used for docker/podman login."
  value       = azurerm_container_registry.main.admin_password
  sensitive   = true
}

output "vm_public_ip" {
  description = "Public IP address of the Podman VM, used both by Ansible and for accessing the web app."
  value       = azurerm_public_ip.vm.ip_address
}

output "vm_admin_username" {
  description = "Admin username configured on the Podman VM."
  value       = var.admin_username
}

output "aks_name" {
  description = "AKS cluster name, used by 'az aks get-credentials'."
  value       = azurerm_kubernetes_cluster.main.name
}

output "aks_resource_group" {
  description = "Resource group of the AKS cluster (same as resource_group_name, kept explicit for CI clarity)."
  value       = azurerm_resource_group.main.name
}

output "aks_kube_config" {
  description = "Raw kubeconfig for the AKS cluster, consumed by the Ansible kubernetes.core.k8s tasks."
  value       = azurerm_kubernetes_cluster.main.kube_config_raw
  sensitive   = true
}
