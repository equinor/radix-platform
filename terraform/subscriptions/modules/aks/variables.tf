variable "subscription" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "resource_group" {
  type = string
}

variable "location" {
  type = string
}

variable "dns_prefix" {
  type = string
}

variable "aks_version" {
  type = string
}

variable "authorized_ip_ranges" {
  type = list(string)
}

variable "developers" {
  type = list(string)
  # default = []
}

variable "tenant_id" {
  type    = string
  default = "3aa4a235-b6e2-48d5-9195-7fcf05b459b0"
}

variable "systempool" {
  type = object({
    vm_size   = string
    tags      = optional(map(string))
    min_nodes = number
    max_nodes = number
    os_sku    = optional(string, "Ubuntu")
    # Required to change vm_size (and other rotation-triggering properties) without recreating the cluster
    temporary_name_for_rotation = optional(string, "syspooltmp")
  })
}

variable "identity_aks" {
  type = string
}

variable "identity_kublet_client" {
  type = string
}
variable "identity_kublet_object" {
  type = string
}
variable "identity_kublet_identity_id" {
  type = string
}

variable "defender_workspace_id" {
  type = string
}

variable "outbound_ip_address_ids" {
  type = list(any)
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
    os_disk_size_gb = optional(number) # null keeps the Azure default/current size
    nodepool_os_sku = optional(string, "Ubuntu")
    max_surge       = optional(string) # Set exactly one of max_surge / max_unavailable
    max_unavailable = optional(string)
    # Required to change os_disk_size_gb etc. without destroying the pool; max 12 lowercase alphanumeric chars
    temporary_name_for_rotation = optional(string)
  }))

  validation {
    condition     = alltrue([for k, v in var.nodepools : (v.max_surge == null) != (v.max_unavailable == null)])
    error_message = "Each nodepool must set exactly one of max_surge or max_unavailable."
  }
}

variable "storageaccount_id" {
  description = "The ID of the Storage Account"
  type        = string
}

variable "address_space" {
  description = "Address space"
  type        = string
}

variable "enviroment" {
  description = "Enviroment"
  type        = string
}

variable "containers_workspace_id" {
  type = string
}

variable "vnethub_id" {
  type = string
}

variable "private_dns_zones" {
  description = "Map of private DNS zones with optional resolution policy per zone."
  type = map(object({
    resolution_policy = optional(string, "Default") # Valid values: Default, NxDomainRedirect
  }))
  default = {}
}

variable "cluster_vnet_resourcegroup" {
  type = string
}

variable "hostencryption" {
  type    = bool
  default = false
}

variable "cluster_lock" {
  type    = bool
  default = true
}

variable "enable_workload_identity" {
  description = "Enable workload identity on the AKS cluster."
  type        = bool
  default     = true
}

variable "sku_tier" {
  type    = string
  default = "Standard"
}

variable "node_os_upgrade_channel" {
  type    = string
  default = "None"
}

variable "maintenance_window_node_os" {
  description = "Monthly maintenance window for automatic node OS upgrades. Set to null to leave the maintenance window unscheduled."
  type = object({
    week_index = string # First, Second, Third, Fourth or Last
    # Norway is UTC+1 (CET) / UTC+2 during DST (CEST); AKS only accepts a fixed offset, so this doesn't auto-adjust for DST.
    utc_offset = optional(string, "+01:00")
  })
  default = null
}

variable "upgrade_override" {
  type = object({
    force_upgrade_enabled = bool
    effective_until       = optional(string)
  })
  default = null
}

variable "nsg_name" {
  description = "Network Security Group name."
  type        = string
}

variable "vnet_name" {
  description = "Virtual Network name."
  type        = string
}

variable "subnet_name" {
  description = "Subnet name."
  type        = string
}

variable "enable_ddos_protection_plan" {
  description = "Enable DDoS protection plan on VNet."
  type        = bool
  default     = false
}

variable "ddos_protection_plan_id" {
  description = "Resource ID of the DDoS protection plan."
  type        = string
  default     = "/subscriptions/ded7ca41-37c8-4085-862f-b11d21ab341a/resourceGroups/rg-protection-we/providers/Microsoft.Network/ddosProtectionPlans/ddos-protection"
}

variable "enable_network_lock" {
  description = "Enable management lock on the VNet."
  type        = bool
  default     = false
}

variable "network_lock_name" {
  description = "Management lock name for the VNet lock."
  type        = string
}

variable "hub_virtual_network_name" {
  description = "Hub virtual network name used by hub_to_cluster peering."
  type        = string
}

variable "hub_to_cluster_peering_name" {
  description = "Peering name for hub to cluster direction."
  type        = string
}

variable "cluster_to_hub_peering_name" {
  description = "Peering name for cluster to hub direction."
  type        = string
}

variable "cluster_to_hub_resource_group" {
  description = "Resource group of the cluster VNet for the cluster_to_hub peering."
  type        = string
}

variable "private_dns_zone_link_name" {
  description = "Private DNS zone virtual network link name."
  type        = string
}

variable "monitor_data_collection_rule_name" {
  description = "Data collection rule name."
  type        = string
}

variable "data_collection_endpoint_enabled" {
  description = "Route Container Insights configuration access and ingestion through a data collection endpoint (required with AMPLS). Must be a plan-time constant."
  type        = bool
  default     = false
  nullable    = false
}

variable "data_collection_endpoint_id" {
  description = "ID of the data collection endpoint. Required when data_collection_endpoint_enabled is true."
  type        = string
  default     = null
}

variable "monitor_interval" {
  description = "Container insights collection interval."
  type        = string
  default     = "1m"

  validation {
    condition     = contains(["1m", "5m"], var.monitor_interval)
    error_message = "monitor_interval must be one of: 1m, 5m."
  }
}

variable "tags" {
  description = "Tags to apply to the AKS cluster."
  type        = map(string)
  default     = {}
}

variable "scalediagnostic_enabled" {
  description = "Enable diagnostics for cluster autoscaler and karpenter events."
  type        = bool
  default     = false
}