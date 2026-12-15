module "base" {
  source                     = "../../../modules/base-infrastructure"
  clusters_resource_group_id = module.resourcegroup_clusters.data.id
  ampls = {
    ampls_enabled               = module.config.ampls_enabled
    ampls_name                  = "radix-ampls-${module.config.new_environment}"
    ampls_resource_group        = "common-${module.config.new_environment}"
    ampls_private_endpoint_name = "pe-ampls-${module.config.new_environment}"
  }
  network_security_perimeter = {
    name                = "network-perimeter-${module.config.environment}"
    resource_group_name = module.config.common_resource_group
  }
  keyvault = {
    name                       = "radix-keyv-${module.config.environment}"
    resource_group_name        = module.config.common_resource_group
    config_name                = "radix-config-${module.config.environment}"
    config_resource_group_name = "common-${module.config.new_environment}"
    subscription_contributor   = module.config.subscription_contributor
    secrets_user_id            = module.acr.azurerm_container_registry_credential_id
    lock_creator_role_name     = "Radix Key Vault Lock Creator ${module.config.new_environment}"
  }
  gitrunner = {
    locker_name                = "radix-id-gitrunner-locker-${module.config.new_environment}"
    locker_resource_group_name = module.config.common_resource_group
    federated_credential_name  = "radix-platform-env-${module.config.new_environment}"
  }
  grafana = {
    environment                  = module.config.environment
    server_name                  = "s940-radix-grafana-platform-prod"
    private_networking_enabled   = true
    backup_retention_days        = 14
    geo_redundant_backup_enabled = true
    sku_name                     = "B_Standard_B2ms"
    storage_size_gb              = 20
    sql_admin_display_name       = data.azuread_group.sql_admin.display_name
    database_name                = "grafana"
  }
  enable_resource_locks              = true
  vnet_resource_group                = module.config.vnet_resource_group
  common_resource_group              = module.config.common_resource_group
  log_analytics_workspace_id         = module.loganalytics.workspace_id
  location                           = module.config.location
  managed_resource_group_names       = ["common-${module.config.new_environment}"] # Added managed resource group "common-c1" for the new environment
  subscription_id                    = data.azurerm_subscription.current.id
  terraform_state_storage_account_id = data.azurerm_storage_account.terraform_state.id
  virtual_network_private_dns_zone   = module.azurerm_virtual_network.data.private_dns_zone
  virtual_network_subnet_id          = module.azurerm_virtual_network.azurerm_subnet_id
}

moved {
  from = module.grafana-mi-server
  to   = module.base.module.grafana-mi-server
}

moved {
  from = module.grafana-mi-admin
  to   = module.base.module.grafana-mi-admin
}

#region External AMPLS workspaces
data "azurerm_key_vault_secret" "external_ampls_ids" {
  name         = "external-ampls-ids"
  key_vault_id = module.base.keyvault_config_id
}

locals {
  external_ampls_workspace_pattern = "(?i)^/subscriptions/(?P<subscription>[^/]+)/resourcegroups/(?P<resource_group>[^/]+)/providers/microsoft\\.operationalinsights/workspaces/(?P<name>[^/]+)$"

  # Only resource IDs are stored in this secret, not credentials.
  external_ampls_workspaces = [
    for id in split(",", nonsensitive(data.azurerm_key_vault_secret.external_ampls_ids.value)) :
    regex(local.external_ampls_workspace_pattern, trimspace(id))
  ]

  external_ampls_workspace_ids = {
    for workspace in local.external_ampls_workspaces :
    workspace.name => format(
      "/subscriptions/%s/resourceGroups/%s/providers/Microsoft.OperationalInsights/workspaces/%s",
      workspace.subscription,
      workspace.resource_group,
      workspace.name
    )
  }
}

resource "azurerm_monitor_private_link_scoped_service" "external_workspaces" {
  for_each = local.external_ampls_workspace_ids

  name                = each.key
  resource_group_name = "common-${module.config.new_environment}"
  scope_name          = module.base.ampls_name
  linked_resource_id  = each.value
}
#endregion External AMPLS workspaces

output "radix_id_gitrunner_locker_client_id" {
  value = module.base.radix_id_gitrunner_locker_client_id
}
