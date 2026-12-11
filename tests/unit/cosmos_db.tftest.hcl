mock_provider "azurerm" {
  mock_resource "azurerm_cosmosdb_account" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.DocumentDB/databaseAccounts/cosmos-app-test-canadacentral"
    }
  }

  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uai-app-test"
      principal_id = "11111111-1111-1111-1111-111111111111"
      client_id    = "22222222-2222-2222-2222-222222222222"
      tenant_id    = "33333333-3333-3333-3333-333333333333"
    }
  }
}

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

  assert {
    condition     = length(time_sleep.wait_for_rbac) == 0
    error_message = "The 60s RBAC wait must only exist when CMK with Key Vault RBAC is on."
  }

  assert {
    condition = (
      length(azurerm_management_lock.this) == 0 &&
      length(azurerm_role_assignment.this) == 0 &&
      length(azurerm_monitor_diagnostic_setting.this) == 0 &&
      length(azurerm_private_endpoint.this_managed_dns_zone_groups) == 0 &&
      length(azurerm_private_endpoint.this_unmanaged_dns_zone_groups) == 0
    )
    error_message = "No lock, role assignment, diagnostic setting or private endpoint is expected by default."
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
    enabled                     = false
    kind                        = "MongoDB"
    mongodb_enable              = true
    enable_mongo_user           = true
    cmk_encryption_enabled      = true
    key_vault_id                = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
    key_vault_rbac_auth_enabled = true
    mongodb_databases = [
      {
        name = "orders"
        collections = [
          { name = "items" }
        ]
      }
    ]
    lock = { kind = "CanNotDelete" }
    role_assignments = {
      reader = {
        role_definition_id_or_name = "Cosmos DB Account Reader Role"
        principal_id               = "11111111-1111-1111-1111-111111111111"
      }
    }
    diagnostic_settings = {
      law = {
        workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.OperationalInsights/workspaces/law-app-test"
      }
    }
    private_endpoints = {
      primary = {
        subnet_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app/subnets/subnet1"
      }
    }
  }

  assert {
    condition     = length(azurerm_cosmosdb_account.db) == 0 && length(azurerm_private_endpoint.pep) == 0
    error_message = "enabled = false must create no Cosmos DB resources."
  }

  assert {
    condition = (
      length(azurerm_cosmosdb_mongo_database.mongo_db) == 0 &&
      length(azurerm_cosmosdb_mongo_collection.main) == 0 &&
      length(azurerm_cosmosdb_mongo_user_definition.example) == 0 &&
      length(time_sleep.wait_for_rbac) == 0 &&
      length(azurerm_user_assigned_identity.identity) == 0
    )
    error_message = "enabled = false with MongoDB databases and CMK set must create no Mongo, CMK or wait resources."
  }

  assert {
    condition = (
      length(azurerm_management_lock.this) == 0 &&
      length(azurerm_role_assignment.this) == 0 &&
      length(azurerm_monitor_diagnostic_setting.this) == 0 &&
      length(azurerm_private_endpoint.this_managed_dns_zone_groups) == 0
    )
    error_message = "enabled = false must ignore the standard interfaces."
  }

  assert {
    condition     = output.cosmos_account_id == null && output.cosmos_account_name == null && output.resource_id == null && output.name == null
    error_message = "Outputs must be null when the module is disabled."
  }
}

# CMK with Key Vault RBAC: the module's identity, its role and the RBAC wait.
run "cmk" {
  command = plan

  variables {
    cmk_encryption_enabled      = true
    key_vault_id                = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
    key_vault_rbac_auth_enabled = true
  }

  assert {
    condition     = length(time_sleep.wait_for_rbac) == 1 && length(azurerm_role_assignment.identity_assigned) == 1
    error_message = "CMK with Key Vault RBAC needs the role assignment and one RBAC wait."
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].identity[0].type == "UserAssigned"
    error_message = "With CMK and managed_identities unset the account keeps the module's user assigned identity only."
  }

  assert {
    condition     = length(azurerm_key_vault_access_policy.identity) == 0
    error_message = "No access policy when Key Vault uses RBAC."
  }
}

