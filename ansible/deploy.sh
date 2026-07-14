#!/usr/bin/env bash
#
# Entry point that wires Terraform outputs into an Ansible run: generates
# the inventory ("hosts") for the Podman VM and passes the ACR/kubeconfig
# values needed by both plays (podman-vm.yml and aks-app.yml).
#
# Required environment variables (populated by CI from Terraform outputs
# and GitHub Secrets; see .github/workflows/deploy.yml):
#   VM_PUBLIC_IP          Public IP of the Podman VM (terraform output vm_public_ip)
#   VM_ADMIN_USER          SSH username on the VM (terraform output vm_admin_username)
#   SSH_PRIVATE_KEY_FILE   Path to the private key matching the VM's authorized public key
#   ACR_LOGIN_SERVER       ACR login server (terraform output acr_login_server)
#   ACR_USERNAME           ACR admin username (terraform output acr_admin_username)
#   ACR_PASSWORD           ACR admin password (terraform output acr_admin_password)
#   KUBECONFIG             Path to the AKS kubeconfig file (terraform output aks_kube_config)

set -euo pipefail

: "${VM_PUBLIC_IP:?VM_PUBLIC_IP is required}"
: "${VM_ADMIN_USER:?VM_ADMIN_USER is required}"
: "${SSH_PRIVATE_KEY_FILE:?SSH_PRIVATE_KEY_FILE is required}"
: "${ACR_LOGIN_SERVER:?ACR_LOGIN_SERVER is required}"
: "${ACR_USERNAME:?ACR_USERNAME is required}"
: "${ACR_PASSWORD:?ACR_PASSWORD is required}"
: "${KUBECONFIG:?KUBECONFIG is required}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

echo "Generating Ansible inventory..."
cat > hosts <<EOF
[podman_vm]
vm ansible_host=${VM_PUBLIC_IP} ansible_user=${VM_ADMIN_USER} ansible_ssh_private_key_file=${SSH_PRIVATE_KEY_FILE} ansible_python_interpreter=/usr/bin/python3

[k8s_control]
localhost ansible_connection=local
EOF

echo "Installing required Ansible collections..."
ansible-galaxy collection install -r requirements.yml

echo "Running the playbooks..."
ansible-playbook playbook.yml \
  --extra-vars "acr_login_server=${ACR_LOGIN_SERVER}" \
  --extra-vars "acr_username=${ACR_USERNAME}" \
  --extra-vars "acr_password=${ACR_PASSWORD}" \
  --extra-vars "kubeconfig_path=${KUBECONFIG}"
