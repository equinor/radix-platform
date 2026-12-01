data "azurerm_data_protection_backup_vault" "this" {
  name                = "Backupvault-${module.config.subscription_shortname}"
  resource_group_name = "common"
}

data "azurerm_storage_account" "terraform_state" {
  name                = "${module.config.subscription_shortname}radixinfra"
  resource_group_name = module.config.backend.resource_group_name
}

module "storageaccount" {
  source                                = "../../../modules/storageaccount-with-security-perimeter"
  for_each                              = var.storageaccounts
  name                                  = "radix${each.key}${module.config.environment}"
  tier                                  = each.value.account_tier
  account_replication_type              = each.value.account_replication_type
  resource_group_name                   = module.config.common_resource_group
  location                              = module.config.location
  environment                           = module.config.environment
  kind                                  = each.value.kind
  change_feed_enabled                   = each.value.change_feed_enabled
  versioning_enabled                    = each.value.versioning_enabled
  backup                                = each.value.backup
  subnet_id                             = module.azurerm_virtual_network.azurerm_subnet_id
  vnet_resource_group                   = module.azurerm_virtual_network.data.vnet_subnet.resource_group_name
  lifecycle_policy_rules                = each.value.lifecycle_policy_rules
  log_analytics_id                      = module.loganalytics.workspace_id
  subscription_shortname                = module.config.subscription_shortname
  policyblobstorage_id                  = "${data.azurerm_data_protection_backup_vault.this.id}/backupPolicies/Backuppolicy-blob"
  principal_id                          = data.azurerm_data_protection_backup_vault.this.identity[0].principal_id
  vault_id                              = data.azurerm_data_protection_backup_vault.this.id
  network_security_perimeter_profile_id = module.base.network_security_perimeter_profile_id
}

output "velero_storage_account" {
  value = module.storageaccount.velero.data.name
}

module "radix_id_prometheus_backup_mi" {
  source              = "../../../modules/userassignedidentity"
  name                = "radix-id-prometheus-backup-${module.config.environment}"
  location            = module.config.location
  resource_group_name = module.resourcegroup_common.data.name
  roleassignments = {
    storage_blob_data_contributor = {
      role     = "Storage Blob Data Contributor"
      scope_id = module.storageaccount.velero.data.id
    }
  }
}

output "radix_id_prometheus_backup_mi_client_id" {
  value = module.radix_id_prometheus_backup_mi.client-id
}