# The CMK role is scoped to the key, not the whole vault. The key ID is known
# only after apply, so this run applies against the mocks.
run "cmk_role_scoped_to_key" {
  command = apply

  variables {
    cmk_encryption_enabled      = true
    key_vault_id                = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
    key_vault_rbac_auth_enabled = true
  }

  override_resource {
    target = azurerm_key_vault_key.kvkey
    values = {
      id                      = "https://kv-app-test.vault.azure.net/keys/kvk-app-test/00000000000000000000000000000000"
      versionless_id          = "https://kv-app-test.vault.azure.net/keys/kvk-app-test"
      resource_versionless_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test/keys/kvk-app-test"
    }
  }

  assert {
    condition     = azurerm_role_assignment.identity_assigned[0].scope == azurerm_key_vault_key.kvkey[0].resource_versionless_id
    error_message = "Key Vault Crypto Service Encryption User must be scoped to the key."
  }
}

run "cmk_without_rbac" {
  command = plan

  variables {
    cmk_encryption_enabled      = true
    key_vault_id                = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
    key_vault_rbac_auth_enabled = false
  }

  assert {
    condition     = length(time_sleep.wait_for_rbac) == 0 && length(azurerm_role_assignment.identity_assigned) == 0
    error_message = "No RBAC role or wait when Key Vault uses access policies."
  }

  assert {
    condition     = length(azurerm_key_vault_access_policy.identity) == 1
    error_message = "Without Key Vault RBAC the module must give its CMK identity an access policy."
  }

  assert {
    condition     = toset(azurerm_key_vault_access_policy.identity[0].key_permissions) == toset(["Get", "WrapKey", "UnwrapKey"])
    error_message = "The CMK access policy grants exactly Get, WrapKey and UnwrapKey on keys."
  }

  assert {
    condition     = azurerm_key_vault_access_policy.identity[0].key_vault_id == var.key_vault_id
    error_message = "The CMK access policy must be on key_vault_id."
  }
}

# Standard interfaces: lock, role assignments, diagnostic settings,
# private endpoints and managed identities.
run "standard_interfaces" {
  command = plan

  variables {
    lock = {
      kind = "CanNotDelete"
    }
    role_assignments = {
      reader_by_name = {
        role_definition_id_or_name = "Cosmos DB Account Reader Role"
        principal_id               = "11111111-1111-1111-1111-111111111111"
        principal_type             = "Group"
      }
      reader_by_id = {
        role_definition_id_or_name = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/roleDefinitions/fbdf93bf-df7d-467e-a4d2-9458aa1360c8"
        principal_id               = "22222222-2222-2222-2222-222222222222"
      }
    }
    diagnostic_settings = {
      law = {
        workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.OperationalInsights/workspaces/law-app-test"
      }
      storage = {
        log_groups                  = []
        log_categories              = ["DataPlaneRequests", "ControlPlaneRequests"]
        storage_account_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Storage/storageAccounts/stapptest"
      }
    }
    private_endpoints = {
      primary = {
        subnet_resource_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app/subnets/subnet1"
        private_dns_zone_resource_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/privateDnsZones/privatelink.documents.azure.com"]
      }
      secondary = {
        subnet_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app/subnets/subnet2"
      }
    }
    managed_identities = {
      system_assigned            = true
      user_assigned_resource_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uai-app-test"]
    }
  }

  assert {
    condition     = azurerm_management_lock.this[0].lock_level == "CanNotDelete" && azurerm_management_lock.this[0].name == "lock-CanNotDelete"
    error_message = "lock must create one CanNotDelete lock with the default name."
  }

  assert {
    condition     = azurerm_role_assignment.this["reader_by_name"].role_definition_name == "Cosmos DB Account Reader Role" && azurerm_role_assignment.this["reader_by_name"].principal_type == "Group"
    error_message = "A role name must go to role_definition_name."
  }

  assert {
    condition     = azurerm_role_assignment.this["reader_by_id"].role_definition_id == "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/roleDefinitions/fbdf93bf-df7d-467e-a4d2-9458aa1360c8"
    error_message = "A role definition ID must go to role_definition_id."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this) == 2 && azurerm_monitor_diagnostic_setting.this["law"].log_analytics_destination_type == "Dedicated"
    error_message = "Each diagnostic_settings entry must create one setting; workspace settings default to Dedicated tables."
  }

  assert {
    condition     = [for l in azurerm_monitor_diagnostic_setting.this["law"].enabled_log : l.category_group] == ["allLogs"]
    error_message = "log_groups defaults to allLogs."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this["storage"].enabled_log) == 2 && azurerm_monitor_diagnostic_setting.this["storage"].storage_account_id != null
    error_message = "log_categories and the storage destination must reach the setting."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this_managed_dns_zone_groups) == 2 && length(azurerm_private_endpoint.this_unmanaged_dns_zone_groups) == 0
    error_message = "With private_endpoints_manage_dns_zone_group = true every endpoint is managed."
  }

  assert {
    condition     = azurerm_private_endpoint.this_managed_dns_zone_groups["primary"].private_service_connection[0].subresource_names == tolist(["Sql"])
    error_message = "A GlobalDocumentDB account's endpoint defaults to the Sql subresource."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this_managed_dns_zone_groups["primary"].private_dns_zone_group) == 1 && length(azurerm_private_endpoint.this_managed_dns_zone_groups["secondary"].private_dns_zone_group) == 0
    error_message = "A zone group is created only when zone IDs are given."
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].identity[0].type == "SystemAssigned, UserAssigned" && length(azurerm_cosmosdb_account.db[0].identity[0].identity_ids) == 1
    error_message = "managed_identities must set both identity kinds."
  }
}

