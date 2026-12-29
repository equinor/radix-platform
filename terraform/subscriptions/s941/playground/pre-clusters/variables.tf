variable "systempool" {
  type = object({
    vm_size   = string
    tags      = optional(map(string))
    min_nodes = number
    max_nodes = number
    os_sku    = optional(string, "AzureLinux")
  })

  default = {
    vm_size = "Standard_B8as_v2"
    tags = {
      "nodepool" = "systempool"
    }
    min_nodes = 3
    max_nodes = 4
  }
}

variable "nodepools" {
  type = map(object({
    vm_size         = string
    min_count       = number
    max_count       = number
    node_count      = optional(number, 1)
    node_labels     = optional(map(string))
    node_taints     = optional(list(string), [])
    os_disk_type    = optional(string, "Managed")
    nodepool_os_sku = optional(string, "AzureLinux")
    max_surge       = optional(string) # Set exactly one of max_surge / max_unavailable
    max_unavailable = optional(string)
  }))
  default = {
    memory2v1 = {
      vm_size    = "Standard_M96s_2_v3"
      min_count  = 0
      max_count  = 1
      node_count = 0
      max_surge  = "1" # One node at a time; limits extra memory-optimized VMs (scarce quota/capacity)
      node_labels = {
        "radix-nodetype" = "memory-optimized-2-v1"
      }
      node_taints = ["radix-nodetype=memory-optimized-2-v1:NoSchedule"]
    }
    nvidia1v1 = {
      vm_size    = "Standard_NC40ads_H100_v5"
      min_count  = 0
      max_count  = 1
      node_count = 0
      max_surge  = "1" # One node at a time; limits extra GPU VMs (scarce quota/capacity)
      node_labels = {
        "radix-nodetype" = "gpu-nvidia-1-v1"
      }
      node_taints  = ["radix-nodetype=gpu-nvidia-1-v1:NoSchedule"]
      os_disk_type = "Managed" # Standard_NC40ads_H100_v5 fail to boot if disk type is Ephemeral
    }
    nc6sv3 = {
      vm_size    = "Standard_NC40ads_H100_v5"
      min_count  = 0
      max_count  = 1
      node_count = 0
      max_surge  = "1" # One node at a time; limits extra GPU VMs (scarce quota/capacity)
      node_labels = {
        "gpu"                  = "nvidia-v100"
        "gpu-count"            = "1"
        "radix-node-gpu"       = "nvidia-v100"
        "radix-node-gpu-count" = "1"
        "sku"                  = "gpu"
      }
      node_taints  = ["radix-node-gpu-count=1:NoSchedule"]
      os_disk_type = "Managed" # Standard_NC40ads_H100_v5 fail to boot if disk type is Ephemeral
    }
    armpipepool = {
      vm_size   = "Standard_B8ps_v2"
      min_count = 1
      max_count = 4
      node_labels = {
        "nodepooltasks" = "jobs"
      }
      node_taints = ["nodepooltasks=jobs:NoSchedule"]
      max_surge   = "33%" # Small pool (max 4); AKS recommended default, 1-2 nodes per batch
    }
    armuserpool = {
      vm_size   = "Standard_B8ps_v2"
      min_count = 1
      max_count = 4
      max_surge = "33%" # Small pool (max 4); AKS recommended default, 1-2 nodes per batch
    }
    x86pipepool = {
      vm_size   = "Standard_B8as_v2"
      min_count = 1
      max_count = 4
      node_labels = {
        "nodepooltasks" = "jobs"
      }
      node_taints = ["nodepooltasks=jobs:NoSchedule"]
      max_surge   = "33%" # Small pool (max 4); AKS recommended default, 1-2 nodes per batch
    }
    x86userpool = {
      vm_size   = "Standard_B8as_v2"
      min_count = 1
      max_count = 16
      max_surge = "33%" # Medium pool (max 16); AKS recommended default, ~3 batches per upgrade
    }
  }
}

