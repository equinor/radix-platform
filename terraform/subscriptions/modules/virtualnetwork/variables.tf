variable "enviroment" {
  description = "Name of the Enviroment."
  type        = string
}

variable "location" {
  description = "The location/region where the virtual network is created"
  type        = string
}

variable "vnet_resource_group" {
  description = "VNET resource group"
  type        = string
}

variable "private_dns_zones" {
  description = "Private DNS zones"
  type        = list(string)
}

variable "testzone" {
  type    = bool
  default = false
}

variable "vnet_name" {
  description = "Name of the hub virtual network"
  type        = string
  default     = "vnet-hub"
}

variable "address_space" {
  description = "Address space of the hub virtual network"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "subnet_address_prefixes" {
  description = "Address prefixes of the private-links subnet"
  type        = list(string)
  default     = ["10.0.0.0/18"]
}