run "private_endpoints_unmanaged_dns" {
  command = plan

  variables {
    kind                                    = "MongoDB"
    private_endpoints_manage_dns_zone_group = false
    private_endpoints = {
      primary = {
        subnet_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app/subnets/subnet1"
      }
    }
  }

  assert {
    condition     = length(azurerm_private_endpoint.this_managed_dns_zone_groups) == 0 && length(azurerm_private_endpoint.this_unmanaged_dns_zone_groups) == 1
    error_message = "With private_endpoints_manage_dns_zone_group = false endpoints go to the unmanaged resource."
  }

  assert {
    condition     = azurerm_private_endpoint.this_unmanaged_dns_zone_groups["primary"].private_service_connection[0].subresource_names == tolist(["MongoDB"])
    error_message = "A MongoDB account's endpoint defaults to the MongoDB subresource."
  }

  assert {
    condition     = keys(output.private_endpoints) == ["primary"] && keys(output.private_endpoints["primary"]) == ["id", "name", "private_ip_address"]
    error_message = "The private_endpoints output returns id, name and private_ip_address per endpoint, not the whole resource."
  }
}

run "invalid_lock_kind" {
  command = plan

  variables {
    lock = { kind = "Delete" }
  }

  expect_failures = [var.lock]
}

# ReadOnly blocks the listKeys POST the provider makes on every refresh.
run "readonly_lock_rejected" {
  command = plan

  variables {
    lock = { kind = "ReadOnly" }
  }

  expect_failures = [var.lock]
}

run "diagnostic_setting_without_destination" {
  command = plan

  variables {
    diagnostic_settings = {
      none = {}
    }
  }

  expect_failures = [var.diagnostic_settings]
}

