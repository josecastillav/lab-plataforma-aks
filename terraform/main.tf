data "azurerm_resource_group" "lab" {
  name = var.resource_group_name
}

locals {
  nombre    = "lab-aks"
  ubicacion = data.azurerm_resource_group.lab.location

  # Namespace y ServiceAccount que podrán usar la identidad de la aplicación.
  # Deben coincidir con k8s/base.
  app_namespace       = "tienda"
  app_service_account = "podinfo"

  tags = {
    proyecto        = "lab-aks"
    ambiente        = "dev"
    administradoPor = "terraform"
  }
}

module "red" {
  source = "./modules/red"

  nombre              = local.nombre
  resource_group_name = data.azurerm_resource_group.lab.name
  location            = local.ubicacion
  mi_ip               = var.mi_ip
  tags                = local.tags
}

module "aks" {
  source = "./modules/aks"

  nombre                = local.nombre
  resource_group_name   = data.azurerm_resource_group.lab.name
  location              = local.ubicacion
  subnet_id             = module.red.subnet_nodos_id
  vm_size               = var.vm_size
  node_count            = var.node_count
  version_plano_control = var.version_plano_control
  version_nodos         = var.version_nodos
  admin_object_id       = var.admin_object_id
  monitoreo_habilitado  = var.monitoreo_habilitado
  tags                  = local.tags
}

# --- Registro de imágenes ---

resource "azurerm_container_registry" "lab" {
  name                = "acrlab${var.sufijo}"
  resource_group_name = data.azurerm_resource_group.lab.name
  location            = local.ubicacion
  sku                 = "Basic"
  admin_enabled       = false # sin usuario y clave: solo identidades
  tags                = local.tags
}

# La identidad del kubelet descarga las imágenes. Sin este rol: ImagePullBackOff.
resource "azurerm_role_assignment" "kubelet_acr_pull" {
  scope                = azurerm_container_registry.lab.id
  role_definition_name = "AcrPull"
  principal_id         = module.aks.kubelet_object_id
  principal_type       = "ServicePrincipal"
}

# --- Key Vault y Workload ID ---

resource "azurerm_key_vault" "lab" {
  name                       = "kv-lab-${var.sufijo}"
  resource_group_name        = data.azurerm_resource_group.lab.name
  location                   = local.ubicacion
  tenant_id                  = module.aks.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true
  soft_delete_retention_days = 7
  tags                       = local.tags
}

# Tú escribes secretos con "az keyvault secret set". Así el valor nunca pasa
# por el código ni por el estado de Terraform.
resource "azurerm_role_assignment" "admin_secretos" {
  scope                = azurerm_key_vault.lab.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = var.admin_object_id
  principal_type       = "User"
}

resource "azurerm_user_assigned_identity" "app" {
  name                = "id-podinfo"
  resource_group_name = data.azurerm_resource_group.lab.name
  location            = local.ubicacion
  tags                = local.tags
}

# La aplicación solo lee secretos, y solo de este Key Vault.
resource "azurerm_role_assignment" "app_lee_secretos" {
  scope                = azurerm_key_vault.lab.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.app.principal_id
  principal_type       = "ServicePrincipal"
}

# Confianza: "acepta los tokens que este clúster firma para esta ServiceAccount".
resource "azurerm_federated_identity_credential" "app" {
  name                      = "podinfo-aks"
  user_assigned_identity_id = azurerm_user_assigned_identity.app.id
  issuer                    = module.aks.oidc_issuer_url
  subject                   = "system:serviceaccount:${local.app_namespace}:${local.app_service_account}"
  audience                  = ["api://AzureADTokenExchange"]
}
