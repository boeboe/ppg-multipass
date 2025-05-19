#!/usr/bin/env bash
# File: scripts/post-install-alphanode.sh

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")

set -euo pipefail

echo "Running post-install tasks for alphanode..."

# Check for required environment variables
required_vars=(NEXUS_DOCKER_URL NEXUS_USERNAME NEXUS_PASSWORD)
for var in "${required_vars[@]}"; do
  if [[ -z "${!var:-}" ]]; then
    echo "Error: Required environment variable ${var} is not set." >&2
    echo "Please ensure all required variables (${required_vars[*]}) are set before running this script." >&2
    exit 1
  fi
done


# Nexus login and image pulling
echo "Ensuring Docker is configured for insecure Nexus registry..."
if ! grep -q "${NEXUS_DOCKER_URL}" /etc/docker/daemon.json 2>/dev/null; then
  echo "{\"insecure-registries\": [\"${NEXUS_DOCKER_URL}\"]}" | sudo tee /etc/docker/daemon.json
  sudo systemctl restart docker
else
  echo "Docker already configured for insecure registry. Skipping."
fi
echo "${NEXUS_PASSWORD}" | docker login "${NEXUS_DOCKER_URL}" -u "${NEXUS_USERNAME}" --password-stdin

# Detect platform
ARCH=$(uname -m)
case "${ARCH}" in
  x86_64)
    export DOCKER_PLATFORM="linux/amd64"
    ;;
  aarch64 | arm64)
    export DOCKER_PLATFORM="linux/arm64"
    ;;
  *)
    echo "Unsupported architecture: ${ARCH}"
    exit 1
    ;;
esac

echo "Detected platform: ${DOCKER_PLATFORM}"

# Pull and start the docker-compose services
echo "Pulling and starting Docker Compose services..."
docker-compose -f "${SCRIPTS_DIR}/docker-compose.yml" pull
docker-compose -f "${SCRIPTS_DIR}/docker-compose.yml" up -d
