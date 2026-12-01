variable "name" {
  description = "Name of the data collection endpoint. Also used for the AMPLS scoped service and perimeter association."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group to create the data collection endpoint in."
  type        = string
}

variable "location" {
  description = "Azure region. Must match the region of the clusters that use this endpoint."
  type        = string
}

variable "ampls_scope_name" {
  description = "Name of the Azure Monitor Private Link Scope to add the endpoint to."
  type        = string
}

variable "ampls_resource_group" {
  description = "Resource group containing the AMPLS instance."
  type        = string
}

variable "public_network_access_enabled" {
  description = "Allow the endpoint to be reached over the internet in addition to the AMPLS private endpoint."
  type        = bool
  default     = false
  nullable    = false
}

variable "network_security_perimeter_enabled" {
  description = "Associate the endpoint with the network security perimeter. Must be a plan-time constant, since it drives the association count."
  type        = bool
  default     = false
  nullable    = false
}

variable "network_security_perimeter_profile_id" {
  description = "Shared perimeter profile ID. Required when network_security_perimeter_enabled is true; may be unknown at plan time."
  type        = string
  default     = null
}
