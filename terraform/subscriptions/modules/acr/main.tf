terraform {
  required_providers {
    azapi = {
      source  = "Azure/azapi"
      version = ">= 2.7.0"
    }
  }
}

locals {
  # Keep keys configuration-derived: depends_on cannot make endpoint DNS names
  # available for for_each during planning.
  acr_dns_fqdns = {
    app = toset([
      "${lower(var.acr_user_cache_name)}.azurecr.io",
      "${lower(var.acr_user_cache_name)}.${lower(replace(var.location, " ", ""))}.data.azurecr.io",
      "${lower(var.acr_user_cache_name)}.${lower(replace(var.secondary_location, " ", ""))}.data.azurecr.io",
    ])
    env = toset([
      "${lower(var.acr_user_image_name)}.azurecr.io",
      "${lower(var.acr_user_image_name)}.${lower(replace(var.location, " ", ""))}.data.azurecr.io",
      "${lower(var.acr_user_image_name)}.${lower(replace(var.secondary_location, " ", ""))}.data.azurecr.io",
    ])
    cache = toset([
      "${lower(var.acr_system_cache_name)}.azurecr.io",
      "${lower(var.acr_system_cache_name)}.${lower(replace(var.location, " ", ""))}.data.azurecr.io",
    ])
  }
}
####################################################################################
# User Cache ACR 
resource "azurerm_container_registry" "this" {
  name                          = var.acr_user_cache_name # All radix{zone}app registries
  location                      = var.location
  resource_group_name           = var.resource_group_name
  sku                           = "Premium"
  zone_redundancy_enabled       = false
  admin_enabled                 = false
  anonymous_pull_enabled        = false
  public_network_access_enabled = var.public_network_access
  tags = {
    IaC = "terraform"
  }

  lifecycle {
    prevent_destroy = true
  }

  network_rule_set {
    default_action = "Deny"
    ip_rule        = []
  }
  georeplications {
    location                  = var.secondary_location
    zone_redundancy_enabled   = false
    regional_endpoint_enabled = false
  }
}

resource "azapi_update_resource" "this_abac_mode" {
  type        = "Microsoft.ContainerRegistry/registries@2025-05-01-preview"
  resource_id = azurerm_container_registry.this.id

  body = {
    properties = {
      roleAssignmentMode = var.abac_this ? "AbacRepositoryPermissions" : "LegacyRegistryPermissions"
    }
  }
}

resource "azurerm_private_endpoint" "this" {
  name                = "pe-radix-acr-app-${var.acr_prefix_env}"
  resource_group_name = var.vnet_resource_group
  location            = var.location
  subnet_id           = var.subnet_id
  private_service_connection {
    name                           = "Private_Service_Connection"
    private_connection_resource_id = azurerm_container_registry.this.id
    is_manual_connection           = false
    subresource_names              = ["registry"]
  }
  tags = {
    IaC = "terraform"
  }
}

resource "azurerm_private_dns_a_record" "dns_record" {
  for_each = local.acr_dns_fqdns.app

  name                = replace(each.key, ".azurecr.io", "")
  zone_name           = "privatelink.azurecr.io"
  resource_group_name = var.vnet_resource_group
  ttl                 = 300
  records             = { for config in azurerm_private_endpoint.this.custom_dns_configs : lower(config.fqdn) => config.ip_addresses }[each.key]
  tags = {
    IaC = "terraform"
  }

  lifecycle {
    precondition {
      condition     = toset([for config in azurerm_private_endpoint.this.custom_dns_configs : lower(config.fqdn)]) == local.acr_dns_fqdns.app
      error_message = "The app registry private endpoint DNS names do not match the configured registry and regions."
    }
  }
}

resource "azurerm_management_lock" "this" {
  count      = var.testzone ? 0 : 1
  name       = "delete-lock"
  scope      = azurerm_container_registry.this.id
  lock_level = "CanNotDelete"
  notes      = "IaC : Terraform"
}
####################################################################################
# User Images ACR
resource "azurerm_container_registry" "env" {
  name                          = var.acr_user_image_name # All radix{zone} registries
  location                      = var.location
  resource_group_name           = var.resource_group_name
  sku                           = "Premium"
  zone_redundancy_enabled       = false
  admin_enabled                 = true
  anonymous_pull_enabled        = false
  public_network_access_enabled = true
  retention_policy_in_days      = var.acr_retension_policy

  tags = {
    IaC = "terraform"
  }

  lifecycle {
    prevent_destroy = true
  }

  network_rule_set {
    default_action = "Deny"
    ip_rule        = []
  }

  georeplications {
    location                  = var.secondary_location
    zone_redundancy_enabled   = false
    regional_endpoint_enabled = true
  }
}

resource "azapi_update_resource" "env_abac_mode" {
  type        = "Microsoft.ContainerRegistry/registries@2025-05-01-preview"
  resource_id = azurerm_container_registry.env.id

  body = {
    properties = {
      roleAssignmentMode = var.abac_env ? "AbacRepositoryPermissions" : "LegacyRegistryPermissions"
    }
  }
}

resource "azurerm_role_assignment" "radix_cr_cicd_acr_pull" {
  scope                = azurerm_container_registry.env.id
  role_definition_name = "AcrPull"
  principal_id         = var.radix_cr_cicd
}

resource "azurerm_role_assignment" "radix_cr_cicd_acr_push" {
  scope                = azurerm_container_registry.env.id
  role_definition_name = "AcrPush"
  principal_id         = var.radix_cr_cicd
}

