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
  *)
    echo "Usage: $0 {start|stop|delete|info}"
    exit 1
    ;;
esac