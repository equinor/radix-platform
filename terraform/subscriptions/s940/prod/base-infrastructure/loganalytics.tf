module "loganalytics" {
  source                                = "../../../modules/log-analytics"
  workspace_name                        = "radix-logs-${module.config.environment}"
  resource_group_name                   = module.resourcegroup_common.data.name
  location                              = module.resourcegroup_common.data.location
  retention_in_days                     = 30
  ampls_enabled                         = module.config.ampls_enabled
  ampls_scope_name                      = module.base.ampls_name
  ampls_resource_group                  = "common-${module.config.new_environment}"
  network_security_perimeter_profile_id = module.base.network_security_perimeter_profile_id
}

module "loganalytics_containers" {
  source                                = "../../../modules/log-analytics"
  workspace_name                        = "radix-container-logs-prod" #TODO
  resource_group_name                   = module.resourcegroup_common.data.name
  location                              = module.resourcegroup_common.data.location
  retention_in_days                     = 30
  sku                                   = "CapacityReservation"
  acr_reservation                       = 100
  ampls_enabled                         = module.config.ampls_enabled
  ampls_scope_name                      = module.base.ampls_name
  ampls_resource_group                  = "common-${module.config.new_environment}"
  network_security_perimeter_profile_id = module.base.network_security_perimeter_profile_id
}

# Endpoint clusters use to fetch their Container Insights data collection rules over AMPLS.
module "data_collection_endpoint" {
  count  = module.config.ampls_enabled ? 1 : 0
  source = "../../../modules/data-collection-endpoint"

  name                                  = module.config.data_collection_endpoint_name
  resource_group_name                   = module.resourcegroup_common.data.name
  location                              = module.resourcegroup_common.data.location
  ampls_scope_name                      = module.base.ampls_name
  ampls_resource_group                  = "common-${module.config.new_environment}"
  public_network_access_enabled         = true # Switch to false after testing, together with the AMPLS access modes
  network_security_perimeter_enabled    = true
  network_security_perimeter_profile_id = module.base.network_security_perimeter_profile_id
}
