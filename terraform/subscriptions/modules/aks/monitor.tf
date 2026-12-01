resource "azurerm_monitor_diagnostic_setting" "this" {
  name               = "Radix-Diagnostics"
  target_resource_id = azurerm_kubernetes_cluster.this.id
  storage_account_id = var.storageaccount_id

  enabled_log {
    category = "kube-audit"
  }

  enabled_log {
    category = "kube-apiserver"
  }

  metric {
    category = "AllMetrics"
    enabled  = false
  }
}

resource "azurerm_monitor_diagnostic_setting" "scalediagnostic" {
  count                          = var.scalediagnostic_enabled ? 1 : 0
  name                           = "Radix-Scale-Diagnostics"
  target_resource_id             = azurerm_kubernetes_cluster.this.id
  log_analytics_workspace_id     = var.defender_workspace_id
  log_analytics_destination_type = "Dedicated"

  enabled_log {
    category = "cluster-autoscaler"
  }

  enabled_log {
    category = "karpenter-events"
  }
}

resource "azurerm_monitor_data_collection_rule" "this" {
  name                        = var.monitor_data_collection_rule_name
  resource_group_name         = var.resource_group
  location                    = var.location
  data_collection_endpoint_id = var.data_collection_endpoint_enabled ? var.data_collection_endpoint_id : null
  kind                        = "Linux"
  tags = {
    IaC = "terraform"
  }

  destinations {
    log_analytics {
      name                  = "la-workspace"
      workspace_resource_id = var.containers_workspace_id
    }
  }

  data_flow {
    streams = [
      "Microsoft-ContainerLog",
      "Microsoft-ContainerLogV2",
      "Microsoft-KubeEvents",
      "Microsoft-KubePodInventory",
      "Microsoft-InsightsMetrics",
      "Microsoft-ContainerInventory",
      "Microsoft-ContainerNodeInventory",
      "Microsoft-KubeNodeInventory",
      "Microsoft-KubeServices"
    ]
    destinations = ["la-workspace"]
  }

  data_sources {
    extension {
      name = "ContainerInsightsExtension"
      streams = [
        "Microsoft-ContainerLog",
        "Microsoft-ContainerLogV2",
        "Microsoft-KubeEvents",
        "Microsoft-KubePodInventory",
        "Microsoft-InsightsMetrics",
        "Microsoft-ContainerInventory",
        "Microsoft-ContainerNodeInventory",
        "Microsoft-KubeNodeInventory",
        "Microsoft-KubeServices"
      ]
      extension_name = "ContainerInsights"
      extension_json = jsonencode({
        dataCollectionSettings = {
          enableContainerLogV2   = true
          interval               = var.monitor_interval
          namespaceFilteringMode = "Exclude"
          streams = [
            "Microsoft-ContainerLog",
            "Microsoft-ContainerLogV2",
            "Microsoft-KubeEvents",
            "Microsoft-KubePodInventory",
            "Microsoft-InsightsMetrics",
            "Microsoft-ContainerInventory",
            "Microsoft-ContainerNodeInventory",
            "Microsoft-KubeNodeInventory",
            "Microsoft-KubeServices"
          ]
          namespaces = [
            "kube-system",
            "gatekeeper-system",
            "azure-arc"
          ]
        }
      })
    }
  }
}

resource "azurerm_monitor_data_collection_rule_association" "this" {
  name                    = azurerm_kubernetes_cluster.this.name
  target_resource_id      = azurerm_kubernetes_cluster.this.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.this.id
}

# Tells the Azure Monitor agent which endpoint to fetch its data collection rules from.
# Azure requires the name configurationAccessEndpoint, and a cluster can only have one.
resource "azurerm_monitor_data_collection_rule_association" "configuration_access_endpoint" {
  count = var.data_collection_endpoint_enabled ? 1 : 0

  name                        = "configurationAccessEndpoint"
  target_resource_id          = azurerm_kubernetes_cluster.this.id
  data_collection_endpoint_id = var.data_collection_endpoint_id
}
