#!/usr/bin/env bash

# Configuration for pratexo alphanode
export ALPHANODE_VM_NAME="alphanode"
export ALPHANODE_VM_MEMORY="2G"
export ALPHANODE_VM_DISK="10G"
export ALPHANODE_VM_CPUS=1
export ALPHANODE_VM_IMAGE="24.04"

export ALPHANODE_MOUNT_PATH="/home/ubuntu/pratexo"
export ALPHANODE_NEXUS_URL="pratexonexus.pratexo.com"
export ALPHANODE_NEXUS_USERNAME="bartvanbos"
export ALPHANODE_NEXUS_PASSWORD="wfnreosroFKLEID136"

# # Configuration for pratexo clusternodes (2 nodes)
# export CLUSTER_VM_NAMES=("clusternode1" "clusternode2")
# export CLUSTER_VM_MEMORY="8G"
# export CLUSTER_VM_DISK="40G"
# export CLUSTER_VM_CPUS=3
# export CLUSTER_VM_IMAGE="24.04"
# export CLUSTER_NODEGROUP_NAME="control"

# Configuration for pratexo clusternodes (1 node)
export CLUSTER_VM_NAMES=("clusternode1")
export CLUSTER_VM_MEMORY="16G"
export CLUSTER_VM_DISK="100G"
export CLUSTER_VM_CPUS=6
export CLUSTER_VM_IMAGE="24.04"
export CLUSTER_NODEGROUP_NAME="control"
