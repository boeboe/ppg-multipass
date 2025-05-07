#!/usr/bin/env bash
#
# Script to manage the clusternode VMs.
# Usage:
#   ./clusternode.sh start   # Launches and configures the clusternode VMs
#   ./clusternode.sh stop    # Stops the clusternode VMs
#   ./clusternode.sh delete  # Deletes and purges the clusternode VMs
#

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
INFRA_DIR=$(realpath "${SCRIPTS_DIR}/../infra/clusternode")
OUTPUT_DIR=$(realpath "${SCRIPTS_DIR}/../output")
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/env.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/libs/print.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/libs/multipass.sh"

set -euo pipefail

#######################################
# Starts and configures the clusternode VMs.
#######################################
function start_clusternodes() {
  print_info "Starting clusternode VMs..."
  for NAME in "${CLUSTER_VM_NAMES[@]}"; do
    ensure_vm_running "${NAME}" "${CLUSTER_VM_MEMORY}" "${CLUSTER_VM_DISK}" "${CLUSTER_VM_CPUS}" \
      "${CLUSTER_VM_IMAGE}" "${INFRA_DIR}/cloud-init.yml"
  done
  print_success "All clusternode VMs ready."
}

#######################################
# Stops the clusternode VMs.
#######################################
function stop_clusternodes() {
  print_info "Stopping clusternode VMs..."
  for NAME in "${CLUSTER_VM_NAMES[@]}"; do
    stop_vm "${NAME}"
  done
  print_success "All clusternode VMs stopped."
}

#######################################
# Deletes and purges the clusternode VMs.
#######################################
function delete_clusternodes() {
  print_info "Deleting clusternode VMs..."
  for NAME in "${CLUSTER_VM_NAMES[@]}"; do
    delete_vm "${NAME}"
  done
  print_success "Clusternode VMs deleted."
}

#######################################
# Prints information about the clusternode VMs.
# Checks if each VM is running before printing IP, otherwise prints an error.
#######################################
function info_clusternodes() {
  for name in "${CLUSTER_VM_NAMES[@]}"; do
    local state ip
    state=$(multipass info "${name}" 2>/dev/null | awk '/State/ { print $2 }' || echo "not found")
    if [[ "${state}" != "Running" ]]; then
      print_warning "Clusternode VM '${name}' is not running (state: ${state})."
    else
      print_info "Clusternode IP addresses:"
      ip=$(multipass info "${name}" | awk '/IPv4/ { print $2 }')
      print_info "  ${name}: ${ip}"
    fi
  done
}

#######################################
# Generates a deployment configuration for the clusternode VMs.
#######################################
function generate_deployment() {
  print_info "Generating deployment configuration..."
  local template_file="${SCRIPTS_DIR}/${CLUSTER_DEPLOYMENT_TEMPLATE}"
  local output_file="${OUTPUT_DIR}/deployment.json"

  if [[ ! -f "${template_file}" ]]; then
    print_error "Template file '${template_file}' not found."
    exit 1
  fi

  local VM_NODE1_NAME VM_NODE1_IP VM_NODE2_NAME VM_NODE2_IP VM_NODE3_NAME VM_NODE3_IP
  case "${CLUSTER_CONFIG}" in
    singlenode)
      VM_NODE1_NAME="${CLUSTER_VM_NAMES[0]}"
      VM_NODE1_IP=$(multipass info "${CLUSTER_VM_NAMES[0]}" | awk '/IPv4/ { print $2 }')
      ;;
    doublenode)
      VM_NODE1_NAME="${CLUSTER_VM_NAMES[0]}"
      VM_NODE2_NAME="${CLUSTER_VM_NAMES[1]}"
      VM_NODE1_IP=$(multipass info "${CLUSTER_VM_NAMES[0]}" | awk '/IPv4/ { print $2 }')
      VM_NODE2_IP=$(multipass info "${CLUSTER_VM_NAMES[1]}" | awk '/IPv4/ { print $2 }')
      ;;
    triplenode)
      VM_NODE1_NAME="${CLUSTER_VM_NAMES[0]}"
      VM_NODE2_NAME="${CLUSTER_VM_NAMES[1]}"
      VM_NODE3_NAME="${CLUSTER_VM_NAMES[2]}"
      VM_NODE1_IP=$(multipass info "${CLUSTER_VM_NAMES[0]}" | awk '/IPv4/ { print $2 }')
      VM_NODE2_IP=$(multipass info "${CLUSTER_VM_NAMES[1]}" | awk '/IPv4/ { print $2 }')
      VM_NODE3_IP=$(multipass info "${CLUSTER_VM_NAMES[2]}" | awk '/IPv4/ { print $2 }')
      ;;
    *)
      print_error "Unknown CLUSTER_CONFIG: ${CLUSTER_CONFIG}"
      exit 1
      ;;
  esac

  export VM_NODE1_NAME VM_NODE1_IP VM_NODE2_NAME VM_NODE2_IP VM_NODE3_NAME VM_NODE3_IP
  export NEXUS_USERNAME NEXUS_PASSWORD NEXUS_HELM_REPO_URL
  envsubst < "${template_file}" > "${output_file}"
  print_success "Deployment configuration generated at '${output_file}'."
}

