# This MI must not be deleted, has been given Directory Reader role by Equnior AAD Team!
data "azurerm_client_config" "current" {}
module "grafana-mi-server" {
  source              = "../../../modules/userassignedidentity"
  name                = "radix-id-grafana-server-${module.config.environment}"
  resource_group_name = "monitoring"
  location            = module.config.location
}

resource "azurerm_mysql_flexible_server" "grafana" {
  location                     = module.config.location
  name                         = "s940-radix-grafana-${module.config.environment}-prod"
  resource_group_name          = module.config.common_resource_group
  zone                         = 2
  backup_retention_days        = 14
  geo_redundant_backup_enabled = true
  sku_name                     = "B_Standard_B2ms"

  tags = {
    IaC = "terraform"
  }

  identity {
    identity_ids = [module.grafana-mi-server.id]
    type         = "UserAssigned"
  }

  storage {
    auto_grow_enabled  = true
    io_scaling_enabled = false
    iops               = 360
    size_gb            = 20
  }

}

resource "azurerm_mysql_flexible_database" "grafana" {
  resource_group_name = azurerm_mysql_flexible_server.grafana.resource_group_name

  name        = "grafana"
  charset     = "latin1"
  collation   = "latin1_swedish_ci"
  server_name = azurerm_mysql_flexible_server.grafana.name
}

resource "azurerm_mysql_flexible_server_active_directory_administrator" "grafana" {
  identity_id = module.grafana-mi-server.id
  login       = data.azuread_group.sql_admin.display_name
  object_id   = data.azuread_group.sql_admin.object_id
  server_id   = azurerm_mysql_flexible_server.grafana.id
  tenant_id   = data.azurerm_client_config.current.tenant_id
}

resource "azurerm_mysql_flexible_server_configuration" "grafana_aad_auth_only" {
  name                = "aad_auth_only"
  resource_group_name = azurerm_mysql_flexible_server.grafana.resource_group_name
  server_name         = azurerm_mysql_flexible_server.grafana.name
  value               = "ON"

  depends_on = [azurerm_mysql_flexible_server_active_directory_administrator.grafana]
}

resource "azurerm_private_endpoint" "grafana" {
  name                = "pe-${azurerm_mysql_flexible_server.grafana.name}"
  location            = module.config.location
  resource_group_name = module.config.vnet_resource_group
  subnet_id           = module.azurerm_virtual_network.azurerm_subnet_id

  private_service_connection {
    name                           = "pe-${azurerm_mysql_flexible_server.grafana.name}"
    private_connection_resource_id = azurerm_mysql_flexible_server.grafana.id
    subresource_names              = ["mysqlServer"]
    is_manual_connection           = false
  }

  tags = {
    IaC = "terraform"
  }
}

resource "azurerm_private_dns_a_record" "grafana" {
  name                = azurerm_mysql_flexible_server.grafana.name
  zone_name           = module.azurerm_virtual_network.data.private_dns_zone["privatelink.mysql.database.azure.com"].name
  resource_group_name = module.config.vnet_resource_group
  ttl                 = 300
  records             = azurerm_private_endpoint.grafana.custom_dns_configs[0].ip_addresses

  tags = {
    IaC = "terraform"
  }
}
