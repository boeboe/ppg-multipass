#!/usr/bin/env bash
#
# Script to manage the alphanode VM.
# Usage:
#   ./alphanode.sh start   # Launches and configures the alphanode VM
#   ./alphanode.sh stop    # Stops the alphanode VM
#   ./alphanode.sh delete  # Deletes and purges the alphanode VM
#

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
INFRA_DIR=$(realpath "${SCRIPTS_DIR}/../infra/alphanode")
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/env.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/libs/print.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/libs/multipass.sh"

set -euo pipefail

# Check required environment variables
required_vars=(ALPHA_VM_NAME ALPHA_VM_MEMORY ALPHA_VM_DISK ALPHA_VM_CPUS ALPHA_VM_IMAGE)
for var in "${required_vars[@]}"; do
  if [[ -z "${!var:-}" ]]; then
    echo "Error: Environment variable '${var}' is not set."
    exit 1
  fi
done

#######################################
# Starts and configures the alphanode VM.
#######################################
function start_alphanode() {
  print_info "Starting alphanode VM..."
  ensure_vm_running "${ALPHA_VM_NAME}" "${ALPHA_VM_MEMORY}" "${ALPHA_VM_DISK}" "${ALPHA_VM_CPUS}" \
    "${ALPHA_VM_IMAGE}" "${INFRA_DIR}/cloud-init.yml"
  print_success "Alphanode ready."
}

#######################################
# Stops the alphanode VM.
#######################################
function stop_alphanode() {
  print_info "Stopping alphanode VM..."
  stop_vm "${ALPHA_VM_NAME}"
  print_success "Alphanode stopped."
}

#######################################
# Deletes and purges the alphanode VM.
#######################################
function delete_alphanode() {
  print_info "Deleting alphanode VM..."
  delete_vm "${ALPHA_VM_NAME}"
  print_success "Clusternode VMs deleted."
}

#######################################
# Prints information about the alphanode VM.
#######################################
function info_alphanode() {
  local state
  state=$(multipass info "${ALPHA_VM_NAME}" 2>/dev/null | awk '/State/ { print $2 }' || echo "not found")
  if [[ "${state}" != "Running" ]]; then
    print_warning "Alphanode VM '${ALPHA_VM_NAME}' is not running (state: ${state})."
  else
    print_info "Alphanode IP address:"
    local ip
    ip=$(get_ip_vm "${ALPHA_VM_NAME}")
    print_info "  ${ALPHA_VM_NAME}: ${ip}"
  fi
}

#######################################
# Copies roadrunner to the alphanode VM.
#######################################
function copy_roadrunner() {
  print_info "Copying roadrunner binary to alphanode..."
  multipass transfer -r "${INFRA_DIR}/roadrunner" "${ALPHA_VM_NAME}:/home/ubuntu/roadrunner"
  print_success "Roadrunner copied to alphanode."
}

# --- Command Dispatcher ---
case "${1:-}" in
  start)
    start_alphanode
    ;;
  stop)
    stop_alphanode
    ;;
  delete)
    delete_alphanode
    ;;
  info)
    info_alphanode
    ;;
  roadrunner)
    copy_roadrunner
    ;;
  *)
    echo "Usage: $0 {start|stop|delete|info|roadrunner}"
    exit 1
    ;;
esac