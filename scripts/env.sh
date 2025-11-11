#!/usr/bin/env bash

# General configuration
export CLUSTER_CONFIG=${CLUSTER_CONFIG:-"singlenode"} # singlenode, doublenode
export ALPHA_NODE_ENABLED=${ALPHA_NODE_ENABLED:-"true"} # true or false
export EDGE_NODE_ENABLED=${EDGE_NODE_ENABLED:-"true"} # true or false

# Check required environment variables
required_vars=(CLUSTER_CONFIG ALPHA_NODE_ENABLED EDGE_NODE_ENABLED)
for var in "${required_vars[@]}"; do
  if [ -z "${!var}" ]; then
    echo "Error: Environment variable $var is not set."
    exit 1
  fi
done

# Alpha node configuration
if [ "${ALPHA_NODE_ENABLED}" = "true" ]; then
  export ALPHA_VM_NAME="alphanode"
  export ALPHA_VM_MEMORY="2G"
  export ALPHA_VM_DISK="15G"
  export ALPHA_VM_CPUS=1
  export ALPHA_VM_IMAGE="24.04"
fi

# Edge node configuration
if [ "${EDGE_NODE_ENABLED}" = "true" ]; then
  export EDGE_VM_NAME="edgenode"
  export EDGE_VM_MEMORY="4G"
  export EDGE_VM_DISK="20G"
  export EDGE_VM_CPUS=2
  export EDGE_VM_IMAGE="24.04"
fi

# Load configuration based on CLUSTER_CONFIG
case "${CLUSTER_CONFIG}" in
  singlenode)
    export CLUSTER_VM_NAMES=("clusternode1")
    export CLUSTER_VM_MEMORY="14G"
    export CLUSTER_VM_DISK="100G"
    export CLUSTER_VM_CPUS=8
    export CLUSTER_VM_IMAGE="24.04"
    export CLUSTER_NODEGROUP_NAME="control"
    export CLUSTER_DEPLOYMENT_TEMPLATE="templates/deployment-singlenode.json"
    ;;

  doublenode)
    export CLUSTER_VM_NAMES=("clusternode1" "clusternode2")
    export CLUSTER_VM_MEMORY="7G"
    export CLUSTER_VM_DISK="50G"
    export CLUSTER_VM_CPUS=4
    export CLUSTER_VM_IMAGE="24.04"
    export CLUSTER_NODEGROUP_NAME="control"
    export CLUSTER_DEPLOYMENT_TEMPLATE="templates/deployment-doublenode.json"
    ;;

  *)
    echo "Invalid CLUSTER_CONFIG value: ${CLUSTER_CONFIG}. Allowed values are SINGLE_NODE, DOUBLE_NODE, TRIPLE_NODE."
    exit 1
    ;;
esac
