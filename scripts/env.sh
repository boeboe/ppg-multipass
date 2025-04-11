#!/usr/bin/env bash

# GCP Docker credentials
DOCKER_CONFIG="/Users/bartvanbos/.docker/config.json"

# Configuration for pratexo alphanode
export ALPHANODE_VM_NAME="alphanode1"
export ALPHANODE_VM_MEMORY="4G"
export ALPHANODE_VM_DISK="10G"
export ALPHANODE_VM_CPUS=1
export ALPHANODE_VM_IMAGE="24.04"

# Configuration for pratexo clusternodes
export CLUSTER_VM_NAMES=("clusternode1" "clusternode2")
export CLUSTER_VM_MEMORY="8G"
export CLUSTER_VM_DISK="20G"
export CLUSTER_VM_CPUS=2
export CLUSTER_VM_IMAGE="24.04"
export CLUSTER_NODEGROUP_NAME="control"
