data "azurerm_client_config" "actual" {}

# Identidad del plano de control: con ella AKS administra balanceadores,
# IP públicas y discos en tu nombre.
resource "azurerm_user_assigned_identity" "plano_control" {
  name                = "id-${var.nombre}-plano-control"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_role_assignment" "red" {
  scope                = var.subnet_id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.plano_control.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_kubernetes_cluster" "este" {
  name                = var.nombre
  resource_group_name = var.resource_group_name
  location            = var.location
  dns_prefix          = var.nombre
  sku_tier            = "Free" # sin SLA; en producción se usa Standard
  kubernetes_version  = var.version_plano_control
  tags                = var.tags

  # Acceso de personas: Entra ID autentica y Azure RBAC autoriza.
  local_account_disabled = true
  azure_active_directory_role_based_access_control {
    azure_rbac_enabled = true
    tenant_id          = data.azurerm_client_config.actual.tenant_id
  }

  # Acceso de pods a Azure sin claves (Workload ID).
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # Monta secretos de Key Vault como archivos en el pod.
  key_vault_secrets_provider {
    secret_rotation_enabled  = true
    secret_rotation_interval = "2m"
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.plano_control.id]
  }

  default_node_pool {
    name                        = "sistema"
    vm_size                     = var.vm_size
    node_count                  = var.node_count
    orchestrator_version        = var.version_nodos
    vnet_subnet_id              = var.subnet_id
    temporary_name_for_rotation = "temporal"
    tags                        = var.tags

    upgrade_settings {
      max_surge = "1" # crea un nodo extra antes de vaciar el viejo
    }
  }

  # Aprovisionamiento manual: los nodos los define Terraform.
  node_provisioning_profile {
    mode = "Manual"
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay" # los pods no gastan IP de la VNet
    network_data_plane  = "cilium"
    network_policy      = "cilium"
    load_balancer_sku   = "standard"
    pod_cidr            = "10.244.0.0/16"
    service_cidr        = "10.30.0.0/16"
    dns_service_ip      = "10.30.0.10"
  }

  # El parche del sistema operativo de los nodos es independiente de la
  # versión de Kubernetes y tiene su propia ventana.
  node_os_upgrade_channel = "NodeImage"
  maintenance_window_node_os {
    frequency   = "Weekly"
    interval    = 1
    day_of_week = "Sunday"
    start_time  = "02:00"
    utc_offset  = "-05:00"
    duration    = 4
  }

  dynamic "oms_agent" {
    for_each = var.monitoreo_habilitado ? [1] : []
    content {
      log_analytics_workspace_id      = azurerm_log_analytics_workspace.este[0].id
      msi_auth_for_monitoring_enabled = true
    }
  }

  depends_on = [azurerm_role_assignment.red]
}

# Permiso para administrar objetos dentro del clúster (AuthZ).
resource "azurerm_role_assignment" "admin" {
  scope                = azurerm_kubernetes_cluster.este.id
  role_definition_name = "Azure Kubernetes Service RBAC Cluster Admin"
  principal_id         = var.admin_object_id
  principal_type       = "User"
}