# customer_managed_key: an existing key and identity, nothing created for CMK.
run "customer_managed_key" {
  command = plan

  override_data {
    target = data.azurerm_key_vault_key.cmk[0]
    values = {
      versionless_id = "https://kv-app-test.vault.azure.net/keys/cmk-app"
    }
  }

  variables {
    customer_managed_key = {
      key_vault_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
      key_name              = "cmk-app"
      user_assigned_identity = {
        resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uai-cmk"
      }
    }
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].key_vault_key_id == "https://kv-app-test.vault.azure.net/keys/cmk-app"
    error_message = "The account must use the versionless ID of the given key."
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].default_identity_type == "UserAssignedIdentity=/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uai-cmk"
    error_message = "The given identity must be the account's default identity."
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].identity[0].type == "UserAssigned"
    error_message = "With customer_managed_key and its identity, the account has that user assigned identity only."
  }

  assert {
    condition     = length(azurerm_key_vault_key.kvkey) == 0 && length(azurerm_user_assigned_identity.identity) == 0 && length(azurerm_role_assignment.identity_assigned) == 0 && length(time_sleep.wait_for_rbac) == 0
    error_message = "customer_managed_key must not create a key, identity, role assignment or RBAC wait."
  }
}

# customer_managed_key without an identity: Azure's first party identity.
run "customer_managed_key_first_party" {
  command = plan

  override_data {
    target = data.azurerm_key_vault_key.cmk[0]
    values = {
      versionless_id = "https://kv-app-test.vault.azure.net/keys/cmk-app"
    }
  }

  variables {
    customer_managed_key = {
      key_vault_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
      key_name              = "cmk-app"
    }
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].key_vault_key_id == "https://kv-app-test.vault.azure.net/keys/cmk-app"
    error_message = "The account must use the versionless ID of the given key."
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].identity[0].type == "SystemAssigned"
    error_message = "Without a CMK identity the account keeps its system assigned identity."
  }
}

run "customer_managed_key_and_module_cmk" {
  command = plan

  variables {
    cmk_encryption_enabled = true
    key_vault_id           = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
    customer_managed_key = {
      key_vault_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
      key_name              = "cmk-app"
    }
  }

  expect_failures = [var.customer_managed_key]
}

# v3.0.0 secure defaults (issue #23): no public access, no allowed IP range,
# no password defaults, and nothing that needs a password is created.
run "secure_defaults" {
  command = plan

  assert {
    condition     = azurerm_cosmosdb_account.db[0].public_network_access_enabled == false
    error_message = "Public network access must be off by default."
  }

  assert {
    condition     = length(azurerm_cosmosdb_account.db[0].ip_range_filter) == 0
    error_message = "ip_range_filter must be empty by default."
  }

  assert {
    condition     = var.default_admin_password == null && var.password == null && var.administrator_login_password == null
    error_message = "The password inputs must have no default."
  }

  assert {
    condition = (
      length(azurerm_cosmosdb_cassandra_cluster.example) == 0 &&
      length(azurerm_cosmosdb_postgresql_cluster.example) == 0 &&
      length(azurerm_cosmosdb_postgresql_role.example) == 0 &&
      length(azurerm_cosmosdb_mongo_user_definition.example) == 0
    )
    error_message = "No resource that needs a password is created by default."
  }
}

run "public_access_opt_in" {
  command = plan

  variables {
    public_network_access_enabled = true
    ip_range_filter               = ["203.0.113.0/24"]
  }

  assert {
    condition     = azurerm_cosmosdb_account.db[0].public_network_access_enabled == true
    error_message = "public_network_access_enabled = true must reach the account."
  }

  assert {
    condition     = contains(tolist(azurerm_cosmosdb_account.db[0].ip_range_filter), "203.0.113.0/24")
    error_message = "ip_range_filter must reach the account."
  }
}

run "postgresql_without_passwords" {
  command = plan

  variables {
    postgresql_enable = true
  }

  expect_failures = [var.administrator_login_password, var.password]
}

run "postgresql_blank_password" {
  command = plan

  variables {
    postgresql_enable            = true
    administrator_login_password = "Admin-Pass-0001!"
    password                     = "   "
  }

  expect_failures = [var.password]
}

