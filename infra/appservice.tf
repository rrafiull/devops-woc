# Hosts FileVault on App Service. The pipeline deploys new versions to it.

data "azurerm_client_config" "current" {}

resource "azurerm_service_plan" "main" {
  name                = "plan-filevault"
  resource_group_name = data.azurerm_resource_group.main.name
  location            = var.app_location
  os_type             = "Linux"
  sku_name            = "B1"
  tags                = local.tags
}

resource "azurerm_linux_web_app" "main" {
  name                = var.web_app_name
  resource_group_name = data.azurerm_resource_group.main.name
  location            = azurerm_service_plan.main.location
  service_plan_id     = azurerm_service_plan.main.id
  https_only          = true

  # Turn off password sign-in for deployments
  ftp_publish_basic_authentication_enabled       = false
  webdeploy_publish_basic_authentication_enabled = false

  # The app's own identity, used to pull images and read the vault
  identity {
    type = "SystemAssigned"
  }

  site_config {
    container_registry_use_managed_identity = true

    application_stack {
      docker_registry_url = "https://${azurerm_container_registry.main.login_server}"
      docker_image_name   = "filevault:v1"
    }

    # FileVault has no login, so only let in approved addresses
    ip_restriction_default_action = "Deny"

    ip_restriction {
      name       = "me"
      action     = "Allow"
      priority   = 100
      ip_address = "${var.my_ip}/32"
    }
  }

  app_settings = {
    AZURE_STORAGE_ACCOUNT_NAME = var.storage_account_name
    AZURE_CONTAINER_NAME       = var.storage_container_name

    # Points at the vault, so the key itself is never stored here
    AZURE_STORAGE_ACCOUNT_KEY = "@Microsoft.KeyVault(VaultName=${azurerm_key_vault.main.name};SecretName=storage-account-key)"

    # /home is kept when the container is replaced
    WEBSITES_ENABLE_APP_SERVICE_STORAGE = "true"
    DATA_DIR                            = "/home/filevault"

    PORT          = "3000"
    WEBSITES_PORT = "3000"
  }

  tags = local.tags

  lifecycle {
    # The pipeline chooses the version, so Terraform shouldn't change it back
    ignore_changes = [site_config[0].application_stack[0].docker_image_name]
  }
}

resource "azurerm_role_assignment" "web_app_pulls_images" {
  scope                            = azurerm_container_registry.main.id
  role_definition_name             = "AcrPull"
  principal_id                     = azurerm_linux_web_app.main.identity[0].principal_id
  skip_service_principal_aad_check = true
}
