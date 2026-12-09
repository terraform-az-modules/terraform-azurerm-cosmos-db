provider "azurerm" {
  features {}
}

data "azurerm_client_config" "current" {}

##-----------------------------------------------------------------------------
## Resource Group
##-----------------------------------------------------------------------------
module "resource_group" {
  source      = "terraform-az-modules/resource-group/azurerm"
  version     = "1.0.4"
  name        = "cosmos"
  environment = "dev"
  label_order = ["name", "environment", "location"]
  location    = "eastus"
}

##-----------------------------------------------------------------------------
## Virtual Network and Subnet
##-----------------------------------------------------------------------------
module "vnet" {
  source              = "terraform-az-modules/vnet/azurerm"
  version             = "1.0.4"
  name                = "cosmos"
  environment         = "dev"
  label_order         = ["name", "environment", "location"]
  resource_group_name = module.resource_group.resource_group_name
  location            = module.resource_group.resource_group_location
  address_spaces      = ["10.0.0.0/16"]
}

module "subnet" {
  source               = "terraform-az-modules/subnet/azurerm"
  version              = "1.0.4"
  environment          = "dev"
  resource_group_name  = module.resource_group.resource_group_name
  location             = module.resource_group.resource_group_location
  virtual_network_name = module.vnet.vnet_name
  subnets = [
    {
      name            = "pe"
      subnet_prefixes = ["10.0.1.0/24"]
    }
  ]
}

##-----------------------------------------------------------------------------
## Private DNS zone for the Cosmos DB (SQL API) private endpoint
##-----------------------------------------------------------------------------
module "private_dns_zone" {
  source              = "terraform-az-modules/private-dns/azurerm"
  version             = "1.0.8"
  name                = "cosmos"
  environment         = "dev"
  label_order         = ["name", "environment", "location"]
  resource_group_name = module.resource_group.resource_group_name
  location            = module.resource_group.resource_group_location
  private_dns_config = [
    {
      resource_type = "cosmos_db"
      vnet_ids      = [module.vnet.vnet_id]
    },
    {
      resource_type = "key_vault"
      vnet_ids      = [module.vnet.vnet_id]
    },
  ]
}

##-----------------------------------------------------------------------------
## Key Vault for the customer managed key (RBAC), reachable only through
## its private endpoint in the pe subnet
##-----------------------------------------------------------------------------
module "vault" {
  source                        = "terraform-az-modules/key-vault/azurerm"
  version                       = "3.2.1"
  name                          = "cosmoscmk"
  environment                   = "dev"
  label_order                   = ["name", "environment", "location"]
  resource_group_name           = module.resource_group.resource_group_name
  location                      = module.resource_group.resource_group_location
  subnet_id                     = module.subnet.subnet_ids.pe
  public_network_access_enabled = false
  sku_name                      = "premium"
  private_dns_zone_ids          = module.private_dns_zone.private_dns_zone_ids.key_vault
  network_acls = {
    bypass         = "AzureServices"
    default_action = "Deny"
  }
  reader_objects_ids = {
    "Key Vault Administrator" = {
      role_definition_name = "Key Vault Administrator"
      principal_id         = data.azurerm_client_config.current.object_id
    }
  }
  diagnostic_setting_enable = false
}

##-----------------------------------------------------------------------------
## Log Analytics workspace for diagnostics
##-----------------------------------------------------------------------------
module "log_analytics" {
  source              = "terraform-az-modules/log-analytics/azurerm"
  version             = "2.1.1"
  name                = "cosmos"
  environment         = "dev"
  label_order         = ["name", "environment", "location"]
  resource_group_name = module.resource_group.resource_group_name
  location            = module.resource_group.resource_group_location
}

##-----------------------------------------------------------------------------
## User assigned identity attached to the account (managed_identities)
##-----------------------------------------------------------------------------
resource "azurerm_user_assigned_identity" "app" {
  name                = "uai-cosmos-app-dev"
  location            = module.resource_group.resource_group_location
  resource_group_name = module.resource_group.resource_group_name
}

##-----------------------------------------------------------------------------
## Cosmos DB with every feature on: SQL API database, CMK, private endpoint
## with DNS zone group, diagnostic settings, lock, role assignments, both
## identity kinds, continuous backup and two regions.
##-----------------------------------------------------------------------------
module "cosmos_db" {
  depends_on          = [module.vault]
  source              = "./../../"
  name                = "cosmos"
  environment         = "dev"
  location            = module.resource_group.resource_group_location
  resource_group_name = module.resource_group.resource_group_name

  kind                          = "GlobalDocumentDB"
  public_network_access_enabled = false
  ip_range_filter               = []
  local_authentication_enabled  = false
  minimal_tls_version           = "Tls12"
  automatic_failover_enabled    = true
  consistency_level             = "Session"
  backup_type                   = "Continuous"
  backup_tier                   = "Continuous7Days"

  geo_location = [
    {
      location          = "eastus"
      failover_priority = 0
    },
    {
      location          = "westus"
      failover_priority = 1
    }
  ]

  enable_sql_database = true
  user_object_id      = data.azurerm_client_config.current.object_id

  cmk_encryption_enabled      = true
  key_vault_id                = module.vault.id
  key_vault_rbac_auth_enabled = true
  admin_objects_ids           = [data.azurerm_client_config.current.object_id]

  managed_identities = {
    system_assigned            = true
    user_assigned_resource_ids = [azurerm_user_assigned_identity.app.id]
  }

  private_endpoints = {
    sql = {
      subnet_resource_id            = module.subnet.subnet_ids.pe
      private_dns_zone_resource_ids = [module.private_dns_zone.private_dns_zone_ids["cosmos_db"]]
    }
  }

  diagnostic_settings = {
    law = {
      workspace_resource_id = module.log_analytics.workspace_id
    }
  }

  role_assignments = {
    reader = {
      role_definition_id_or_name = "Cosmos DB Account Reader Role"
      principal_id               = data.azurerm_client_config.current.object_id
    }
  }

  lock = {
    kind = "CanNotDelete"
  }
}
