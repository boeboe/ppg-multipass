#!/usr/bin/env -S just --justfile
# Justfile for Pratexo demo environment

set dotenv-load := true
set shell := ["bash", "-uc"]
set positional-arguments := true

alias info := status

# Help command
help:
  just -l --unsorted

# Start Pratexo demo environment
start:
  @echo "Starting Pratexo demo environment..."
  ./scripts/pratexo.sh start

# Stop Pratexo demo environment
stop:
  @echo "Stopping Pratexo demo environment..."
  ./scripts/pratexo.sh stop

# Delete Pratexo demo environment
delete:
  @echo "Deleting Pratexo demo environment..."
  ./scripts/pratexo.sh delete

# Get status of Pratexo demo environment
status:
  @echo "Pratexo demo environment status:"
  multipass list

# SSH commands to connect to each VM
ssh:
  @echo "Available SSH commands:"
  @multipass list --format csv | tail -n +2 | awk -F, '/Running/ { printf("%-20s -> ssh ubuntu@%-15s (IP: %s)\n", $1, $1, $3) }'

# Curl commands to make http calls to each service on the alphanode
curl:
  @echo "Available HTTP endpoints on alphanode:"
  @echo "egw-proxy    -> curl -s -o /dev/null -w \"%{http_code}\\n\" http://alphanode"
  @echo "egwd         -> curl -s -o /dev/null -w \"%{http_code}\\n\" http://alphanode:8080"
  @echo "egw          -> curl -s -o /dev/null -w \"%{http_code}\\n\" http://alphanode:5014"
  @echo "egw-mongo    -> curl -s -o /dev/null -w \"%{http_code}\\n\" http://alphanode:27017"

# Forward ports from alphanode to your public interface
forward:
  @echo "Run the following commands in separate terminals to forward ports from alphanode to your public interface:"
  @echo "egw-proxy    -> sudo socat TCP-LISTEN:10080,fork TCP:alphanode:80"
  @echo "egwd         -> sudo socat TCP-LISTEN:18080,fork TCP:alphanode:8080"
  @echo "egw          -> sudo socat TCP-LISTEN:15014,fork TCP:alphanode:5014"
  @echo "egw-mongo    -> sudo socat TCP-LISTEN:27018,fork TCP:alphanode:27017"

# Show docker log tail commands for each service in alphanode
logs:
  @echo "To tail logs for each container on alphanode, run:"
  @echo "icc          -> multipass exec alphanode -- docker logs -f icc"
  @echo "egw          -> multipass exec alphanode -- docker logs -f egw"
  @echo "egw-proxy    -> multipass exec alphanode -- docker logs -f egw-proxy"
  @echo "egwd         -> multipass exec alphanode -- docker logs -f egwd"
  @echo "egw-mongo    -> multipass exec alphanode -- docker logs -f egw-mongo"

# Show suggested /etc/hosts entries for manual copy-paste
hosts:
  @echo "Suggested /etc/hosts entries:"
  @multipass list --format csv | tail -n +2 | awk -F, '/Running/ { printf("%s\t%s\n", $3, $1) }'