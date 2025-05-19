#!/usr/bin/env bash
# technitium.sh — Helper functions for Technitium DNS Server


# Global variable for base url and authentication token
: "${TECHNITIUM_BASE_URL:=}"
: "${TECHNITIUM_TOKEN:=}"


# Helper function to verify Technitium API response status
# Arguments:
#   $1 - JSON response
# Returns:
#   0 if status is ok, 1 if status is error (prints error message)
function verify_response() {
  local response="$1"
  local api_status
  api_status=$(printf '%s' "${response}" | jq -r '.status // empty' 2>/dev/null)

  if [[ "${api_status}" == "ok" ]]; then
    return 0
  elif [[ "${api_status}" == "error" ]]; then
    local error_msg
    error_msg=$(printf '%s' "${response}" | jq -r '.errorMessage // "Unknown error"' 2>/dev/null)
    print_error "Technitium API error: ${error_msg}" >&2
    return 1
  else
    print_error "Technitium API error: Unexpected or invalid response received: '${api_status}'" >&2
    return 1
  fi
}


#######################################
# Login to Technitium DNS API and set global token
# Globals:
#   TECHNITIUM_TOKEN
# Arguments:
#   $1 - username
#   $2 - password
# Returns:
#   0 if login successful, 1 otherwise
#######################################
function login() {
  local username="$1"
  local password="$2"

  if [[ -z "${TECHNITIUM_BASE_URL}" ]]; then
    print_error "TECHNITIUM_BASE_URL is not set."
    return 1
  fi

  local response
  response="$(curl -s -X POST "${TECHNITIUM_BASE_URL}/api/user/login" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    --data-urlencode "user=${username}" \
    --data-urlencode "pass=${password}")"

  if verify_response "${response}"; then
    TECHNITIUM_TOKEN=$(printf '%s' "${response}" | jq -r '.token // empty')
    if [[ -n "$TECHNITIUM_TOKEN" ]]; then
      print_success "Login successful."
      return 0
    else
      print_error "Login failed: Token not found in response."
      return 1
    fi
  else
    print_error "Login failed."
    return 1
  fi
}


#######################################
# Check if a zone exists for the given domain
# Arguments:
#   $1 - domain name
# Returns:
#   0 if zone exists, 1 otherwise
#######################################
function has_zone() {
  local domain="$1"

  if [[ -z "${TECHNITIUM_BASE_URL}" ]]; then
    print_error "TECHNITIUM_BASE_URL is not set."
    return 1
  fi
  if [[ -z "${TECHNITIUM_TOKEN}" ]]; then
    print_error "TECHNITIUM_TOKEN is not set."
    return 1
  fi
  if [[ -z "${domain}" ]]; then
    print_error "No domain specified for has_zone."
    return 1
  fi

  local response
  response="$(curl -s -X GET "${TECHNITIUM_BASE_URL}/api/zones/list" \
    --data-urlencode "token=${TECHNITIUM_TOKEN}")"

  if ! verify_response "${response}"; then
    print_warning "Error occurred fetching zones."
    return 1
  fi

  local found_zone
  found_zone=$(printf '%s' "${response}" | jq -r --arg DOMAIN "${domain}" '.response.zones[] | select(.name==$DOMAIN) | .name' 2>/dev/null)

  if [[ "${found_zone}" == "${domain}" ]]; then
    print_success "Zone '${domain}' exists."
    return 0
  else
    print_warning "Zone '${domain}' does not exist."
    return 1
  fi
}


# Create a new primary DNS zone
# Arguments:
#   $1 - domain name
# Returns:
#   0 if successful, 1 otherwise
function create_zone() {
  local domain="$1"

  if [[ -z "${TECHNITIUM_BASE_URL}" ]]; then
    print_error "TECHNITIUM_BASE_URL is not set."
    return 1
  fi
  if [[ -z "${TECHNITIUM_TOKEN}" ]]; then
    print_error "TECHNITIUM_TOKEN is not set."
    return 1
  fi
  if [[ -z "${domain}" ]]; then
    print_error "No domain specified for create_zone."
    return 1
  fi

  local response
  response="$(curl -s -X POST "${TECHNITIUM_BASE_URL}/api/zones/create" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    --data-urlencode "token=${TECHNITIUM_TOKEN}" \
    --data-urlencode "zone=${domain}" \
    --data-urlencode "type=Primary" \
    --data-urlencode "ttl=3600")"

  if verify_response "${response}"; then
    print_success "Zone '${domain}' created successfully."
    return 0
  else
    print_error "Failed to create zone '${domain}'."
    return 1
  fi
}


# Delete an existing DNS zone
# Arguments:
#   $1 - domain name
# Returns:
#   0 if successful, 1 otherwise
function delete_zone() {
  local domain="$1"

  if [[ -z "${TECHNITIUM_BASE_URL}" ]]; then
    print_error "TECHNITIUM_BASE_URL is not set."
    return 1
  fi
  if [[ -z "${TECHNITIUM_TOKEN}" ]]; then
    print_error "TECHNITIUM_TOKEN is not set."
    return 1
  fi
  if [[ -z "${domain}" ]]; then
    print_error "No domain specified for delete_zone."
    return 1
  fi

  local response
  response="$(curl -s -X POST "${TECHNITIUM_BASE_URL}/api/zones/delete" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    --data-urlencode "token=${TECHNITIUM_TOKEN}" \
    --data-urlencode "zone=${domain}")"

  if verify_response "${response}"; then
    print_success "Zone '${domain}' deleted successfully."
    return 0
  else
    print_error "Failed to delete zone '${domain}'."
    return 1
  fi
}


