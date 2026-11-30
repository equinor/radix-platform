variable "configfile" {
  type    = string
  default = "../config.yaml"
}

variable "private_dns_zones" {
  description = "Private DNS zone names with optional resolution policies. Default is Default unless explicitly overridden."
  type = map(object({
    resolution_policy = optional(string, "Default") # Valid values: Default, NxDomainRedirect
  }))
  default = {
    "private.radix.equinor.com"                   = {}
    "privatelink.azconfig.io"                     = {}
    "privatelink.azurecr.io"                      = {}
    "privatelink.blob.core.windows.net"           = {}
    "privatelink.cassandra.cosmos.azure.com"      = {}
    "privatelink.cognitiveservices.azure.com"     = {}
    "privatelink.database.windows.net"            = { resolution_policy = "NxDomainRedirect" }
    "privatelink.dfs.core.windows.net"            = {}
    "privatelink.documents.azure.com"             = {}
    "privatelink.file.core.windows.net"           = {}
    "privatelink.gremlin.cosmos.azure.com"        = {}
    "privatelink.mariadb.database.azure.com"      = {}
    "privatelink.mongo.cosmos.azure.com"          = {}
    "privatelink.mysql.database.azure.com"        = {}
    "privatelink.openai.azure.com"                = {}
    "privatelink.postgres.cosmos.azure.com"       = {}
    "privatelink.postgres.database.azure.com"     = {}
    "privatelink.queue.core.windows.net"          = {}
    "privatelink.radix.equinor.com"               = {}
    "privatelink.redis.cache.windows.net"         = {}
    "privatelink.redisenterprise.cache.azure.net" = {}
    "privatelink.services.ai.azure.com"           = {}
    "privatelink.servicebus.windows.net"          = {}
    "privatelink.table.core.windows.net"          = {}
    "privatelink.table.cosmos.azure.com"          = {}
    "privatelink.vaultcore.azure.net"             = {}
    "privatelink.web.core.windows.net"            = {}
    "privatelink.northeurope.kusto.windows.net"   = {}
    "privatelink.westeurope.kusto.windows.net"    = {}
    "privatelink.swedencentral.kusto.windows.net" = {}
    "privatelink.redis.azure.net"                 = {}
    "privatelink.notebooks.azure.net"             = {}
    "privatelink.api.azureml.ms"                  = {}
  }
}

locals {
  config        = yamldecode(file(var.configfile))
  ampls_config  = lookup(local.config, "ampls", {})
  ampls_enabled = lookup(local.ampls_config, "ampls_enabled", false)
  # Cluster VNets are linked to the Azure Monitor zones only when explicitly enabled per environment,
  # so AMPLS can be provisioned without redirecting agent traffic to the private endpoint yet.
  ampls_cluster_dns_links_enabled = local.ampls_enabled && lookup(local.ampls_config, "ampls_cluster_dns_links_enabled", false)
  ampls_private_dns_zones = {
    "privatelink.monitor.azure.com"             = { resolution_policy = "NxDomainRedirect" }
    "privatelink.oms.opinsights.azure.com"      = { resolution_policy = "NxDomainRedirect" }
    "privatelink.ods.opinsights.azure.com"      = { resolution_policy = "NxDomainRedirect" }
    "privatelink.agentsvc.azure-automation.net" = { resolution_policy = "NxDomainRedirect" }
  }
}

output "environment" {
  value = local.config.environment
}

output "new_environment" {
  value = try(local.config.new_environment, local.config.environment)
}

output "location" {
  value = local.config.location
}

output "common_resource_group" {
  value = "common-${local.config.environment}"
}
output "cluster_resource_group" { # C1 resource are called "platform", so until then this has to be handled specially
  value = lookup(local.config, "cluster_resource_group", "clusters-${local.config.environment}")
}
output "public_ip_resource_group" {
  value = try(local.config.network.public_ip_resource_group, null)
}
output "vnet_resource_group" {
  value = try(local.config.network.vnet_hub_resourcegroup, null)
}
output "key_vault_name" {
  value = "radix-keyv-${local.config.environment}"
}

output "log_storageaccount_name" {
  value = "radixlog${local.config.environment}"
}
output "backend" {
  value = local.config.backend
}

output "subscription" {
  value = local.config.backend.subscription_id
}

output "subscription_shortname" {
  value = local.config.subscription_shortname
}

output "grafana_ar_reader_display_name" {
  value       = "radix-ar-grafana-logreader-extmon"
  description = "App Registration created in tenant/entra/grafana.tf. Used by grafana to query Log Analytics Workspaces"
}

output "private_dns_zones" {
  description = "All private DNS zones to create in the hub VNet, including the Azure Monitor zones when AMPLS is enabled."
  value = merge(
    var.private_dns_zones,
    local.ampls_enabled ? local.ampls_private_dns_zones : {}
  )
}

output "cluster_private_dns_zones" {
  description = "Private DNS zones to link to cluster VNets. The Azure Monitor zones are included only when ampls_cluster_dns_links_enabled is true."
  value = merge(
    var.private_dns_zones,
    local.ampls_cluster_dns_links_enabled ? local.ampls_private_dns_zones : {}
  )
}

output "ampls_enabled" {
  description = "Whether Azure Monitor Private Link is enabled for this environment."
  value       = local.ampls_enabled
}

output "radix_log_api_mi_name" {
  value = "radix-id-log-api-${local.config.environment}"
}

output "developers" {
  value = lookup(local.config, "developers", null)
}

output "cluster" {
  value = lookup(local.config, "clusters", null)
}

output "networksets" {
  value = lookup(local.config, "networksets", null)
}

output "ar-radix-servicenow-proxy-client" {
  value = "69031e2e-2341-4116-9dff-236fd906514b"
}

output "secondary_location" {
  value = lookup(local.config, "secondary_location", false)
}

output "subscription_contributor" {
  value = local.config.subscription_contributor
}

output "dns_zone_name" {
  value = try(local.config.dnsZone.name, null)
}

output "dns_zone_create_caa_records" {
  value = try(local.config.dnsZone.create_caa_records, false)
}