module "grafana" {
  count  = var.grafana != null ? 1 : 0
  source = "../mysql_flexible"

  server_name                   = var.grafana.server_name
  resource_group_name           = var.common_resource_group
  location                      = var.location
  administrator_login           = var.grafana.administrator_login
  manage_administrator_password = var.grafana.manage_administrator_password
  mysql_version                 = var.grafana.mysql_version
  public_network_access         = var.grafana.public_network_access
  private_networking_enabled    = var.grafana.private_networking_enabled
  generate_invisible_primary    = var.grafana.generate_invisible_primary
  backup_retention_days         = var.grafana.backup_retention_days
  geo_redundant_backup_enabled  = var.grafana.geo_redundant_backup_enabled
  sku_name                      = var.grafana.sku_name
  storage_size_gb               = var.grafana.storage_size_gb
  identity_ids                  = var.grafana.identity_id
  sql_admin_display_name        = var.grafana.sql_admin_display_name
  database_name                 = var.grafana.database_name
  vnet_resource_group           = var.vnet_resource_group
}
