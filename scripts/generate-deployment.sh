#!/usr/bin/env bash
#
# Helper script to generate a deployment JSON from a template,
# dynamically injecting node IPs from running Multipass instances.
#
# Usage:
#   ./generate-deployment.sh --template <template.json> --outputfile <deployment.json>
#

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/env.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/print.sh"

set -euo pipefail

# --- Argument Parsing ---
TEMPLATE=""
OUTPUT_FILE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --template)
      TEMPLATE="$2"
      shift 2
      ;;
    --outputfile)
      OUTPUT_FILE="$2"
      shift 2
      ;;
    *)
      print_error "Unknown argument: $1"
      echo "Usage: $0 --template <template.json> --outputfile <deployment.json>"
      exit 1
      ;;
  esac
done

if [[ -z "$TEMPLATE" || -z "$OUTPUT_FILE" ]]; then
  print_error "Both --template and --outputfile are required."
  echo "Usage: $0 --template <template.json> --outputfile <deployment.json>"
  exit 1
fi

# --- Env Validation ---
if [[ -z "${CLUSTER_VM_NAMES:-}" || -z "${CLUSTER_NODEGROUP_NAME:-}" ]]; then
  print_error "Required environment variables CLUSTER_VM_NAMES and CLUSTER_NODEGROUP_NAME are not set."
  exit 1
fi

print_info "Generating deployment definition from template: $TEMPLATE"

# --- Build hosts JSON ---
HOSTS_JSON=""
for VM_NAME in "${CLUSTER_VM_NAMES[@]}"; do
  if ! multipass info "$VM_NAME" &> /dev/null; then
    print_warning "VM '$VM_NAME' not found. Skipping."
    continue
  fi

  IP=$(multipass info "$VM_NAME" | awk '/IPv4/ {print $2}')
  HOSTS_JSON+=$(cat <<EOF
    {
      "name": "$VM_NAME",
      "ip": "$IP"
    },
EOF
)
done

# Remove last trailing comma
HOSTS_JSON=$(echo "$HOSTS_JSON" | sed '$s/},/}/')

# --- Render the JSON output ---
print_info "Injecting node data into template..."
if ! jq --argjson hosts "[$HOSTS_JSON]" \
        --arg group "$CLUSTER_NODEGROUP_NAME" \
        '.definition.nodegroups = [{"name": $group, "hosts": $hosts}]' \
        "$TEMPLATE" > "$OUTPUT_FILE"; then
  print_error "Failed to generate deployment file."
  exit 1
fi

print_success "Deployment definition generated at $OUTPUT_FILE"