run "postgresql_with_passwords" {
  command = plan

  variables {
    postgresql_enable            = true
    administrator_login_password = "Admin-Pass-0001!"
    password                     = "Role-Pass-0001!"
  }

  assert {
    condition     = length(azurerm_cosmosdb_postgresql_cluster.example) == 1 && length(azurerm_cosmosdb_postgresql_role.example) == 1
    error_message = "With both passwords set, the PostgreSQL cluster and role are created."
  }

  assert {
    condition     = azurerm_cosmosdb_postgresql_cluster.example[0].administrator_login_password == "Admin-Pass-0001!" && azurerm_cosmosdb_postgresql_role.example[0].password == "Role-Pass-0001!"
    error_message = "The passwords must reach the cluster and the role."
  }
}

run "cassandra_core_without_password" {
  command = plan

  variables {
    cassandra_enable               = true
    enable_cassandra_core          = true
    delegated_management_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app/subnets/cassandra"
    role_principal_id              = "44444444-4444-4444-4444-444444444444"
  }

  expect_failures = [var.default_admin_password]
}

run "cassandra_core_with_password" {
  command = plan

  variables {
    cassandra_enable               = true
    enable_cassandra_core          = true
    delegated_management_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app/subnets/cassandra"
    role_principal_id              = "44444444-4444-4444-4444-444444444444"
    default_admin_password         = "Cassandra-Pass-0001!"
  }

  assert {
    condition     = azurerm_cosmosdb_cassandra_cluster.example[0].default_admin_password == "Cassandra-Pass-0001!"
    error_message = "default_admin_password must reach the Cassandra cluster."
  }
}

# Cassandra without the managed instance cluster needs no admin password.
run "cassandra_without_core_needs_no_password" {
  command = plan

  variables {
    cassandra_enable = true
  }

  assert {
    condition     = length(azurerm_cosmosdb_cassandra_cluster.example) == 0
    error_message = "No Cassandra cluster without enable_cassandra_core."
  }
}

run "mongo_user_without_password" {
  command = plan

  variables {
    mongodb_enable    = true
    kind              = "MongoDB"
    enable_mongo_user = true
    mongodb_databases = [{ name = "app" }]
  }

  expect_failures = [var.password]
}

run "mongo_user_with_password" {
  command = plan

  variables {
    mongodb_enable    = true
    kind              = "MongoDB"
    enable_mongo_user = true
    mongodb_databases = [{ name = "app" }]
    password          = "Mongo-Pass-0001!"
  }

  assert {
    condition     = length(azurerm_cosmosdb_mongo_user_definition.example) == 1
    error_message = "With a password set, the Mongo user is created."
  }
}

run "disabled_needs_no_password" {
  command = plan

  variables {
    enabled               = false
    postgresql_enable     = true
    cassandra_enable      = true
    enable_cassandra_core = true
  }

  assert {
    condition     = length(azurerm_cosmosdb_postgresql_cluster.example) == 0 && length(azurerm_cosmosdb_cassandra_cluster.example) == 0
    error_message = "enabled = false creates nothing and needs no password."
  }
}

# role_principal_id is required (a UUID) wherever a role assignment uses it.
run "role_without_principal" {
  command = plan

  variables {
    enable_role        = true
    virtual_network_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app"
  }

  expect_failures = [var.role_principal_id]
}

run "role_with_invalid_principal" {
  command = plan

  variables {
    enable_role        = true
    virtual_network_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app"
    role_principal_id  = "not-a-uuid"
  }

  expect_failures = [var.role_principal_id]
}

run "cassandra_core_without_principal" {
  command = plan

  variables {
    cassandra_enable               = true
    enable_cassandra_core          = true
    delegated_management_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app/subnets/cassandra"
    default_admin_password         = "Cassandra-Pass-0001!"
  }

  expect_failures = [var.role_principal_id]
}

run "role_with_principal" {
  command = plan

  variables {
    enable_role        = true
    virtual_network_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app"
    role_principal_id  = "44444444-4444-4444-4444-444444444444"
  }

  assert {
    condition     = length(azurerm_role_assignment.example) == 1 && azurerm_role_assignment.example[0].principal_id == "44444444-4444-4444-4444-444444444444"
    error_message = "With a UUID set, the role assignment is created for that principal."
  }
}
