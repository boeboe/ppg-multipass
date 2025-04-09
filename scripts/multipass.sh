#!/usr/bin/env bash
#
# Helper script to manage a local Multipass Ubuntu cluster setup.
# Usage:
#   ./multipass.sh start   # Launches and configures the VMs
#   ./multipass.sh stop    # Stops the VMs
#   ./multipass.sh delete  # Deletes and purges the VMs
#

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/env.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/print.sh"

set -euo pipefail

# Ensure multipass is installed
if ! command -v multipass &> /dev/null; then
  print_error "Multipass not installed. Please install it first: https://multipass.run/"
  exit 1
fi

#######################################
# Start and configure the cluster VMs.
# Launches each VM if it doesn't already exist.
#######################################
start_cluster() {
  print_info "Bootstrapping Ubuntu ${CLUSTER_VM_IMAGE} machines using default Multipass network..."

  for CLUSTER_VM in "${CLUSTER_VM_NAMES[@]}"; do
    if multipass info "${CLUSTER_VM}" &> /dev/null; then
      print_warning "${CLUSTER_VM} already exists. Skipping..."
    else
      print_info "Launching ${CLUSTER_VM} with ${CLUSTER_VM_MEMORY} RAM..."
      multipass launch \
        --name "${CLUSTER_VM}" \
        --memory "${CLUSTER_VM_MEMORY}" \
        --disk "${CLUSTER_VM_DISK}" \
        --cpus "${CLUSTER_VM_CPUS}" \
        --cloud-init ./cloud-init.yaml \
        "${CLUSTER_VM_IMAGE}"
    fi
  done

  print_success "All VMs ready."
  print_info "IP addresses:"
  for CLUSTER_VM in "${CLUSTER_VM_NAMES[@]}"; do
    CLUSTER_IP=$(multipass info "${CLUSTER_VM}" | awk '/IPv4/ { print $2 }')
    print_info "  ${CLUSTER_VM}: ${CLUSTER_IP}"
  done
}

#######################################
# Stops the cluster VMs.
#######################################
stop_cluster() {
  print_info "Stopping cluster VMs..."
  for CLUSTER_VM in "${CLUSTER_VM_NAMES[@]}"; do
    if multipass info "${CLUSTER_VM}" &> /dev/null; then
      print_info "Stopping ${CLUSTER_VM}..."
      multipass stop "${CLUSTER_VM}"
    else
      print_warning "${CLUSTER_VM} does not exist. Skipping..."
    fi
  done
  print_success "All VMs stopped."
}

#######################################
# Deletes and purges the cluster VMs.
# Stops, deletes, and removes cached data.
#######################################
delete_cluster() {
  print_info "Deleting cluster VMs..."
  for CLUSTER_VM in "${CLUSTER_VM_NAMES[@]}"; do
    if multipass info "${CLUSTER_VM}" &> /dev/null; then
      print_info "Stopping ${CLUSTER_VM}..."
      multipass stop "${CLUSTER_VM}"
      print_info "Deleting ${CLUSTER_VM}..."
      multipass delete "${CLUSTER_VM}"
    else
      print_warning "${CLUSTER_VM} does not exist. Skipping..."
    fi
  done

  print_info "Purging unused VM data..."
  multipass purge

  print_success "Cluster VMs deleted and data purged."
}

# --- Command Dispatcher ---
case "${1:-}" in
  start)
    start_cluster
    ;;
  stop)
    stop_cluster
    ;;
  delete)
    delete_cluster
    ;;
  *)
    echo "Usage: $0 {start|stop|delete}"
    exit 1
    ;;
esac