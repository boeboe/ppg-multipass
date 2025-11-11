#!/usr/bin/env -S just --justfile
# Justfile for Pratexo demo environment

set dotenv-load := true
set shell := ["bash", "-uc"]
set positional-arguments := true

alias info := status

# Help command
help:
  just -l --unsorted

_prerequisites:
  @echo "Ensure prerequisites are installed:"
  ./scripts/prerequisites.sh

# Start Pratexo PowerGuardian demo environment
start: start_alphanode start_clusternodes start_edgenode
  @echo "Pratexo demo environment started."

start_alphanode: _prerequisites
  @echo "Starting alphanode..."
  ./scripts/alphanode.sh start
  @echo "Copying roadrunner to alphanode..."
  ./scripts/alphanode.sh roadrunner

shell_alphanode: _prerequisites
  @echo "Shelling into alphanode..."
  multipass shell alphanode

start_clusternodes: _prerequisites
  @echo "Starting clusternodes..."
  ./scripts/clusternode.sh start

start_edgenode: _prerequisites
  @echo "Starting edgenode..."
  ./scripts/edgenode.sh start

shell_edgenode: _prerequisites
  @echo "Shelling into edgenode..."
  multipass shell edgenode

# Stop Pratexo demo environment
stop: stop_alphanode stop_clusternodes stop_edgenode
  @echo "Pratexo demo environment stopped."

stop_alphanode: _prerequisites
  @echo "Stopping alphanode..."
  ./scripts/alphanode.sh stop

stop_clusternodes: _prerequisites
  @echo "Stopping clusternodes..."
  ./scripts/clusternode.sh stop

stop_edgenode: _prerequisites
  @echo "Stopping edgenode..."
  ./scripts/edgenode.sh stop

# Delete Pratexo demo environment
delete: delete_alphanode delete_clusternodes delete_edgenode
  @echo "Purging multpass resources..."
  @multipass purge
  @echo "Pratexo demo environment deleted."

delete_alphanode: _prerequisites
  @echo "Deleting alphanode..."
  ./scripts/alphanode.sh delete

delete_clusternodes: _prerequisites
  @echo "Deleting clusternodes..."
  ./scripts/clusternode.sh delete

delete_edgenode: _prerequisites
  @echo "Deleting edgenode..."
  ./scripts/edgenode.sh delete

reset: delete start
  @echo "Pratexo demo environment has been reset."

# Print status of Pratexo demo environment
status: _prerequisites
  @echo "Pratexo demo environment status:"
  ./scripts/alphanode.sh info
  ./scripts/clusternode.sh info
  ./scripts/edgenode.sh info

# SSH commands to connect to each VM
ssh: _prerequisites
  @echo "Available SSH commands:"
  @multipass list --format csv | tail -n +2 | awk -F, '/Running/ { printf("%-20s -> ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ubuntu@%-15s or ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ubuntu@%s\n", $1, $1, $3) }'

# Extract and trust root CA certificate on macOS
trust_root_ca:
  @echo "Extracting root CA from Kubernetes secret (on clusternode1)..."
  multipass exec clusternode1 -- bash -c "kubectl get secret backend-api-crt -n default -o jsonpath='{.data.ca\\.crt}'" | base64 -d > pratexo-root-ca.crt
  @echo "Adding root CA to macOS system keychain (requires sudo)..."
  sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain pratexo-root-ca.crt
  @echo "✅ Root CA added to macOS trust store."