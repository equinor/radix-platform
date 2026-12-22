# The main keyvault and the config keyvault.
module "keyvault" {
  source              = "../key-vault"
  location            = var.location
  vault_name          = var.keyvault.name
  resource_group_name = var.keyvault.resource_group_name
  vnet_resource_group = var.vnet_resource_group
  kv_secrets_user = {
    principal_id = var.keyvault.secrets_user_id
  }
  subscription_contributor = var.keyvault.subscription_contributor
  config_key_vault = {
    # Referenced through the module so the vault waits for a managed resource group.
    name                                        = var.keyvault.config_name
    resource_group_name                         = try(module.common_resource_group[var.keyvault.config_resource_group_name].data.name, var.keyvault.config_resource_group_name)
    network_security_perimeter_association_name = var.network_security_perimeter.name
  }
  log_analytics_workspace_id = var.log_analytics_workspace_id
  resource_lock_enabled      = var.enable_resource_locks

  network_security_perimeter_enabled    = true
  network_security_perimeter_profile_id = module.network_security_perimeter.profile_id
}