#######################################
# Patches the clusternode VMs.
#######################################
function patch_clusternodes() {
  print_info "Patching clusternode VMs..."

  print_info "Generating containerd nexus configuration..."
  local template_file="${SCRIPTS_DIR}/templates/containerd-template-patch.toml"
  local output_file="${OUTPUT_DIR}/containerd-template-patch.toml"
  local containerd_config_file="/var/snap/microk8s/current/args/containerd-template.toml"
  local MARKER_TEXT="Patch for nexus repository"

  if [[ ! -f "${template_file}" ]]; then
    print_error "Template file '${template_file}' not found."
    exit 1
  fi

  export NEXUS_USERNAME NEXUS_PASSWORD NEXUS_DOCKER_URL MARKER_TEXT
  envsubst < "${template_file}" > "${output_file}"
  print_success "Containerd nexus configuration generated at '${output_file}'."

  for name in "${CLUSTER_VM_NAMES[@]}"; do
    multipass transfer "${output_file}" "${name}:/tmp/containerd-template-patch.toml"
    multipass exec "${name}" -- bash -c "sudo cp /tmp/containerd-template-patch.toml ${containerd_config_file}"
    multipass exec "${name}" -- bash -c "if ! grep -q '${MARKER_TEXT}' ${containerd_config_file}; then sudo tee -a ${containerd_config_file} < /tmp/containerd-template-patch.toml > /dev/null; else echo 'Patch already present. Skipping.'; fi"
    multipass exec "${name}" -- bash -c "sudo systemctl restart snap.microk8s.daemon-containerd"
  done
  print_success "Containerd nexus configuration applied to clusternode VMs."

  print_info "Copying kubectl configuration..."
  local microk8s_config_file="/var/snap/microk8s/current/credentials/client.config"
  local kubectl_config_dir="/home/ubuntu/.kube"
  multipass exec "${name}" -- bash -c  "mkdir -p ${kubectl_config_dir}"
  multipass exec "${name}" -- bash -c  "sudo cp ${microk8s_config_file} ${kubectl_config_dir}/config"
  multipass exec "${name}" -- bash -c  "sudo chown -R ubuntu:ubuntu ${kubectl_config_dir}"
  multipass exec "${name}" -- bash -c  "sudo usermod -a -G microk8s ubuntu"
  print_success "Kubectl configuration copied on clusternode VMs."

  print_success "Clusternode VMs patched."
}


# --- Command Dispatcher ---
case "${1:-}" in
  start)
    start_clusternodes
    ;;
  stop)
    stop_clusternodes
    ;;
  delete)
    delete_clusternodes
    ;;
  info)
    info_clusternodes
    ;;
  deployment)
    generate_deployment
    ;;
  patch)
    patch_clusternodes
    ;;
  *)
    echo "Usage: $0 {start|stop|delete|info|deployment|patch}"
    exit 1
    ;;
esac