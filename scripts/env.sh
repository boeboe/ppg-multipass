#!/usr/bin/env bash

# Configuration for pratexo central cluster
export CLUSTER_VM_NAMES=("clusternode1" "clusternode2" "clusternode3")
export CLUSTER_VM_MEMORY="8G"
export CLUSTER_VM_DISK="20G"
export CLUSTER_VM_CPUS=2
export CLUSTER_VM_IMAGE="24.04"
export CLUSTER_NODEGROUP_NAME="control"
