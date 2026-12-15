variable "network_security_perimeter_name" {
  description = "Name the network security perimeter."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group containing the network security perimeter."
  type        = string
}

variable "location" {
  description = "Azure region for the network security perimeter."
  type        = string
}

variable "profile_name" {
  description = "Name of the network security perimeter profile."
  type        = string
  default     = "defaultProfile"
}

variable "associations" {
  description = "Named resource associations for the network security perimeter profile. All associations are Enforced."
  type = map(object({
    name        = string
    resource_id = string
  }))
  default = {}
}

variable "inbound_access_rules" {
  description = "Named inbound access rules for the network security perimeter profile. Each rule must set exactly one of address_prefixes, service_tags or subscription_ids."
  type = map(object({
    address_prefixes = optional(list(string))
    service_tags     = optional(list(string))
    subscription_ids = optional(list(string))
  }))
  default = {}

  validation {
    condition = alltrue([
      for rule in values(var.inbound_access_rules) :
      length([for v in [rule.address_prefixes, rule.service_tags, rule.subscription_ids] : v if v != null]) == 1
    ])
    error_message = "Each inbound access rule must set exactly one of address_prefixes, service_tags or subscription_ids."
  }
}
