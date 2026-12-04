# variable "tenant_id" {
#   description = "Tenant ID"
#   type        = string
# }

# variable "subscription_id" {
#   description = "The subscription ID"
#   type        = string
# }

variable "vault_name" {
  description = "The name of this Key vault."
  type        = string
}

variable "resource_group_name" {
  description = "The name of the resource group to create the resources in."
  type        = string
}

variable "location" {
  description = "The location to create the resources in."
  type        = string
}

variable "soft_delete_retention_days" {
  type    = number
  default = 90
}

variable "purge_protection_enabled" {
  description = "Is purge protection enabled for this Key vault?"
  type        = bool
  default     = true
}

variable "enable_rbac_authorization" {
  description = "Should RBAC authorization be enabled for this Key vault?"
  type        = bool
  default     = true
}

variable "kv_secrets_user_id" {
  description = "The ID of the App that got Key Vault Secrets user permission?"
  type        = string
  default     = ""
}

variable "vnet_resource_group" {
  type = string
}

variable "public_network_access" {
  type    = bool
  default = false
}

variable "testzone" {
  type    = bool
  default = false
}

variable "subscription_contributor" {
  type = string
}

variable "config_key_vault_id" {
  description = "ID of the bootstrap Key Vault."
  type        = string
}

variable "config_key_vault_name" {
  description = "Name of the bootstrap Key Vault."
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace for Logic App diagnostics."
  type        = string
}

variable "network_security_perimeter_enabled" {
  description = "Associate the vault with the network security perimeter. Must be a plan-time constant, since it drives the association count."
  type        = bool
  default     = false
  nullable    = false
}

variable "network_security_perimeter_profile_id" {
  description = "Shared perimeter profile ID. Required when network_security_perimeter_enabled is true; may be unknown at plan time."
  type        = string
  default     = null
}
