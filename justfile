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
start: start_alphanode start_clusternodes
  @echo "Pratexo demo environment started."

start_alphanode: _prerequisites
  @echo "Starting alphanode..."
  ./scripts/alphanode.sh start

start_clusternodes: _prerequisites
  @echo "Starting clusternodes..."
  ./scripts/clusternode.sh start
  @echo "Generating cluster deployment configuration..."
  ./scripts/clusternode.sh deployment

add_dns: _prerequisites
  @echo "Adding DNS records..."
  ./scripts/dns.sh add

patch_clusternodes: _prerequisites
  @echo "Patching clusternodes..."
  ./scripts/clusternode.sh patch

# Stop Pratexo demo environment
stop: stop_alphanode stop_clusternodes
  @echo "Pratexo demo environment stopped."

stop_alphanode: _prerequisites
  @echo "Stopping alphanode..."
  ./scripts/alphanode.sh stop

stop_clusternodes: _prerequisites
  @echo "Stopping clusternodes..."
  ./scripts/clusternode.sh stop

stop_dns: _prerequisites
  @echo "Stopping DNS..."
  ./scripts/dns.sh stop

# Delete Pratexo demo environment
delete: delete_alphanode delete_clusternodes
  @echo "Purging multpass resources..."
  @multipass purge
  @echo "Pratexo demo environment deleted."

delete_alphanode: _prerequisites
  @echo "Deleting alphanode..."
  ./scripts/alphanode.sh delete

delete_clusternodes: _prerequisites
  @echo "Deleting clusternodes..."
  ./scripts/clusternode.sh delete

delete_dns: _prerequisites
  @echo "Deleting DNS records..."
  ./scripts/dns.sh delete

reset: delete start delete_dns add_dns
  @echo "Pratexo demo environment has been reset."

# Print status of Pratexo demo environment
status: _prerequisites
  @echo "Pratexo demo environment status:"
  ./scripts/alphanode.sh info
  ./scripts/clusternode.sh info
  ./scripts/dns.sh info

# SSH commands to connect to each VM
ssh: _prerequisites
  @echo "Available SSH commands:"
  @multipass list --format csv | tail -n +2 | awk -F, '/Running/ { printf("%-20s -> ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ubuntu@%-15s or ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ubuntu@%s\n", $1, $1, $3) }'

# Curl commands to make http calls to each service on the alphanode
curl: _prerequisites
  @echo "Available HTTP endpoints on alphanode:"
  @echo "egw-proxy    -> curl -s -o /dev/null -w \"%{http_code}\\n\" http://alphanode"
  @echo "egwd         -> curl -s -o /dev/null -w \"%{http_code}\\n\" http://alphanode:8080"
  @echo "egw          -> curl -s -o /dev/null -w \"%{http_code}\\n\" http://alphanode:5014"
  @echo "egw-mongo    -> curl -s -o /dev/null -w \"%{http_code}\\n\" http://alphanode:27017"

# Forward ports from alphanode to your public interface
forward: _prerequisites
  @echo "Run the following commands in separate terminals to forward ports from alphanode to your public interface:"
  @echo "egw-proxy    -> sudo socat TCP-LISTEN:10080,fork TCP:alphanode:80"
  @echo "egwd         -> sudo socat TCP-LISTEN:18080,fork TCP:alphanode:8080"
  @echo "egw          -> sudo socat TCP-LISTEN:15014,fork TCP:alphanode:5014"
  @echo "egw-mongo    -> sudo socat TCP-LISTEN:27018,fork TCP:alphanode:27017"

# Show docker log tail commands for each service in alphanode
logs: _prerequisites
  @echo "To tail logs for each container on alphanode, run:"
  @echo "icc          -> multipass exec alphanode -- docker logs -f icc"
  @echo "egw          -> multipass exec alphanode -- docker logs -f egw"
  @echo "egw-proxy    -> multipass exec alphanode -- docker logs -f egw-proxy"
  @echo "egwd         -> multipass exec alphanode -- docker logs -f egwd"
  @echo "egw-mongo    -> multipass exec alphanode -- docker logs -f egw-mongo"

# Show suggested /etc/hosts entries for manual copy-paste
hosts: _prerequisites
  @echo "Suggested /etc/hosts entries:"
  @multipass list --format csv | tail -n +2 | awk -F, '/Running/ { printf("%s\t%s\n", $3, $1) }'
# Extract and trust root CA certificate on macOS
trust_root_ca:
  @echo "Extracting root CA from Kubernetes secret (on clusternode1)..."
  multipass exec clusternode1 -- bash -c "kubectl get secret backend-api-crt -n default -o jsonpath='{.data.ca\\.crt}'" | base64 -d > pratexo-root-ca.crt
  @echo "Adding root CA to macOS system keychain (requires sudo)..."
  sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain pratexo-root-ca.crt
  @echo "✅ Root CA added to macOS trust store."