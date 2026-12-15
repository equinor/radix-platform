module "base" {
  source                     = "../../../modules/base-infrastructure"
  clusters_resource_group_id = module.resourcegroup_clusters.data.id
  ampls = {
    ampls_enabled               = module.config.ampls_enabled
    ampls_name                  = "radix-ampls-${module.config.environment}"
    ampls_resource_group        = module.config.common_resource_group
    ampls_private_endpoint_name = "pe-ampls-${module.config.environment}"
  }
  network_security_perimeter = {
    name                = "network-perimeter-${module.config.environment}"
    resource_group_name = module.config.common_resource_group
  }
  keyvault = {
    name                       = "radix-keyv-${module.config.environment}"
    resource_group_name        = module.config.common_resource_group
    config_name                = "radix-config-${module.config.environment}"
    config_resource_group_name = module.config.common_resource_group
    subscription_contributor   = module.config.subscription_contributor
    secrets_user_id            = module.acr.azurerm_container_registry_credential_id
    lock_creator_role_name     = "Radix Key Vault Lock Creator ${module.config.environment}"
  }
  gitrunner = {
    locker_name                = "radix-id-gitrunner-locker-${module.config.environment}"
    locker_resource_group_name = module.config.common_resource_group
    federated_credential_name  = "radix-platform-env-${module.config.environment}"
  }
  grafana = {
    environment                   = module.config.environment
    server_name                   = "radix-grafana-${module.config.environment}"
    administrator_login           = "radixadmin"
    manage_administrator_password = true
    mysql_version                 = 8.4
    public_network_access         = "Disabled"
    private_networking_enabled    = true
    generate_invisible_primary    = "Off"
    backup_retention_days         = 14
    geo_redundant_backup_enabled  = false
    sku_name                      = "B_Standard_B2ms"
    sql_admin_display_name        = "Radix SQL server admin - c2"
    database_name                 = "grafana"
  }
  enable_resource_locks              = true
  vnet_resource_group                = module.config.vnet_resource_group
  common_resource_group              = module.config.common_resource_group
  log_analytics_workspace_id         = module.loganalytics.workspace_id
  location                           = module.config.location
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

output "mi-admin-client-id" {
  value = module.base.grafana_mi_admin_client_id
}
output "mi-admin-name" {
  value = module.base.grafana_mi_admin_name
}
output "mi-server-client-id" {
  value = module.base.grafana_mi_server_client_id
}
output "mi-server-name" {
  value = module.base.grafana_mi_server_name
}

output "radix_id_gitrunner_locker_client_id" {
  value = module.base.radix_id_gitrunner_locker_client_id
}
