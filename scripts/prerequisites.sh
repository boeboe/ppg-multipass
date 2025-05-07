#!/usr/bin/env bash
#
# Script to check of prerequisites are installed on the host machine.
#

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/libs/print.sh"

# Ensure multipass is installed
if ! command -v multipass &> /dev/null; then
  print_error "Multipass not installed. Please install it first: https://multipass.run/"
  exit 1
fi

print_success "All prerequisites are installed."

