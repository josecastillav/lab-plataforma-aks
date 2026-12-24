# Pruebas sin Azure: el provider es simulado, no crea ni cobra nada.
# Ejecutar con: terraform test
mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000002"
    }
  }

  mock_data "azurerm_resource_group" {
    defaults = {
      location = "mexicocentral"
    }
  }
}

variables {
  sufijo          = "test01"
  admin_object_id = "00000000-0000-0000-0000-000000000001"
  mi_ip           = "203.0.113.10"
}

run "raiz" {
  command = plan

  # El módulo aks se prueba aparte, más abajo.
  override_module {
    target = module.aks
    outputs = {
      nombre            = "lab-aks"
      oidc_issuer_url   = "https://ejemplo.invalid/oidc/"
      kubelet_object_id = "00000000-0000-0000-0000-000000000004"
      tenant_id         = "00000000-0000-0000-0000-000000000002"
    }
  }

  assert {
    condition     = azurerm_container_registry.lab.admin_enabled == false
    error_message = "El usuario administrador del ACR debe estar desactivado."
  }

  assert {
    condition     = azurerm_federated_identity_credential.app.subject == "system:serviceaccount:tienda:podinfo"
    error_message = "La credencial federada debe apuntar a la ServiceAccount de k8s/base."
  }
}

run "nodos_por_delante_del_plano_de_control" {
  command = plan

  variables {
    version_plano_control = "1.36"
    version_nodos         = "1.37"
  }

  expect_failures = [var.version_nodos]
}

run "modulo_aks_con_monitoreo" {
  command = plan

  module {
    source = "./modules/aks"
  }

  variables {
    nombre                = "lab-aks"
    resource_group_name   = "rg-lab-aks"
    location              = "mexicocentral"
    subnet_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-lab-aks/providers/Microsoft.Network/virtualNetworks/vnet/subnets/snet"
    vm_size               = "Standard_D2s_v4"
    node_count            = 1
    version_plano_control = "1.37"
    version_nodos         = "1.36"
    monitoreo_habilitado  = true
    tags                  = {}
  }

  assert {
    condition     = azurerm_kubernetes_cluster.este.local_account_disabled
    error_message = "Las cuentas locales del clúster deben estar desactivadas."
  }

  assert {
    condition     = length(azurerm_monitor_data_collection_rule_association.este) == 1
    error_message = "Con monitoreo activo, la regla de recolección debe quedar asociada al clúster."
  }
}
