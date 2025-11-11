#!/usr/bin/env bash
#
# Script to manage the edgenode VM.
# Usage:
#   ./edgenode.sh start   # Launches and configures the edgenode VM
#   ./edgenode.sh stop    # Stops the edgenode VM
#   ./edgenode.sh delete  # Deletes and purges the edgenode VM
#

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
INFRA_DIR=$(realpath "${SCRIPTS_DIR}/../infra/edgenode")
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/env.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/libs/print.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/libs/multipass.sh"

set -euo pipefail

# Check required environment variables
required_vars=(EDGE_VM_NAME EDGE_VM_MEMORY EDGE_VM_DISK EDGE_VM_CPUS EDGE_VM_IMAGE)
for var in "${required_vars[@]}"; do
  if [[ -z "${!var:-}" ]]; then
    echo "Error: Environment variable '${var}' is not set."
    exit 1
  fi
done

#######################################
# Starts and configures the edgenode VM.
#######################################
function start_edgenode() {
  print_info "Starting edgenode VM..."
  ensure_vm_running "${EDGE_VM_NAME}" "${EDGE_VM_MEMORY}" "${EDGE_VM_DISK}" "${EDGE_VM_CPUS}" \
    "${EDGE_VM_IMAGE}" "${INFRA_DIR}/cloud-init.yml"
  print_success "edgenode ready."
}

#######################################
# Stops the edgenode VM.
#######################################
function stop_edgenode() {
  print_info "Stopping edgenode VM..."
  stop_vm "${EDGE_VM_NAME}"
  print_success "edgenode stopped."
}

#######################################
# Deletes and purges the edgenode VM.
#######################################
function delete_edgenode() {
  print_info "Deleting edgenode VM..."
  delete_vm "${EDGE_VM_NAME}"
  print_success "Clusternode VMs deleted."
}

#######################################
# Prints information about the edgenode VM.
#######################################
function info_edgenode() {
  local state
  state=$(multipass info "${EDGE_VM_NAME}" 2>/dev/null | awk '/State/ { print $2 }' || echo "not found")
  if [[ "${state}" != "Running" ]]; then
    print_warning "Edgenode VM '${EDGE_VM_NAME}' is not running (state: ${state})."
  else
    print_info "Edgenode IP address:"
    local ip
    ip=$(get_ip_vm "${EDGE_VM_NAME}")
    print_info "  ${EDGE_VM_NAME}: ${ip}"
  fi
}

# --- Command Dispatcher ---
case "${1:-}" in
  start)
    start_edgenode
    ;;
  stop)
    stop_edgenode
    ;;
  delete)
    delete_edgenode
    ;;
  info)
    info_edgenode
    ;;
  *)
    echo "Usage: $0 {start|stop|delete|info}"
    exit 1
    ;;
esac