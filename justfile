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
  @multipass list --format csv | tail -n +2 | awk -F, '/Running/ && $3 ~ /^[0-9.]+$/ { printf("%-20s -> ssh ubuntu@%s\n", $1, $3) }'