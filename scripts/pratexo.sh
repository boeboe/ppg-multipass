#!/usr/bin/env bash
#
# Main script to manage the Pratexo multipass environment.
# Usage:
#   ./pratexo.sh start   # Launches and configures the VMs
#   ./pratexo.sh stop    # Stops the VMs
#   ./pratexo.sh delete  # Deletes and purges the VMs
#

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/env.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/print.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/multipass.sh"

set -euo pipefail

# Ensure multipass is installed
if ! command -v multipass &> /dev/null; then
  print_error "Multipass not installed. Please install it first: https://multipass.run/"
  exit 1
fi

#######################################
# Starts and configures the alphanode VM.
#######################################
function start_alphanode() {
  print_info "Starting alphanode VM..."
  ensure_vm_running "${ALPHANODE_VM_NAME}" "${ALPHANODE_VM_MEMORY}" "${ALPHANODE_VM_DISK}" "${ALPHANODE_VM_CPUS}" \
    "${ALPHANODE_VM_IMAGE}" "${SCRIPTS_DIR}/cloud-init-alphanode.yaml"
  print_success "Alphanode ready."
  print_info "IP address:"
  local IP
  IP=$(multipass info "${ALPHANODE_VM_NAME}" | awk '/IPv4/ { print $2 }')
  print_info "  ${ALPHANODE_VM_NAME}: ${IP}"

  if ! multipass info "${ALPHANODE_VM_NAME}" | grep -q "${ALPHANODE_MOUNT_PATH}"; then
    print_info "Mounting local source directory to VM..."
    multipass mount "${SCRIPTS_DIR}" "${ALPHANODE_VM_NAME}:${ALPHANODE_MOUNT_PATH}"
  else
    print_info "Source directory already mounted. Skipping mount..."
  fi

  print_info "Ensuring Docker is configured for insecure Nexus registry..."
  multipass exec "${ALPHANODE_VM_NAME}" -- bash -c "if ! grep -q '${ALPHANODE_NEXUS_URL}' /etc/docker/daemon.json 2>/dev/null; then \
    echo '{\"insecure-registries\": [\"${ALPHANODE_NEXUS_URL}\"]}' | sudo tee /etc/docker/daemon.json; \
    sudo systemctl restart docker; \
  else \
    echo 'Docker already configured for insecure registry. Skipping.'; \
  fi"

  print_info "Checking Docker login for Nexus..."
  multipass exec "${ALPHANODE_VM_NAME}" -- bash -c "if ! docker info 2>/dev/null | grep -q '${ALPHANODE_NEXUS_URL}'; then \
    echo \"${ALPHANODE_NEXUS_PASSWORD}\" | docker login ${ALPHANODE_NEXUS_URL} -u \"${ALPHANODE_NEXUS_USERNAME}\" --password-stdin --tls-verify=false; \
  else \
    echo 'Already logged into Nexus. Skipping.'; \
  fi"

  # --- Execute post-install script inside the VM ---
  print_info "Executing post-install-alphanode.sh..."
  multipass exec "${ALPHANODE_VM_NAME}" -- bash "${ALPHANODE_MOUNT_PATH}/post-install-alphanode.sh"
}

#######################################
# Starts and configures the clusternode VMs.
#######################################
function start_cluster() {
  print_info "Starting clusternode VMs..."
  for NAME in "${CLUSTER_VM_NAMES[@]}"; do
    ensure_vm_running "${NAME}" "${CLUSTER_VM_MEMORY}" "${CLUSTER_VM_DISK}" "${CLUSTER_VM_CPUS}" \
      "${CLUSTER_VM_IMAGE}" "${SCRIPTS_DIR}/cloud-init-clusternodes.yaml"
  done

  print_success "All clusternode VMs ready."
  print_info "IP addresses:"
  for NAME in "${CLUSTER_VM_NAMES[@]}"; do
    local IP
    IP=$(multipass info "${NAME}" | awk '/IPv4/ { print $2 }')
    print_info "  ${NAME}: ${IP}"
  done
}

