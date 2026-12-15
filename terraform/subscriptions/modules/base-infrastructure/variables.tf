variable "gitrunner" {
  description = "GitHub runner locker identity owned by this environment, and the federated credential that lets the radix-platform GitHub workflow assume it."
  type = object({
    locker_name                = string
    locker_resource_group_name = string
    federated_credential_name  = string
  })
}

variable "location" {
  description = "Azure location for the managed identity."
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace for Logic App diagnostics."
  type        = string
}

variable "common_resource_group" {
  description = "Common resource group name for shared resources."
  type        = string
}

variable "vnet_resource_group" {
  description = "Resource group containing the virtual network."
  type        = string
}

variable "managed_resource_group_names" {
  description = "Additional resource groups managed by this module."
  type        = list(string)
  default     = []
}

variable "keyvault" {
  description = "Key Vaults owned by this environment: the main vault, the config vault, and the custom lock creator role granted to the GitHub runner locker."
  type = object({
    name                       = string
    resource_group_name        = string
    config_name                = string
    config_resource_group_name = string
    subscription_contributor   = string
    secrets_user_id            = string
    lock_creator_role_name     = string
  })
}

variable "subscription_id" {
  description = "Full Azure subscription resource ID for the custom role."
  type        = string
}

variable "terraform_state_storage_account_id" {
  description = "Storage account where the locker can read Terraform state."
  type        = string
}

variable "enable_resource_locks" {
  description = "Grant Key Vault lock creation and cluster resource group lock management."
  type        = bool
  default     = false
}

variable "clusters_resource_group_id" {
  description = "Cluster resource group to lock. Required when resource locks are enabled."
  type        = string
  default     = null

  validation {
    condition     = !var.enable_resource_locks || var.clusters_resource_group_id != null
    error_message = "clusters_resource_group_id must be provided when enable_resource_locks is true."
  }
}

variable "ampls" {
  description = "Radix AMPLS settings. The shared AMPLS instance and its private endpoint are created only when ampls_enabled is true."
  type = object({
    ampls_enabled               = optional(bool, false)
    ampls_name                  = optional(string)
    ampls_resource_group        = optional(string)
    ampls_private_endpoint_name = optional(string)
  })
  default = null

  validation {
    condition     = !try(var.ampls.ampls_enabled, false) || try(trimspace(var.ampls.ampls_name) != "", false)
    error_message = "ampls.ampls_name must be provided when ampls.ampls_enabled is true."
  }

  validation {
    condition     = !try(var.ampls.ampls_enabled, false) || try(trimspace(var.ampls.ampls_resource_group) != "", false)
    error_message = "ampls.ampls_resource_group must be provided when ampls.ampls_enabled is true."
  }

  validation {
    condition     = !try(var.ampls.ampls_enabled, false) || try(trimspace(var.ampls.ampls_private_endpoint_name) != "", false)
    error_message = "ampls.ampls_private_endpoint_name must be provided when ampls.ampls_enabled is true."
  }
}

variable "virtual_network_private_dns_zone" {
  description = "Private DNS zones available to the AMPLS private endpoint."
  type        = map(any)
  default     = {}
}

variable "virtual_network_subnet_id" {
  description = "Subnet ID for the AMPLS private endpoint."
  type        = string
  default     = null

  validation {
    condition     = !try(var.ampls.ampls_enabled, false) || try(trimspace(var.virtual_network_subnet_id) != "", false)
    error_message = "virtual_network_subnet_id must be provided when AMPLS is enabled."
  }
}

variable "easyauth" {
  description = "Radix EasyAuth settings. EasyAuth (app registration, Dex managed identity and Postgres server) is created only when set."
  type = object({
    app_display_name          = string
    allowed_group_objectids   = list(string)
    dex_mi_name               = string
    app_owners                = list(string)
    postgres_server_name      = string
    postgres_admin_group_name = string
    postgres_sku_name         = optional(string, "B_Standard_B1ms")
    postgres_version          = optional(string, "17")
    postgres_storage_mb       = optional(number, 32768)
  })
  default = null

  validation {
    condition     = var.easyauth == null || length(try(var.easyauth.allowed_group_objectids, [])) > 0
    error_message = "easyauth.allowed_group_objectids must contain at least one group."
  }
}

variable "grafana" {
  description = "Grafana MySQL and managed identity settings."
  type = object({
    environment                  = string
    server_name                  = string
    administrator_login          = optional(string)
    mysql_version                = optional(number)
    public_network_access        = optional(string)
    private_networking_enabled   = optional(bool, false)
    generate_invisible_primary   = optional(string)
    backup_retention_days        = number
    geo_redundant_backup_enabled = bool
    sku_name                     = string
    storage_size_gb              = optional(number)
    sql_admin_display_name       = string
    database_name                = string
  })
}

variable "network_security_perimeter" {
  description = "Network security perimeter owned by this environment. Associations are resources attached to the perimeter profile; all associations are Enforced. Inbound access rules are keyed by rule name; each rule sets exactly one of address_prefixes, service_tags or subscription_ids. These rules are added to the default rules (Bouvet, Equinor and radix-github-runner IPs from the config Key Vault, and the AzureContainerRegistry service tag), which are always applied and cannot be overridden."
  type = object({
    name                = string
    resource_group_name = string
    associations = optional(map(object({
      name        = string
      resource_id = string
    })), {})
    inbound_access_rules = optional(map(object({
      address_prefixes = optional(list(string))
      service_tags     = optional(list(string))
      subscription_ids = optional(list(string))
    })), {})
  })

  validation {
    condition     = length(setintersection([for name in keys(var.network_security_perimeter.inbound_access_rules) : lower(name)], [for name in keys(local.default_inbound_access_rules) : lower(name)])) == 0
    error_message = "network_security_perimeter.inbound_access_rules must not use the names of the default rules (${join(", ", keys(local.default_inbound_access_rules))})."
  }
}