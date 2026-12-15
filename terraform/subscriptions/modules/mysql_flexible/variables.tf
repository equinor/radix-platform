variable "administrator_login" {
  default = "radix"
  type    = string
}

variable "manage_administrator_password" {
  description = "Whether to generate and manage a MySQL administrator password."
  type        = bool
  default     = true
}

variable "location" {
  default = "northeurope"
  type    = string
}

variable "server_name" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "zone" {
  type    = number
  default = 2
}

variable "backup_retention_days" {
  type    = number
  default = 14
}

variable "geo_redundant_backup_enabled" {
  type    = bool
  default = true
}

variable "sku_name" {
  type = string
}

variable "storage_size_gb" {
  description = "MySQL server storage size in GB, or null to leave it unmanaged."
  type        = number
  default     = null
}

variable "mysql_version" {
  type = number
}

variable "public_network_access" {
  description = "Public network access mode, or null to leave it unmanaged."
  type        = string
  default     = "Disabled"
}

variable "identity_ids" {
  type = string
}

variable "sql_admin_display_name" {
  type = string
}

variable "database_name" {
  type = string
}

variable "vnet_resource_group" {
  type = string
}

variable "private_networking_enabled" {
  description = "Whether to manage a private endpoint and DNS record."
  type        = bool
  default     = true
}

variable "virtual_network" {
  type    = string
  default = "vnet-hub"
}

variable "generate_invisible_primary" {
  type    = string
  default = "Off"
}