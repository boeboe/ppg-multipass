#!/usr/bin/env bash

# Configuration for pratexo alphanode
export ALPHANODE_VM_NAME="alphanode"
export ALPHANODE_VM_MEMORY="4G"
export ALPHANODE_VM_DISK="10G"
export ALPHANODE_VM_CPUS=1
export ALPHANODE_VM_IMAGE="24.04"

export ALPHANODE_MOUNT_PATH="/home/ubuntu/pratexo"
export ALPHANODE_GCLOUD_CONFIG="/home/ubuntu/.config/gcloud"
export LOCAL_GCLOUD_CONFIG="/Users/bartvanbos/.config/gcloud"

# Configuration for pratexo clusternodes
export CLUSTER_VM_NAMES=("clusternode1" "clusternode2")
export CLUSTER_VM_MEMORY="8G"
export CLUSTER_VM_DISK="20G"
export CLUSTER_VM_CPUS=2
export CLUSTER_VM_IMAGE="24.04"
export CLUSTER_NODEGROUP_NAME="control"
