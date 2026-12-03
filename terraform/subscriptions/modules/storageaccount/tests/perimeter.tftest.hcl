mock_provider "azurerm" {
  mock_data "azurerm_subnet" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/vnet-test/providers/Microsoft.Network/virtualNetworks/vnet-hub/subnets/private-links"
    }
  }
}
mock_provider "azapi" {}

variables {
  name                                  = "radixlogtest"
  resource_group_name                   = "common-test"
  location                              = "northeurope"
  environment                           = "test"
  subscription_shortname                = "s941"
  kind                                  = "StorageV2"
  tier                                  = "Standard"
  account_replication_type              = "LRS"
  backup                                = false
  subnet_id                             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/vnet-test/providers/Microsoft.Network/virtualNetworks/vnet-hub/subnets/private-links"
  vnet_resource_group                   = "vnet-test"
  log_analytics_id                      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/common-test/providers/Microsoft.OperationalInsights/workspaces/radix-logs-test"
  network_security_perimeter_profile_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/common-test/providers/Microsoft.Network/networkSecurityPerimeters/test/profiles/defaultProfile"
}

run "storage_is_secured_by_perimeter" {
  command = plan

  assert {
    condition     = azurerm_network_security_perimeter_association.this.name == var.name && azurerm_network_security_perimeter_association.this.access_mode == "Enforced" && azurerm_network_security_perimeter_association.this.network_security_perimeter_profile_id == var.network_security_perimeter_profile_id
    error_message = "The storage account must be associated with the requested perimeter in Enforced mode."
  }

  assert {
    condition     = azapi_update_resource.secured_by_perimeter.body.properties.publicNetworkAccess == "SecuredByPerimeter"
    error_message = "The storage account must use SecuredByPerimeter public network access."
  }
}
