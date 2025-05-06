#!/usr/bin/env bash
# File: scripts/post-install-alphanode.sh

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
# shellcheck source=/dev/null
source "${SCRIPTS_DIR}/env.sh"

set -euo pipefail

echo "Running post-install tasks for alphanode..."

# Nexus login and image pulling

echo "Ensuring Docker is configured for insecure Nexus registry..."
if ! grep -q "${ALPHANODE_NEXUS_URL}" /etc/docker/daemon.json 2>/dev/null; then
  echo "{\"insecure-registries\": [\"${ALPHANODE_NEXUS_URL}\"]}" | sudo tee /etc/docker/daemon.json
  sudo systemctl restart docker
else
  echo "Docker already configured for insecure registry. Skipping."
fi

echo "Docker login for Nexus..."
echo "${ALPHANODE_NEXUS_PASSWORD}" | docker login "${ALPHANODE_NEXUS_URL}" -u "${ALPHANODE_NEXUS_USERNAME}" --password-stdin --tls-verify=false


# Pull and start the docker-compose services
cd "${SCRIPTS_DIR}/docker-compose"
docker-compose -f docker-compose.yml pull
docker-compose -f docker-compose.yml up -d
