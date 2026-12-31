# Lets GitHub Actions deploy without storing an Azure password in GitHub.
# Azure trusts tokens from this repo's main branch, and nothing else.
resource "azurerm_user_assigned_identity" "pipeline" {
  name                = "id-filevault-pipeline"
  resource_group_name = data.azurerm_resource_group.main.name
  location            = data.azurerm_resource_group.main.location
  tags                = local.tags
}

resource "azurerm_federated_identity_credential" "github_main" {
  name                      = "github-main"
  user_assigned_identity_id = azurerm_user_assigned_identity.pipeline.id
  issuer                    = "https://token.actions.githubusercontent.com"
  audience                  = ["api://AzureADTokenExchange"]
  subject                   = "${var.github_repo}:ref:refs/heads/main"
}

# It can push images to the registry. It can't read the vault or the storage account.
resource "azurerm_role_assignment" "pipeline_pushes_images" {
  scope                            = azurerm_container_registry.main.id
  role_definition_name             = "AcrPush"
  principal_id                     = azurerm_user_assigned_identity.pipeline.principal_id
  skip_service_principal_aad_check = true
}

# Only what a deployment needs: read the web app and change its settings.
# It can't stop or delete the app, or see its publishing passwords.
resource "azurerm_role_definition" "deployer" {
  name              = "FileVault Deployer"
  description       = "Deploy new versions of the FileVault web app, and nothing else"
  scope             = data.azurerm_resource_group.main.id
  assignable_scopes = [data.azurerm_resource_group.main.id]

  permissions {
    actions = [
      "Microsoft.Web/sites/read",
      "Microsoft.Web/sites/config/read",
      "Microsoft.Web/sites/config/write",
      "Microsoft.Web/sites/config/list/action",
    ]
  }
}

resource "azurerm_role_assignment" "pipeline_deploys_app" {
  scope                            = azurerm_linux_web_app.main.id
  role_definition_id               = azurerm_role_definition.deployer.role_definition_resource_id
  principal_id                     = azurerm_user_assigned_identity.pipeline.principal_id
  skip_service_principal_aad_check = true
}
