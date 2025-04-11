#!/usr/bin/env bash
# File: scripts/post-install-alphanode.sh
set -euo pipefail

echo "Running post-install tasks for alphanode..."

# Example:
gcloud auth configure-docker europe-docker.pkg.dev --quiet
docker pull europe-docker.pkg.dev/pratexo-repo/docker/icc:0.1.19

# cd ~/pratexo/docker
# docker-compose pull
# docker-compose up -d