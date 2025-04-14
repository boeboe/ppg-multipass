#!/usr/bin/env -S just --justfile
# Justfile for Pratexo demo environment

set dotenv-load := true
set shell := ["bash", "-uc"]
set positional-arguments := true

# Help command
help:
  just -l --unsorted

# Start Pratexo demo environment
start:
  ./scripts/pratexo.sh start

# Stop Pratexo demo environment
stop:
  ./scripts/pratexo.sh stop

# Delete Pratexo demo environment
delete:
  ./scripts/pratexo.sh delete

# Get status of Pratexo demo environment
status:
  multipass list
