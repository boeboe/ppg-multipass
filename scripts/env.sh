#!/usr/bin/env bash

# General configuration
export CLUSTER_CONFIG=${CLUSTER_CONFIG:-"singlenode"} # singlenode, doublenode, triplenode
export ALPHA_NODE_ENABLED=${ALPHA_NODE_ENABLED:-"true"} # true or false
export BACKUP_NODE_ENABLED=${BACKUP_NODE_ENABLED:-"false"} # true or false
export MONITOR_NODE_ENABLED=${MONITOR_NODE_ENABLED:-"false"} # true or false

export NEXUS_USERNAME="bartvanbos"
export NEXUS_PASSWORD="wfnreosroFKLEID136"
export NEXUS_DOCKER_URL="pratexonexus.pratexo.com"
export NEXUS_HELM_REPO_URL="https://pratexonexus.pratexo.com/repository/helm"
export NEXUS_SNAP_REPO_URL="https://pratexonexus.pratexo.com/repository/snap-repo/"

export TECHNITIUM_BASE_URL="http://192.168.0.135:5380"
export TECHNITIUM_USERNAME="admin"
export TECHNITIUM_PASSWORD="pratexo"

# Check required environment variables
required_vars=(CLUSTER_CONFIG ALPHA_NODE_ENABLED BACKUP_NODE_ENABLED MONITOR_NODE_ENABLED)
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
  export ALPHA_VM_DISK="10G"
  export ALPHA_VM_CPUS=1
  export ALPHA_VM_IMAGE="24.04"
fi

# Monitoring node configuration
if [ "${MONITOR_NODE_ENABLED}" = "true" ]; then
  export MONITOR_VM_NAME="monitornode"
  export MONITOR_VM_MEMORY="2G"
  export MONITOR_VM_DISK="20G"
  export MONITOR_VM_CPUS=2
  export MONITOR_VM_IMAGE="24.04"
fi

# Backup node configuration
if [ "${BACKUP_NODE_ENABLED}" = "true" ]; then
  export BACKUP_VM_NAME="backupnode"
  export BACKUP_VM_MEMORY="2G"
  export BACKUP_VM_DISK="20G"
  export BACKUP_VM_CPUS=2
  export BACKUP_VM_IMAGE="24.04"
fi

# Load configuration based on CLUSTER_CONFIG
case "${CLUSTER_CONFIG}" in
  singlenode)
    export CLUSTER_VM_NAMES=("clusternode1")
    export CLUSTER_VM_MEMORY="16G"
    export CLUSTER_VM_DISK="100G"
    export CLUSTER_VM_CPUS=6
    export CLUSTER_VM_IMAGE="24.04"
    export CLUSTER_NODEGROUP_NAME="control"
    export CLUSTER_DEPLOYMENT_TEMPLATE="templates/deployment-singlenode.json"
    ;;

  doublenode)
    export CLUSTER_VM_NAMES=("clusternode1" "clusternode2")
    export CLUSTER_VM_MEMORY="8G"
    export CLUSTER_VM_DISK="80G"
    export CLUSTER_VM_CPUS=3
    export CLUSTER_VM_IMAGE="24.04"
    export CLUSTER_NODEGROUP_NAME="control"
    export CLUSTER_DEPLOYMENT_TEMPLATE="templates/deployment-doublenode.json"
    ;;

  triplenode)
    export CLUSTER_VM_NAMES=("clusternode1" "clusternode2" "clusternode3")
    export CLUSTER_VM_MEMORY="8G"
    export CLUSTER_VM_DISK="70G"
    export CLUSTER_VM_CPUS=3
    export CLUSTER_VM_IMAGE="24.04"
    export CLUSTER_NODEGROUP_NAME="control"
    export CLUSTER_DEPLOYMENT_TEMPLATE="templates/deployment-triplenode.json"
    ;;

  *)
    echo "Invalid CLUSTER_CONFIG value: ${CLUSTER_CONFIG}. Allowed values are SINGLE_NODE, DOUBLE_NODE, TRIPLE_NODE."
    exit 1
    ;;
esac
