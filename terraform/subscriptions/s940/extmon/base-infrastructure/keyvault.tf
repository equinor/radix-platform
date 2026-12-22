module "keyvault" {
  source                   = "../../../modules/key-vault"
  location                 = module.config.location
  vault_name               = "radix-keyv-${module.config.environment}"
  resource_group_name      = module.config.common_resource_group
  vnet_resource_group      = module.config.vnet_resource_group
  subscription_contributor = module.config.subscription_contributor
  config_key_vault = {
    name                                        = "radix-config-${module.config.environment}"
    resource_group_name                         = module.config.common_resource_group
    network_security_perimeter_association_name = "network-perimeter-${module.config.environment}"
  }
  log_analytics_workspace_id = module.loganalytics.workspace_id

  network_security_perimeter_enabled    = true
  network_security_perimeter_profile_id = module.network_security_perimeter.profile_id
}

output "keyvault_name" {
  value = module.keyvault.vault_name
}

output "keyvault_config_name" {
  value = module.keyvault.config_keyvault_name
}