resource "azurerm_private_endpoint" "env" {
  name                = "pe-radix-acr-${var.acr_prefix_env}"
  resource_group_name = var.vnet_resource_group
  location            = var.location
  subnet_id           = var.subnet_id
  private_service_connection {
    name                           = "Private_Service_Connection"
    private_connection_resource_id = azurerm_container_registry.env.id
    is_manual_connection           = false
    subresource_names              = ["registry"]
  }
  tags = {
    IaC = "terraform"
  }
}

resource "azurerm_private_dns_a_record" "env" {
  for_each = local.acr_dns_fqdns.env

  name                = replace(each.key, ".azurecr.io", "")
  zone_name           = "privatelink.azurecr.io"
  resource_group_name = var.vnet_resource_group
  ttl                 = 300
  records             = { for config in azurerm_private_endpoint.env.custom_dns_configs : lower(config.fqdn) => config.ip_addresses }[each.key]
  tags = {
    IaC = "terraform"
  }

  lifecycle {
    precondition {
      condition     = toset([for config in azurerm_private_endpoint.env.custom_dns_configs : lower(config.fqdn)]) == local.acr_dns_fqdns.env
      error_message = "The environment registry private endpoint DNS names do not match the configured registry and regions."
    }
  }
}

resource "azurerm_management_lock" "env" {
  count      = var.testzone ? 0 : 1
  name       = "delete-lock"
  scope      = azurerm_container_registry.env.id
  lock_level = "CanNotDelete"
  notes      = "IaC : Terraform"
}
####################################################################################
# System Cache ACR
resource "azurerm_container_registry" "cache" {
  name                          = var.acr_system_cache_name # All radix{zone}cache registries
  resource_group_name           = var.resource_group_name
  location                      = var.location
  sku                           = "Premium"
  public_network_access_enabled = var.public_network_access
  tags = {
    IaC = "terraform"
  }

  lifecycle {
    prevent_destroy = false #prevent_destroy = true
  }

  network_rule_set {
    default_action = "Deny"
    ip_rule        = []
  }
}

resource "azapi_update_resource" "cache_abac_mode" {
  type        = "Microsoft.ContainerRegistry/registries@2025-05-01-preview"
  resource_id = azurerm_container_registry.cache.id

  body = {
    properties = {
      roleAssignmentMode = var.abac_cache ? "AbacRepositoryPermissions" : "LegacyRegistryPermissions"
    }
  }
}

resource "azurerm_container_registry_credential_set" "cache" {
  name                  = !var.testzone ? "radix-service-account-docker" : "radix-service-account-docker-test-${var.location}"
  container_registry_id = azurerm_container_registry.cache.id
  login_server          = "docker.io"
  identity {
    type = "SystemAssigned"
  }
  authentication_credentials {
    username_secret_id = "https://${var.keyvault_name}.vault.azure.net/secrets/docker-io-auth-username"
    password_secret_id = "https://${var.keyvault_name}.vault.azure.net/secrets/docker-io-auth-access-token"
  }
}


resource "azurerm_container_registry_cache_rule" "cache" {
  for_each              = var.cacheregistry
  name                  = each.key
  container_registry_id = azurerm_container_registry.cache.id
  target_repo           = each.value.namespace
  source_repo           = "${each.value.repo}/${each.value.library}"
  credential_set_id     = each.value.repo == "docker.io" ? azurerm_container_registry_credential_set.cache.id : null
}

resource "azurerm_private_endpoint" "cache" {
  name                = "pe-radix-acr-cache-${var.acr_prefix_env}"
  resource_group_name = var.vnet_resource_group
  location            = var.location
  subnet_id           = var.subnet_id
  private_service_connection {
    name                           = "Private_Service_Connection"
    private_connection_resource_id = azurerm_container_registry.cache.id
    is_manual_connection           = false
    subresource_names              = ["registry"]
  }
  tags = {
    IaC = "terraform"
  }
}

resource "azurerm_private_dns_a_record" "cache" {
  for_each = local.acr_dns_fqdns.cache

  name                = replace(each.key, ".azurecr.io", "")
  zone_name           = "privatelink.azurecr.io"
  resource_group_name = var.vnet_resource_group
  ttl                 = 300
  records             = { for config in azurerm_private_endpoint.cache.custom_dns_configs : lower(config.fqdn) => config.ip_addresses }[each.key]
  tags = {
    IaC = "terraform"
  }

  lifecycle {
    precondition {
      condition     = toset([for config in azurerm_private_endpoint.cache.custom_dns_configs : lower(config.fqdn)]) == local.acr_dns_fqdns.cache
      error_message = "The cache registry private endpoint DNS names do not match the configured registry and region."
    }
  }
}

resource "azurerm_management_lock" "cache" {
  count      = var.testzone ? 0 : 1
  name       = "delete-lock"
  scope      = azurerm_container_registry.cache.id
  lock_level = "CanNotDelete"
  notes      = "IaC : Terraform"
}

output "azurerm_container_registry_id" {
  value = azurerm_container_registry.env.id
}

output "azurerm_container_registry_env_login_server" {
  value = azurerm_container_registry.env.login_server
}

output "azurerm_container_registry_cache_id" {
  value = azurerm_container_registry.cache.id
}

output "azurerm_container_registry_cache_name" {
  value = azurerm_container_registry.cache.name
}

output "azurerm_container_registry_app_id" {
  value = azurerm_container_registry.this.id
}

output "azurerm_container_registry_credential_id" {
  value = azurerm_container_registry_credential_set.cache.identity[0].principal_id
}
