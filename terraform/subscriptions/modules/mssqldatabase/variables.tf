variable "subscription" {
  description = "The subscription ID"
  type        = string
}

variable "administrator_login" {
  default = "radix"
  type    = string
}
variable "administrator_password" {
  type    = string
  default = ""
}
variable "admin_adgroup" {
  type = string
}
variable "managed_identity_admin_name" {
  type = string
}
variable "location" {
  default = "northeurope"
  type    = string
}
variable "minimum_tls_version" {
  default = "1.2"
  type    = string
}
variable "server_name" {
  type = string
}
variable "rg_name" {
  type = string
}
variable "server_version" {
  default = "12.0"
  type    = string
}
variable "public_network_access_enabled" {
  default = false
  type    = bool
}
variable "azuread_authentication_only" {
  default = false
  type    = bool
}
variable "env" {
  type = string
}
variable "vnet_resource_group" {
  type = string
}
variable "common_resource_group" {
  type = string
}

variable "database_name" {
  type = string
}
variable "collation" {
  type    = string
  default = "SQL_Latin1_General_CP1_CI_AS"
}
variable "max_size_gb" {
  type    = number
  default = 250
}
variable "read_scale" {
  type    = bool
  default = false
}
variable "sku_name" {
  type    = string
  default = "S0"
}
variable "zone_redundant" {
  type    = bool
  default = true
}
variable "tags" {
  type    = map(string)
  default = {}
}
variable "database_tags" {
  type    = map(string)
  default = {}
}

variable "network_security_perimeter_profile_id" {
  description = "Network security perimeter profile ID to associate with the SQL server."
  type        = string
  default     = null
}

variable "virtual_network" {
  type    = string
  default = "vnet-hub"
}

variable "admin_federated_credentials" {
  type = map(object({
    issuer  = string
    subject = string
  }))
}
variable "audit_storageaccount_name" {
  type = string
}

variable "audit_retention_in_days" {
  description = "Days to keep SQL server audit logs. Azure Policy requires at least 90 days, or 0 for unlimited."
  type        = number
  default     = 90

  validation {
    condition     = var.audit_retention_in_days == 0 || var.audit_retention_in_days >= 90
    error_message = "audit_retention_in_days must be 0 (unlimited) or at least 90."
  }
}