#######################################
# Stops the alphanode VM.
#######################################
function stop_alphanode() {
  print_info "Stopping alphanode VM..."
  stop_vm "${ALPHANODE_VM_NAME}"
  print_success "Alphanode stopped."
}

#######################################
# Stops the clusternode VMs.
#######################################
function stop_cluster() {
  print_info "Stopping clusternode VMs..."
  for NAME in "${CLUSTER_VM_NAMES[@]}"; do
    stop_vm "${NAME}"
  done
  print_success "All clusternode VMs stopped."
}

#######################################
# Deletes and purges the alphanode VM.
#######################################
function delete_alphanode() {
  print_info "Deleting alphanode VM..."
  delete_vm "${ALPHANODE_VM_NAME}"
}

#######################################
# Deletes and purges the clusternode VMs.
#######################################
function delete_cluster() {
  print_info "Deleting clusternode VMs..."
  for NAME in "${CLUSTER_VM_NAMES[@]}"; do
    delete_vm "${NAME}"
  done

  print_info "Purging unused VM data..."
  multipass purge

  print_success "Clusternode VMs deleted and data purged."
}

#######################################
# Updates /etc/hosts with the IP addresses of the VMs.
#######################################
function update_hosts_entries() {
  local START_MARKER="### Entries for multipass based pratexo demo [START] ###"
  local END_MARKER="### Entries for multipass based pratexo demo [END] ###"
  local TMP_FILE
  TMP_FILE=$(mktemp)

  {
    echo "$START_MARKER"

    # Alphanode entry
    if multipass info "${ALPHANODE_VM_NAME}" &>/dev/null; then
      local ALPHA_IP
      ALPHA_IP=$(multipass info "${ALPHANODE_VM_NAME}" | awk '/IPv4/ { print $2 }')
      if [ -n "$ALPHA_IP" ]; then
        echo "$ALPHA_IP	${ALPHANODE_VM_NAME}"
      fi
    fi

    # Cluster nodes
    for NAME in "${CLUSTER_VM_NAMES[@]}"; do
      if multipass info "$NAME" &>/dev/null; then
        local CLUSTER_IP
        CLUSTER_IP=$(multipass info "$NAME" | awk '/IPv4/ { print $2 }')
        if [ -n "$CLUSTER_IP" ]; then
          echo "$CLUSTER_IP	$NAME"
        fi
      fi
    done

    echo "$END_MARKER"
  } > "$TMP_FILE"

  # Remove all old blocks robustly (including nested/repeated markers) using awk
  TMP_CLEANED=$(mktemp)
  awk '
    /### Entries for multipass based pratexo demo \[START\] ###/ { inblock=1; next }
    /### Entries for multipass based pratexo demo \[END\] ###/   { inblock=0; next }
    !inblock
  ' /etc/hosts > "$TMP_CLEANED"
  sudo cp "$TMP_CLEANED" /etc/hosts
  rm "$TMP_CLEANED"

  # Only append if there is at least one host between the markers
  if awk "!/^$START_MARKER\$|^$END_MARKER\$|^[[:space:]]*\$/" "$TMP_FILE" | grep -q '.'; then
    sudo tee -a /etc/hosts < "$TMP_FILE" > /dev/null
    print_success "Hostfile /etc/hosts updated with VM entries."
  else
    print_info "No active VMs found. Removed old entries block from /etc/hosts."
  fi

  rm "$TMP_FILE"
}

# --- Command Dispatcher ---
case "${1:-}" in
  start)
    start_alphanode
    start_cluster
    update_hosts_entries
    ;;
  stop)
    stop_alphanode
    stop_cluster
    ;;
  delete)
    delete_alphanode
    delete_cluster
    multipass purge
    update_hosts_entries
    print_success "All VMs deleted and data purged."
    ;;
  *)
    echo "Usage: $0 {start|stop|delete}"
    exit 1
    ;;
esac