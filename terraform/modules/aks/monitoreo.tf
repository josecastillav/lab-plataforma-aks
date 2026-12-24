resource "azurerm_log_analytics_workspace" "este" {
  count = var.monitoreo_habilitado ? 1 : 0

  name                = "log-${var.nombre}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  daily_quota_gb      = 1 # tope diario para no llevarse sorpresas en la factura
  tags                = var.tags
}

# Qué recoge Container insights y a dónde lo envía.
resource "azurerm_monitor_data_collection_rule" "este" {
  count = var.monitoreo_habilitado ? 1 : 0

  name                = "dcr-${var.nombre}"
  resource_group_name = var.resource_group_name
  location            = var.location
  kind                = "Linux"
  tags                = var.tags

  destinations {
    log_analytics {
      name                  = "workspace"
      workspace_resource_id = azurerm_log_analytics_workspace.este[0].id
    }
  }

  data_flow {
    streams      = local.flujos
    destinations = ["workspace"]
  }

  data_sources {
    extension {
      name           = "ContainerInsightsExtension"
      extension_name = "ContainerInsights"
      streams        = local.flujos
      extension_json = jsonencode({
        dataCollectionSettings = {
          interval               = "1m"
          namespaceFilteringMode = "Off"
          enableContainerLogV2   = true
        }
      })
    }
  }
}

locals {
  flujos = [
    "Microsoft-ContainerLogV2",
    "Microsoft-KubeEvents",
    "Microsoft-KubePodInventory",
  ]
}

resource "azurerm_monitor_data_collection_rule_association" "este" {
  count = var.monitoreo_habilitado ? 1 : 0

  name                    = "ContainerInsightsExtension"
  target_resource_id      = azurerm_kubernetes_cluster.este.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.este[0].id
}

# Auditoría del plano de control: quién cambió qué. No se recoge por defecto.
resource "azurerm_monitor_diagnostic_setting" "este" {
  count = var.monitoreo_habilitado ? 1 : 0

  name                           = "plano-control"
  target_resource_id             = azurerm_kubernetes_cluster.este.id
  log_analytics_workspace_id     = azurerm_log_analytics_workspace.este[0].id
  log_analytics_destination_type = "Dedicated"

  enabled_log {
    category = "kube-audit-admin"
  }
}
