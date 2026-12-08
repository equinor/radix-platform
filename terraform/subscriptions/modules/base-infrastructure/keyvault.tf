data "azurerm_client_config" "current" {}

# The config keyvault resource
resource "azurerm_key_vault" "config" {
  name                          = var.keyvault.config_name
  location                      = var.location
  resource_group_name           = var.keyvault.config_resource_group_name
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  public_network_access_enabled = false
  rbac_authorization_enabled    = true
  soft_delete_retention_days    = 30
  purge_protection_enabled      = true
  tags = {
    IaC = "terraform"
  }
  network_acls {
    bypass         = "AzureServices"
    default_action = "Deny"
    ip_rules       = []
  }
  sku_name = "standard"

  depends_on = [module.common_resource_group]
}

resource "azurerm_network_security_perimeter_association" "config_key_vault" {
  name                                  = var.network_security_perimeter.name
  access_mode                           = "Enforced"
  network_security_perimeter_profile_id = module.network_security_perimeter.profile_id
  resource_id                           = azurerm_key_vault.config.id
}

# The main keyvault.
module "keyvault" {
  source              = "../key-vault"
  location            = var.location
  vault_name          = var.keyvault.name
  resource_group_name = var.keyvault.resource_group_name
  vnet_resource_group = var.vnet_resource_group
  kv_secrets_user = {
    principal_id = var.keyvault.secrets_user_id
  }
  subscription_contributor   = var.keyvault.subscription_contributor
  config_key_vault_id        = azurerm_key_vault.config.id
  config_key_vault_name      = azurerm_key_vault.config.name
  log_analytics_workspace_id = var.log_analytics_workspace_id

  network_security_perimeter_enabled    = true
  network_security_perimeter_profile_id = module.network_security_perimeter.profile_id
}
