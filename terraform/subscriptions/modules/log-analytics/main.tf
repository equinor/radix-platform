terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.60.0, < 5.0.0"
    }
  }
}

moved {
  from = module.workspace.azurerm_log_analytics_workspace.this
  to   = azurerm_log_analytics_workspace.this
}

moved {
  from = module.workspace.azurerm_monitor_private_link_scoped_service.this
  to   = azurerm_monitor_private_link_scoped_service.this
}

resource "azurerm_log_analytics_workspace" "this" {
  name                               = var.workspace_name
  location                           = var.location
  resource_group_name                = var.resource_group_name
  sku                                = var.sku
  retention_in_days                  = var.retention_in_days
  internet_ingestion_enabled         = true
  internet_query_enabled             = true
  local_authentication_disabled      = true
  allow_resource_only_permissions    = false
  reservation_capacity_in_gb_per_day = var.acr_reservation

  identity {
    type = "SystemAssigned"
  }

  tags = {
    IaC = "terraform"
  }
}

resource "azurerm_monitor_private_link_scoped_service" "this" {
  count = var.ampls_enabled ? 1 : 0

  name                = var.workspace_name
  resource_group_name = var.ampls_resource_group
  scope_name          = var.ampls_scope_name
  linked_resource_id  = azurerm_log_analytics_workspace.this.id
}

# Without AMPLS the workspace must stay reachable over the internet, which an Enforced perimeter would block.
resource "azurerm_network_security_perimeter_association" "this" {
  count = var.ampls_enabled ? 1 : 0

  name                                  = var.workspace_name
  access_mode                           = "Learning"
  network_security_perimeter_profile_id = var.network_security_perimeter_profile_id
  resource_id                           = azurerm_log_analytics_workspace.this.id
}

output "workspace_id" {
  description = "Resource ID of the Log Analytics workspace."
  value       = azurerm_log_analytics_workspace.this.id
}

