data "github_repository" "radix_private" {
  full_name = "equinor/radix-private"
}

data "github_repository_file" "ip_addresses" {
  repository = data.github_repository.radix_private.name
  branch     = data.github_repository.radix_private.default_branch
  file       = "docs/infrastructure/ip-addresses.yaml"
}

locals {
  ip_addresses = yamldecode(data.github_repository_file.ip_addresses.content)

  default_inbound_access_rules = merge(
    {
      for rule_name, key in {
        "Bouvet"              = "bouvet"
        "Equinor"             = "equinor"
        "radix-github-runner" = "radix-runner"
        } : rule_name => {
        address_prefixes = local.ip_addresses[key]
      }
    },
    {
      "azure-container-registry" = {
        service_tags = ["AzureContainerRegistry"]
      }
    }
  )
}

module "network_security_perimeter" {
  source                          = "../network_security_perimeter"
  network_security_perimeter_name = var.network_security_perimeter.name
  resource_group_name             = var.network_security_perimeter.resource_group_name
  location                        = var.location
  associations                    = var.network_security_perimeter.associations
  inbound_access_rules            = merge(local.default_inbound_access_rules, var.network_security_perimeter.inbound_access_rules)
}
