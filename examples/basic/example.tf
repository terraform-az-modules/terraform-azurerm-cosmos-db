provider "azurerm" {
  features {}
}

##-----------------------------------------------------------------------------
## Cosmos DB module call
## Minimum call: a SQL API (GlobalDocumentDB) account in one region.
## The resource group name is a placeholder; point it at an existing group.
##-----------------------------------------------------------------------------
module "cosmos-db" {
  source              = "../../"
  name                = "app"
  environment         = "test"
  location            = "canadacentral"
  resource_group_name = "rg-app-test"

  geo_location = [
    {
      location          = "canadacentral"
      failover_priority = 0
    }
  ]
}
