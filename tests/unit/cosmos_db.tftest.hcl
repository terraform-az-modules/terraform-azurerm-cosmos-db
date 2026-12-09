mock_provider "azurerm" {
  mock_resource "azurerm_cosmosdb_account" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.DocumentDB/databaseAccounts/cosmos-app-test-canadacentral"
    }
  }
}

mock_provider "azuread" {}
mock_provider "random" {}
mock_provider "time" {}

variables {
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

# Every optional input at its default.
run "defaults" {
  command = plan

  assert {
    condition     = length(azurerm_cosmosdb_account.db) == 1
    error_message = "One Cosmos DB account is expected with the default inputs."
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].kind == "GlobalDocumentDB"
    error_message = "The default kind is GlobalDocumentDB."
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].local_authentication_enabled == false
    error_message = "Local (key) authentication must be off by default."
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].minimal_tls_version == "Tls12"
    error_message = "The minimum TLS version must default to Tls12."
  }

  assert {
    condition     = length(azurerm_private_endpoint.pep) == 0 && length(azurerm_monitor_diagnostic_setting.cosmosdb_law) == 0
    error_message = "No private endpoint or diagnostic setting is expected by default."
  }

  assert {
    condition     = length(azurerm_user_assigned_identity.identity) == 0 && azurerm_cosmosdb_account.db[0].identity[0].type == "SystemAssigned"
    error_message = "Without CMK the account uses a system assigned identity."
  }
}

# local_authentication_enabled is the argument that sets the azurerm floor (4.78.0).
run "local_authentication_enabled" {
  command = plan

  variables {
    local_authentication_enabled = true
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].local_authentication_enabled == true
    error_message = "local_authentication_enabled must reach the account."
  }
}

run "mongo_private_endpoint" {
  command = plan

  variables {
    kind                       = "MongoDB"
    mongodb_enable             = true
    enable_private_endpoint    = true
    private_endpoint_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app/subnets/subnet1"
    private_dns_zone_ids       = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/privateDnsZones/privatelink.mongo.cosmos.azure.com"
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].mongo_server_version == "4.2"
    error_message = "MongoDB accounts get the default server version."
  }

  assert {
    condition     = azurerm_private_endpoint.pep[0].private_service_connection[0].subresource_names == tolist(["MongoDB"])
    error_message = "A MongoDB account's private endpoint targets the MongoDB subresource."
  }

  assert {
    condition     = contains([for c in azurerm_cosmosdb_account.db[0].capabilities : c.name], "EnableMongo")
    error_message = "MongoDB accounts get the EnableMongo capability."
  }
}

run "disabled" {
  command = plan

  variables {
    enabled = false
  }

  assert {
    condition     = length(azurerm_cosmosdb_account.db) == 0 && length(azurerm_private_endpoint.pep) == 0
    error_message = "enabled = false must create no Cosmos DB resources."
  }

  assert {
    condition     = output.cosmos_account_id == null && output.cosmos_account_name == null
    error_message = "Outputs must be null when the module is disabled."
  }
}
