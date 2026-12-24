terraform {
  required_version = ">= 1.11"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }

  # Los datos del backend llegan con: terraform init -backend-config=backend.hcl
  backend "azurerm" {}
}

provider "azurerm" {
  # El script 01 registra los resource providers, así el pipeline no necesita
  # permisos sobre toda la suscripción.
  resource_provider_registrations = "none"

  features {
    key_vault {
      # Tras un destroy, el Key Vault queda en borrado temporal y se recupera
      # al volver a crear, con sus secretos.
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
  }
}
