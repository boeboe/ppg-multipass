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
    echo "Error: Environment variable '$var' is not set."
    exit 1
  fi
done

ALPHA_VM_MOUNT_PATH="/home/ubuntu/alphanode"

#######################################
# Starts and configures the alphanode VM.
#######################################
function start_alphanode() {
  print_info "Starting alphanode VM..."
  ensure_vm_running "${ALPHA_VM_NAME}" "${ALPHA_VM_MEMORY}" "${ALPHA_VM_DISK}" "${ALPHA_VM_CPUS}" \
    "${ALPHA_VM_IMAGE}" "${INFRA_DIR}/cloud-init.yml"
  print_success "Alphanode ready."

  if ! multipass info "${ALPHA_VM_NAME}" | grep -q "${ALPHA_VM_MOUNT_PATH}"; then
    print_info "Mounting local source directory to VM..."
    multipass mount "${INFRA_DIR}" "${ALPHA_VM_NAME}:${ALPHA_VM_MOUNT_PATH}"
  else
    print_info "Source directory already mounted. Skipping mount..."
  fi

  # --- Execute post-install script inside the VM ---
  print_info "Executing post-install.sh..."
  multipass exec "${ALPHA_VM_NAME}" -- env \
    NEXUS_URL="${NEXUS_URL}" \
    NEXUS_USERNAME="${NEXUS_USERNAME}" \
    NEXUS_PASSWORD="${NEXUS_PASSWORD}" \
    bash "${ALPHA_VM_MOUNT_PATH}/post-install.sh"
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
    ip=$(multipass info "${ALPHA_VM_NAME}" | awk '/IPv4/ { print $2 }')
    print_info "  ${ALPHA_VM_NAME}: ${ip}"
  fi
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
  *)
    echo "Usage: $0 {start|stop|delete|info}"
    exit 1
    ;;
esac