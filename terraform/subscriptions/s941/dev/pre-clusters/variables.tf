variable "systempool" {
  type = object({
    vm_size   = string
    tags      = optional(map(string))
    min_nodes = number
    max_nodes = number
    os_sku    = optional(string, "AzureLinux")
  })

  default = {
    vm_size = "Standard_B4as_v2"
    tags = {
      "nodepool" = "systempool"
    }
    min_nodes = 2
    max_nodes = 3
  }
}

variable "nodepools" {
  type = map(object({
    vm_size                     = string
    min_count                   = number
    max_count                   = number
    node_count                  = optional(number, 1)
    node_labels                 = optional(map(string))
    node_taints                 = optional(list(string), [])
    os_disk_type                = optional(string, "Managed")
    os_disk_size_gb             = optional(number)
    nodepool_os_sku             = optional(string, "AzureLinux")
    max_surge                   = optional(string) # Set exactly one of max_surge / max_unavailable
    max_unavailable             = optional(string)
    temporary_name_for_rotation = optional(string)
  }))
  default = {
    memory2v1 = {
      vm_size    = "Standard_B4as_v2"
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
      vm_size    = "Standard_NC4as_T4_v3"
      min_count  = 0
      max_count  = 1
      node_count = 0
      max_surge  = "1" # One node at a time; limits extra GPU VMs (scarce quota/capacity)
      node_labels = {
        "radix-nodetype" = "gpu-nvidia-1-v1"
      }
      node_taints  = ["radix-nodetype=gpu-nvidia-1-v1:NoSchedule"]
      os_disk_type = "Ephemeral"
    }
    armpipepool = {
      vm_size   = "Standard_B4ps_v2"
      min_count = 1
      max_count = 4
      node_labels = {
        "nodepooltasks" = "jobs"
      }
      node_taints                 = ["nodepooltasks=jobs:NoSchedule"]
      os_disk_size_gb             = 600
      temporary_name_for_rotation = "armpipetmp"
      max_surge                   = "33%" # Small pool (max 4); AKS recommended default, 1-2 nodes per batch
    }
    armuserpool = {
      vm_size         = "Standard_B4ps_v2"
      min_count       = 1
      max_count       = 4
      max_unavailable = "1" # In-place upgrade; surge fails due to Standard_B4ps_v2 capacity
    }
    x86pipepool = {
      vm_size   = "Standard_B4as_v2"
      min_count = 1
      max_count = 4
      node_labels = {
        "nodepooltasks" = "jobs"
      }
      node_taints                 = ["nodepooltasks=jobs:NoSchedule"]
      os_disk_size_gb             = 600
      temporary_name_for_rotation = "x86pipetmp"
      max_surge                   = "33%" # Small pool (max 4); AKS recommended default, 1-2 nodes per batch
    }
    x86userpool = {
      vm_size   = "Standard_B4as_v2"
      min_count = 1
      max_count = 4
      max_surge = "1" # Small pool (max 4); one node at a time is fast enough and needs minimal extra capacity
    }
  }
}
