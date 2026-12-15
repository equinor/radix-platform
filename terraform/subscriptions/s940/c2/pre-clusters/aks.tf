data "azurerm_user_assigned_identity" "aks" {
  name                = "radix-id-aks-${module.config.environment}"
  resource_group_name = module.config.common_resource_group
}

data "azurerm_user_assigned_identity" "akskubelet" {
  name                = "radix-id-akskubelet-${module.config.environment}"
  resource_group_name = module.config.common_resource_group
}

data "azurerm_log_analytics_workspace" "defender" {
  name                = "radix-logs-${module.config.environment}"
  resource_group_name = module.config.common_resource_group
}

data "azurerm_log_analytics_workspace" "containers" {
  name                = "radix-container-logs-c2-prod"
  resource_group_name = module.config.common_resource_group
}

data "azurerm_monitor_data_collection_endpoint" "this" {
  count               = module.config.ampls_enabled ? 1 : 0
  name                = module.config.data_collection_endpoint_name
  resource_group_name = module.config.common_resource_group
}

data "azurerm_virtual_network" "hub" {
  name                = "vnet-hub"
  resource_group_name = module.config.vnet_resource_group
}

data "github_repository" "radix_private" {
  full_name = "equinor/radix-private"
}

data "github_repository_file" "ip_addresses" {
  repository = data.github_repository.radix_private.name
  branch     = data.github_repository.radix_private.default_branch
  file       = "docs/infrastructure/ip-addresses.yaml"
}

locals {
  ip_addresses         = yamldecode(data.github_repository_file.ip_addresses.content)
  authorized_ip_ranges = concat(local.ip_addresses["bouvet"], local.ip_addresses["equinor"])
}

locals {
  systempool_variants = {
    systempool    = var.systempool
    systempool_v1 = var.systempool_v1
  }

  nodepools_variants = {
    nodepools    = var.nodepools
    nodepools_v1 = var.nodepools_v1
  }

  # Node OS maintenance runs on the third Wednesday of the month
  node_os_maintenance_week_index = "Third"
}

module "aks" {
  source                            = "../../../modules/aks"
  for_each                          = module.config.cluster
  cluster_name                      = each.key
  resource_group                    = lookup(module.config.cluster[each.key], "cluster_resource_group", module.config.cluster_resource_group)
  location                          = module.config.location
  dns_prefix                        = lookup(module.config.cluster[each.key], "dns_prefix", "${each.key}-${lookup(module.config.cluster[each.key], "cluster_resource_group", module.config.cluster_resource_group)}-${substr(module.config.subscription, 0, 6)}")
  outbound_ip_address_ids           = module.config.networksets[each.value.networkset].egress
  storageaccount_id                 = data.azurerm_storage_account.this.id
  address_space                     = module.config.networksets[each.value.networkset].vnet
  enviroment                        = module.config.environment
  aks_version                       = each.value.aksversion
  authorized_ip_ranges              = local.authorized_ip_ranges
  nodepools                         = lookup(local.nodepools_variants, lookup(each.value, "nodepools", "nodepools"), var.nodepools)
  systempool                        = lookup(local.systempool_variants, lookup(each.value, "systempool", "systempool"), var.systempool)
  identity_aks                      = data.azurerm_user_assigned_identity.aks.id
  identity_kublet_client            = data.azurerm_user_assigned_identity.akskubelet.client_id
  identity_kublet_object            = data.azurerm_user_assigned_identity.akskubelet.principal_id
  identity_kublet_identity_id       = data.azurerm_user_assigned_identity.akskubelet.id
  defender_workspace_id             = data.azurerm_log_analytics_workspace.defender.id
  containers_workspace_id           = data.azurerm_log_analytics_workspace.containers.id
  developers                        = module.config.developers
  subscription                      = module.config.subscription
  vnethub_id                        = data.azurerm_virtual_network.hub.id
  nsg_name                          = "nsg-${each.key}"
  vnet_name                         = "vnet-${each.key}"
  subnet_name                       = "subnet-${each.key}"
  hub_virtual_network_name          = data.azurerm_virtual_network.hub.name
  hub_to_cluster_peering_name       = lookup(module.config.cluster[each.key], "hub_to_cluster_peering", "hub-to-vnet-${each.key}") #"hub-to-vnet-${each.key}"
  cluster_to_hub_peering_name       = lookup(module.config.cluster[each.key], "cluster_to_hub_peering", "vnet-${each.key}-to-hub") #"vnet-${each.key}-to-hub"
  private_dns_zones                 = module.config.private_dns_zones
  cluster_vnet_resourcegroup        = data.azurerm_virtual_network.hub.resource_group_name
  cluster_to_hub_resource_group     = lookup(module.config.cluster[each.key], "cluster_resource_group", module.config.cluster_resource_group)
  enable_ddos_protection_plan       = true
  enable_network_lock               = true
  network_lock_name                 = "vnet-${each.key}-CanNotDelete-Lock"
  private_dns_zone_link_name        = "${each.key}-link"
  monitor_data_collection_rule_name = "MSCI-${module.config.location}-${each.key}"
  data_collection_endpoint_enabled  = module.config.ampls_enabled
  data_collection_endpoint_id       = one(data.azurerm_monitor_data_collection_endpoint.this[*].id)
  hostencryption                    = lookup(module.config.cluster[each.key], "hostencryption", true)
  scalediagnostic_enabled           = lookup(module.config.cluster[each.key], "scalediagnostic_enabled", false)
  node_os_upgrade_channel           = lookup(module.config.cluster[each.key], "node_os_planned_updates_enabled", false) ? "NodeImage" : "None"
  maintenance_window_node_os = lookup(module.config.cluster[each.key], "node_os_planned_updates_enabled", false) ? {
    week_index = local.node_os_maintenance_week_index
  } : null
}

module "maintenance_alert" {
  source                                 = "../../../modules/maintenance-alert"
  for_each                               = module.config.cluster
  cluster_name                           = each.key
  enabled                                = lookup(module.config.cluster[each.key], "node_os_planned_updates_enabled", false)
  resource_group_name                    = lookup(module.config.cluster[each.key], "cluster_resource_group", module.config.cluster_resource_group)
  location                               = module.config.location
  log_analytics_workspace_id             = data.azurerm_log_analytics_workspace.containers.id
  diagnostics_log_analytics_workspace_id = data.azurerm_log_analytics_workspace.defender.id
  key_vault_name                         = "radix-config-${module.config.environment}"
  key_vault_resource_group               = module.config.common_resource_group
  email_address                          = "radix@statoilsrm.onmicrosoft.com"
  week_index                             = local.node_os_maintenance_week_index
  day_of_week                            = module.aks[each.key].node_os_maintenance_schedule.day_of_week
  start_time                             = module.aks[each.key].node_os_maintenance_schedule.start_time
  duration_hours                         = module.aks[each.key].node_os_maintenance_schedule.duration
  days_before                            = 7
}

locals {
  flattened_vnets = {
    for key, value in module.aks : key => {
      cluster     = key
      vnet_name   = value.vnet.name
      vnet_id     = value.vnet.id
      subnet_id   = value.subnet.id
      subnet_name = value.subnet.name
    }
  }
}

output "vnets" {
  value = local.flattened_vnets
}

output "oidc_issuer_url" {
  value = module.clusters.oidc_issuer_url
}
