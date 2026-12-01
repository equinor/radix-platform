terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.60.0, < 5.0.0"
    }
  }
}

# Regional endpoint the Azure Monitor agent uses to fetch its data collection rules over AMPLS.
# One per region is enough for every cluster in that region.
resource "azurerm_monitor_data_collection_endpoint" "this" {
  name                          = var.name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  kind                          = "Linux"
  public_network_access_enabled = var.public_network_access_enabled

  tags = {
    IaC = "terraform"
  }
}

resource "azurerm_monitor_private_link_scoped_service" "this" {
  name                = var.name
  resource_group_name = var.ampls_resource_group
  scope_name          = var.ampls_scope_name
  linked_resource_id  = azurerm_monitor_data_collection_endpoint.this.id
}

# Learning mode keeps the agent control channel reachable while the perimeter is being rolled out,
# matching the Log Analytics workspace association.
resource "azurerm_network_security_perimeter_association" "this" {
  count = var.network_security_perimeter_enabled ? 1 : 0

  name                                  = var.name
  access_mode                           = "Learning"
  network_security_perimeter_profile_id = var.network_security_perimeter_profile_id
  resource_id                           = azurerm_monitor_data_collection_endpoint.this.id
}
