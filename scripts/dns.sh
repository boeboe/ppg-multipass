#!/usr/bin/env bash
#
# Script to manage the CoreDNS DNS server.
# Usage:
#   ./dns.sh starts   # Launches the CoreDNS container
#   ./dns.sh stops    # Stops the CoreDNS container
#   ./dns.sh delete   # Deletes the CoreDNS container
#

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/env.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/libs/print.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/libs/multipass.sh"
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/libs/technitium.sh"

set -euo pipefail

#######################################
# Configure DNS records using Technitium DNS.
#######################################
function add_dns() {
  print_info "Configuring DNS records via Technitium DNS..."
  if [[ -z "${TECHNITIUM_USERNAME:-}" || -z "${TECHNITIUM_PASSWORD:-}" ]]; then
    print_error "TECHNITIUM_USERNAME or TECHNITIUM_PASSWORD is not set in env.sh"
    return 1
  fi

  if ! login "${TECHNITIUM_USERNAME}" "${TECHNITIUM_PASSWORD}"; then
    print_error "Failed to login to Technitium DNS API."
    return 1
  fi

  local alphanode_ip clusternode_ip domain
  alphanode_ip=$(get_ip_vm "${ALPHA_VM_NAME}")
  clusternode_ip=$(get_ip_vm "${CLUSTER_VM_NAMES[0]}")
  domain="${DOMAIN:-pratexo.com}"

  if ! has_zone "${domain}"; then
    print_info "Zone '${domain}' does not exist. Creating..."
    if ! create_zone "${domain}"; then
      print_error "Failed to create DNS zone '${domain}'."
      return 1
    fi
  else
    print_info "Zone '${domain}' already exists."
  fi

  local records=(
    "backend:${clusternode_ip}"
    "certificatehandler:${clusternode_ip}"
    "certmanager:${clusternode_ip}"
    "clickhouse:${clusternode_ip}"
    "egw:${clusternode_ip}"
    "frontend:${clusternode_ip}"
    "keycloak:${clusternode_ip}"
    "longhorn:${clusternode_ip}"
    "minio:${clusternode_ip}"
    "mongodb-headless:${clusternode_ip}"
    "rabbitmq:${clusternode_ip}"
    "token-requester:${clusternode_ip}"
    "vault:${clusternode_ip}"
    "egwd:${alphanode_ip}"
  )

  local recname recip
  for rec in "${records[@]}"; do
    recname="${rec%%:*}"
    recip="${rec##*:}"
    if has_a_record "${domain}" "${recname}" "${recip}"; then
      print_info "A record for ${recname}.${domain} -> ${recip} already exists."
    else
      print_info "Adding A record: ${recname}.${domain} -> ${recip}"
      add_a_record "${domain}" "${recname}" "${recip}"
    fi
  done
  print_success "Technitium DNS records configured."
}


#######################################
# Deletes the DNS zone using Technitium DNS.
#######################################
function delete_dns() {
  print_info "Deleting DNS zone via Technitium DNS..."
  if [[ -z "${TECHNITIUM_USERNAME:-}" || -z "${TECHNITIUM_PASSWORD:-}" ]]; then
    print_error "TECHNITIUM_USERNAME or TECHNITIUM_PASSWORD is not set in env.sh"
    return 1
  fi

  if ! login "${TECHNITIUM_USERNAME}" "${TECHNITIUM_PASSWORD}"; then
    print_error "Failed to login to Technitium DNS API."
    return 1
  fi

  local domain
  domain="${DOMAIN:-pratexo.com}"

  if has_zone "${domain}"; then
    print_info "Zone '${domain}' exists. Deleting..."
    if delete_zone "${domain}"; then
      print_success "DNS zone '${domain}' deleted successfully."
    else
      print_error "Failed to delete DNS zone '${domain}'."
      return 1
    fi
  else
    print_warning "DNS zone '${domain}' does not exist. No action taken."
  fi
}


#######################################
# Info: List all A records for the DNS zone via Technitium DNS.
#######################################
function info_dns() {
  print_info "Listing DNS A records via Technitium DNS..."
  if [[ -z "${TECHNITIUM_USERNAME:-}" || -z "${TECHNITIUM_PASSWORD:-}" ]]; then
    print_error "TECHNITIUM_USERNAME or TECHNITIUM_PASSWORD is not set in env.sh"
    return 1
  fi

  if ! login "${TECHNITIUM_USERNAME}" "${TECHNITIUM_PASSWORD}"; then
    print_error "Failed to login to Technitium DNS API."
    return 1
  fi

  # Extract DNS server IP from TECHNITIUM_BASE_URL
  local dns_server_ip base_url_no_proto base_url_no_port
  base_url_no_proto="${TECHNITIUM_BASE_URL#*://}" # Remove protocol if present
  base_url_no_port="${base_url_no_proto%%/*}"     # Remove path if present
  dns_server_ip="${base_url_no_port%%:*}"         # Remove port if present
  print_info "DNS Server IP: ${dns_server_ip}"

  local domain
  domain="${DOMAIN:-pratexo.com}"

  if has_zone "${domain}"; then
    print_info "Zone '${domain}' exists. Retrieving A records..."
    local response
    response=$(curl -sf -G "${TECHNITIUM_BASE_URL}/api/zones/records/get" \
      --data-urlencode "token=${TECHNITIUM_TOKEN}" \
      --data-urlencode "domain=${domain}" \
      --data-urlencode "listZone=true")

    echo "${response}" | jq -r '.response.records[] | select(.type=="A") | "\(.name) -> \(.rData.ipAddress)"' | while read -r line; do
      print_info "${line}"
    done
  else
    print_warning "DNS zone '${domain}' does not exist."
  fi
}


# --- Command Dispatcher ---
case "${1:-}" in
  add)
    add_dns
    ;;
  delete)
    delete_dns
    ;;
  info)
    info_dns
    ;;
  *)
    echo "Usage: $0 {add|delete|info}"
    exit 1
    ;;
esac