# Check if an A record exists for a given domain, name, and IPv4 address
# Arguments:
#   $1 - domain name (zone)
#   $2 - record name (subdomain)
#   $3 - IPv4 address
# Returns:
#   0 if record exists, 1 otherwise
function has_a_record() {
  local domain="$1"
  local name="$2"
  local ip="$3"

  if [[ -z "${TECHNITIUM_BASE_URL}" ]]; then
    print_error "TECHNITIUM_BASE_URL is not set."
    return 1
  fi
  if [[ -z "${TECHNITIUM_TOKEN}" ]]; then
    print_error "TECHNITIUM_TOKEN is not set."
    return 1
  fi
  if [[ -z "${domain}" ]]; then
    print_error "No domain specified for has_a_record."
    return 1
  fi
  if [[ -z "${name}" ]]; then
    print_error "No record name specified for has_a_record."
    return 1
  fi
  if [[ -z "${ip}" ]]; then
    print_error "No IPv4 address specified for has_a_record."
    return 1
  fi

  local fqdn="${name}.${domain}"
  local response
  response="$(curl -s -G "${TECHNITIUM_BASE_URL}/api/zones/records/get" \
    --data-urlencode "token=${TECHNITIUM_TOKEN}" \
    --data-urlencode "domain=${domain}" \
    --data-urlencode "listZone=true")"

  local found
  found=$(printf '%s' "${response}" | jq -e --arg fqdn "${fqdn}" --arg ip "${ip}" \
    '.response.records[] | select(.type=="A" and .name==$fqdn and .rData.ipAddress==$ip)' 2>/dev/null)

  if [[ -n "${found}" ]]; then
    print_success "A record '${fqdn}' with IP '${ip}' exists."
    return 0
  else
    print_warning "A record '${fqdn}' with IP '${ip}' does not exist."
    return 1
  fi
}


#######################################
# Add an A record to a DNS zone
# Arguments:
#   $1 - domain name (zone)
#   $2 - record name (subdomain)
#   $3 - IPv4 address
# Returns:
#   0 if successful, 1 otherwise
#######################################
function add_a_record() {
  local domain="$1"
  local name="$2"
  local ip="$3"

  if [[ -z "${TECHNITIUM_BASE_URL}" ]]; then
    print_error "TECHNITIUM_BASE_URL is not set."
    return 1
  fi
  if [[ -z "${TECHNITIUM_TOKEN}" ]]; then
    print_error "TECHNITIUM_TOKEN is not set."
    return 1
  fi
  if [[ -z "${domain}" ]]; then
    print_error "No domain specified for add_a_record."
    return 1
  fi
  if [[ -z "${name}" ]]; then
    print_error "No record name specified for add_a_record."
    return 1
  fi
  if [[ -z "${ip}" ]]; then
    print_error "No IPv4 address specified for add_a_record."
    return 1
  fi

  local fqdn="${name}.${domain}"
  local url="${TECHNITIUM_BASE_URL}/api/zones/records/add"
  local response
  response="$(curl -s -G "${url}" \
    --data-urlencode "token=${TECHNITIUM_TOKEN}" \
    --data-urlencode "zone=${domain}" \
    --data-urlencode "domain=${fqdn}" \
    --data-urlencode "type=A" \
    --data-urlencode "ipAddress=${ip}")"

  if verify_response "${response}"; then
    print_success "A record '${fqdn}' with IP '${ip}' added successfully."
    return 0
  else
    print_error "Failed to add A record '${fqdn}' with IP '${ip}'."
    return 1
  fi
}


#######################################
# Delete an A record from a DNS zone
# Arguments:
#   $1 - domain name (zone)
#   $2 - record name (subdomain)
#   $3 - IPv4 address
# Returns:
#   0 if successful, 1 otherwise
#######################################
function delete_a_record() {
  local domain="$1"
  local name="$2"
  local ip="$3"

  if [[ -z "${TECHNITIUM_BASE_URL}" ]]; then
    print_error "TECHNITIUM_BASE_URL is not set."
    return 1
  fi
  if [[ -z "${TECHNITIUM_TOKEN}" ]]; then
    print_error "TECHNITIUM_TOKEN is not set."
    return 1
  fi
  if [[ -z "${domain}" ]]; then
    print_error "No domain specified for delete_a_record."
    return 1
  fi
  if [[ -z "${name}" ]]; then
    print_error "No record name specified for delete_a_record."
    return 1
  fi
  if [[ -z "${ip}" ]]; then
    print_error "No IPv4 address specified for delete_a_record."
    return 1
  fi

  local fqdn="${name}.${domain}"
  local url="${TECHNITIUM_BASE_URL}/api/zones/records/delete"
  local response
  response="$(curl -s -G "${url}" \
    --data-urlencode "token=${TECHNITIUM_TOKEN}" \
    --data-urlencode "zone=${domain}" \
    --data-urlencode "domain=${fqdn}" \
    --data-urlencode "type=A" \
    --data-urlencode "ipAddress=${ip}")"

  if verify_response "${response}"; then
    print_success "A record '${fqdn}' with IP '${ip}' deleted successfully."
    return 0
  else
    print_error "Failed to delete A record '${fqdn}' with IP '${ip}'."
    return 1
  fi
}