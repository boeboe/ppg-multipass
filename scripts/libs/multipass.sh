#!/usr/bin/env bash
# multipass.sh — Helper functions for VM lifecycle management

#######################################
# Ensures a VM is running, launches it if needed.
# Globals:
#   $1 - VM name
#   $2 - memory
#   $3 - disk
#   $4 - cpus
#   $5 - image
#   $6 - cloud-init file (optional)
#######################################
function ensure_vm_running() {
  local NAME="$1"
  local MEMORY="$2"
  local DISK="$3"
  local CPUS="$4"
  local IMAGE="$5"
  local CLOUD_INIT="${6:-}"

  if multipass info "${NAME}" &> /dev/null; then
    local STATE
    STATE=$(multipass info "${NAME}" | awk -F': ' '/State/ { print $2 }' | xargs)

    case "${STATE}" in
      "Running")
        print_warning "${NAME} is already running. Skipping launch..."
        ;;
      "Stopped")
        print_info "${NAME} exists but is stopped. Starting..."
        multipass start "${NAME}"
        ;;
      "Deleted")
        print_info "${NAME} is in deleted state. Purging and relaunching..."
        multipass purge
        launch_vm "${NAME}" "${MEMORY}" "${DISK}" "${CPUS}" "${IMAGE}" "${CLOUD_INIT}"
        ;;
      *)
        print_error "Unexpected state '${STATE}' for ${NAME}. Manual intervention may be required."
        exit 1
        ;;
    esac
  else
    print_info "Launching new VM: ${NAME}"
    launch_vm "${NAME}" "${MEMORY}" "${DISK}" "${CPUS}" "${IMAGE}" "${CLOUD_INIT}"
  fi
}

#######################################
# Launches a VM using multipass.
#######################################
function launch_vm() {
  local NAME="$1"
  local MEMORY="$2"
  local DISK="$3"
  local CPUS="$4"
  local IMAGE="$5"
  local CLOUD_INIT="${6:-}"

  multipass launch \
    --name "${NAME}" \
    --memory "${MEMORY}" \
    --disk "${DISK}" \
    --cpus "${CPUS}" \
    ${CLOUD_INIT:+--cloud-init "${CLOUD_INIT}"} \
    "${IMAGE}"
}

#######################################
# Stops a VM if it exists.
#######################################
function stop_vm() {
  local NAME="$1"
  local STATE

  if multipass info "${NAME}" &> /dev/null; then
    STATE=$(multipass info "${NAME}" | awk -F': ' '/State/ { print $2 }' | xargs)

    if [[ "$STATE" == "Running" ]]; then
      print_info "Stopping ${NAME}..."
      multipass stop "${NAME}"
    else
      print_warning "${NAME} is in state '${STATE}'. Skipping stop."
    fi
  else
    print_warning "${NAME} does not exist. Skipping..."
  fi
}

#######################################
# Deletes a VM if it exists.
#######################################
function delete_vm() {
  local NAME="$1"
  local STATE

  if multipass info "${NAME}" &> /dev/null; then
    STATE=$(multipass info "${NAME}" | awk -F': ' '/State/ { print $2 }' | xargs)

    if [[ "$STATE" == "Deleted" ]]; then
      print_warning "${NAME} is already marked as deleted. Will be purged."
    else
      print_info "Stopping ${NAME}..."
      multipass stop "${NAME}" || true
      print_info "Deleting ${NAME}..."
      multipass delete "${NAME}" || true
    fi
  else
    print_warning "${NAME} does not exist. Skipping..."
  fi
}

# #######################################
# Returns the IPv4 address of a VM if it is running.
# #######################################
function get_ip_vm() {
  local NAME="$1"
  local STATE

  STATE=$(multipass info "$NAME" 2>/dev/null | awk -F': ' '/State/ { print $2 }' | xargs)
  if [[ "$STATE" == "Running" ]]; then
    multipass info "$NAME" | awk '/IPv4/ { print $2 }'
  fi
}