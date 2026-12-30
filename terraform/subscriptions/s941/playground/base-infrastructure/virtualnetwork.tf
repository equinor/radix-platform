module "azurerm_virtual_network" {
  source              = "../../../modules/virtualnetwork"
  location            = module.config.location
  enviroment          = module.config.environment
  vnet_resource_group = module.resourcegroup_vnet.data.name
  private_dns_zones   = keys(module.config.private_dns_zones)
  depends_on          = [module.resourcegroup_vnet]
}

module "azurerm_public_ip_prefix_ingress" {
  source              = "../../../modules/network_publicipprefix"
  location            = module.config.location
  resource_group_name = module.resourcegroup_clusters.data.name
  publicipprefixname  = "ippre-ingress-radix-aks-${module.config.environment}-${module.config.location}-001"
  pipprefix           = "ingress-radix-aks"
  pippostfix          = module.config.location
  enviroment          = module.config.environment
  prefix_length       = 30
  zones               = ["1", "2", "3"]
}

module "azurerm_public_ip_prefix_egress" {
  source              = "../../../modules/network_publicipprefix"
  location            = module.config.location
  resource_group_name = module.resourcegroup_clusters.data.name
  publicipprefixname  = "ippre-radix-aks-${module.config.environment}-northeurope-001"
  pipprefix           = "radix-aks"
  pippostfix          = module.config.location
  enviroment          = module.config.environment
  prefix_length       = 30
}

module "azurerm_public_ip_prefix_egress2" {
  source               = "../../../modules/network_publicipprefix"
  location             = module.config.location
  resource_group_name  = module.resourcegroup_clusters.data.name
  publicipprefixname   = "ippre-radix-aks-${module.config.environment}-northeurope-002"
  pipprefix            = "radix-aks"
  pippostfix           = module.config.location
  enviroment           = module.config.environment
  prefix_length        = 29
  publicipcounter      = 8
  puplicipstartcounter = 5
}

# Multiregion: network-bound resources for AKS clusters in module.config.multiregion_location.
# Shared resources (Key Vault, ACR, storage, databases, DNS) stay in module.config.location.
#
# REQUIREMENT (not handled yet): private endpoints are region-bound to the VNet they live in.
# Clusters peered to the multiregion hub cannot reach the private endpoints in the primary hub
# ("vnet-hub"/"private-links"). Before running workloads there, either create private endpoints
# for the shared resources (ACR, Key Vault, storage, SQL, AMPLS, ...) in the multiregion hub
# subnet, or peer the multiregion hub with the primary hub.
module "azurerm_virtual_network_multiregion" {
  source                  = "../../../modules/virtualnetwork"
  count                   = module.config.multiregion ? 1 : 0
  location                = module.config.multiregion_location
  enviroment              = module.config.environment
  vnet_name               = "vnet-hub-${module.config.multiregion_location}"
  address_space           = ["10.1.0.0/16"] # Must not overlap the primary hub (10.0.0.0/16) or any networkset vnet
  subnet_address_prefixes = ["10.1.0.0/18"]
  vnet_resource_group     = module.resourcegroup_vnet.data.name
  private_dns_zones       = [] # Private DNS zones are global and already created with the primary hub
  depends_on              = [module.resourcegroup_vnet]
}

module "azurerm_public_ip_prefix_ingress_multiregion" {
  source              = "../../../modules/network_publicipprefix"
  count               = module.config.multiregion ? 1 : 0
  location            = module.config.multiregion_location
  resource_group_name = module.resourcegroup_clusters.data.name
  publicipprefixname  = "ippre-ingress-radix-aks-${module.config.environment}-${module.config.multiregion_location}-001"
  pipprefix           = "ingress-radix-aks"
  pippostfix          = module.config.multiregion_location
  enviroment          = module.config.environment
  prefix_length       = 30
  zones               = ["1", "2", "3"]
}

module "azurerm_public_ip_prefix_egress_multiregion" {
  source              = "../../../modules/network_publicipprefix"
  count               = module.config.multiregion ? 1 : 0
  location            = module.config.multiregion_location
  resource_group_name = module.resourcegroup_clusters.data.name
  publicipprefixname  = "ippre-radix-aks-${module.config.environment}-${module.config.multiregion_location}-001"
  pipprefix           = "radix-aks"
  pippostfix          = module.config.multiregion_location
  enviroment          = module.config.environment
  prefix_length       = 30
}

output "multiregion_egress_ips" {
  value = one(module.azurerm_public_ip_prefix_egress_multiregion[*].data.ip_prefix)
}

output "egress_ips" {
  value = "${module.azurerm_public_ip_prefix_egress.data.ip_prefix},${module.azurerm_public_ip_prefix_egress2.data.ip_prefix}"
}

output "public_ip_prefix_names" {
  value = {
    egress  = module.azurerm_public_ip_prefix_egress.data.name
    ingress = module.azurerm_public_ip_prefix_ingress.data.name
  }
}
