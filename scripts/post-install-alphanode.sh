#!/usr/bin/env bash
# File: scripts/post-install-alphanode.sh

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/env.sh"

set -euo pipefail

echo "Running post-install tasks for alphanode..."

# Nexus login and image pulling

echo "Ensuring Docker is configured for insecure Nexus registry..."
multipass exec "${ALPHANODE_VM_NAME}" -- bash -c "if ! grep -q '${ALPHANODE_NEXUS_URL}' /etc/docker/daemon.json 2>/dev/null; then \
  echo '{\"insecure-registries\": [\"${ALPHANODE_NEXUS_URL}\"]}' | sudo tee /etc/docker/daemon.json; \
  sudo systemctl restart docker; \
else \
  echo 'Docker already configured for insecure registry. Skipping.'; \
fi"

echo "Checking Docker login for Nexus..."
multipass exec "${ALPHANODE_VM_NAME}" -- bash -c "if ! docker info 2>/dev/null | grep -q '${ALPHANODE_NEXUS_URL}'; then \
  echo \"${ALPHANODE_NEXUS_PASSWORD}\" | docker login ${ALPHANODE_NEXUS_URL} -u \"${ALPHANODE_NEXUS_USERNAME}\" --password-stdin --tls-verify=false; \
else \
  echo 'Already logged into Nexus. Skipping.'; \
fi"

# Pull and start the docker-compose services
cd "${SCRIPTS_DIR}/docker-compose"
docker-compose -f docker-compose.yml pull
docker-compose -f docker-compose.yml up -d
