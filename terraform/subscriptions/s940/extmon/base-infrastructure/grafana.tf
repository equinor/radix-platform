# This MI must not be deleted, has been given Directory Reader role by Equnior AAD Team!
data "azurerm_client_config" "current" {}
module "grafana-mi-server" {
  source              = "../../../modules/userassignedidentity"
  name                = "radix-id-grafana-server-${module.config.environment}"
  resource_group_name = "monitoring"
  location            = module.config.location
}

module "grafana" {
  source                       = "../../../modules/mysql_flexible"
  server_name                  = "s940-radix-grafana-${module.config.environment}-prod"
  resource_group_name          = module.config.common_resource_group
  location                     = module.config.location
  administrator_login          = "radixadmin"
  mysql_version                = 8.4
  private_networking_enabled   = true
  backup_retention_days        = 14
  geo_redundant_backup_enabled = true
  sku_name                     = "B_Standard_B2ms"
  storage_size_gb              = 20
  identity_ids                 = module.grafana-mi-server.id
  sql_admin_display_name       = data.azuread_group.sql_admin.display_name
  database_name                = "grafana"
  vnet_resource_group          = module.config.vnet_resource_group
}
