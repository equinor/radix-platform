data "azurerm_subnet" "subnet" {
  count                = var.private_networking_enabled ? 1 : 0
  name                 = "private-links"
  virtual_network_name = var.virtual_network
  resource_group_name  = var.vnet_resource_group
}

resource "azurerm_private_endpoint" "endpoint" {
  count               = var.private_networking_enabled ? 1 : 0
  name                = "pe-${var.server_name}"
  location            = var.location
  resource_group_name = var.vnet_resource_group
  subnet_id           = data.azurerm_subnet.subnet[0].id
  tags = {
    IaC = "terraform"
  }

  private_service_connection {
    name                           = "pe-${var.server_name}"
    private_connection_resource_id = azurerm_mysql_flexible_server.this.id
    subresource_names              = ["mysqlServer"]
    is_manual_connection           = false
  }
}

data "azurerm_private_dns_zone" "dns_zone" {
  count               = var.private_networking_enabled ? 1 : 0
  name                = "privatelink.mysql.database.azure.com"
  resource_group_name = var.vnet_resource_group
}

resource "azurerm_private_dns_a_record" "dns_record" {
  count               = var.private_networking_enabled ? 1 : 0
  name                = var.server_name
  zone_name           = "privatelink.mysql.database.azure.com"
  resource_group_name = var.vnet_resource_group
  ttl                 = 300
  records             = [azurerm_private_endpoint.endpoint[0].private_service_connection[0].private_ip_address]
  tags = {
    IaC = "terraform"
  }
}
