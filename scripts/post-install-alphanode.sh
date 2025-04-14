#!/usr/bin/env bash
# File: scripts/post-install-alphanode.sh

SCRIPTS_DIR=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")

set -euo pipefail

echo "Running post-install tasks for alphanode..."

# Gloud login and image pulling
gcloud auth configure-docker europe-docker.pkg.dev --quiet

# Pull and start the docker-compose services
cd "${SCRIPTS_DIR}/docker-compose"
docker-compose -f compose.icc.yml pull
docker-compose -f compose.icc.yml up -d
