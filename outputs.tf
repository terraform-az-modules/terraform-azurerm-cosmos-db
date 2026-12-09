##-----------------------------------------------------------------------------
## Outputs
##-----------------------------------------------------------------------------
output "cosmos_account_id" {
  value       = try(azurerm_cosmosdb_account.db[0].id, null)
  description = "ID of the Cosmos DB account."
}

output "cosmos_account_name" {
  value       = try(azurerm_cosmosdb_account.db[0].name, null)
  description = "Name of the Cosmos DB account."
}

output "cosmos_account_endpoint" {
  value       = try(azurerm_cosmosdb_account.db[0].endpoint, null)
  description = "Primary endpoint of the Cosmos DB account."
}

output "sql_database_name" {
  value       = length(azurerm_cosmosdb_sql_database.example) > 0 ? azurerm_cosmosdb_sql_database.example[0].name : null
  description = "SQL database name (if created)."
}

output "sql_container_name" {
  value       = length(azurerm_cosmosdb_sql_container.example) > 0 ? azurerm_cosmosdb_sql_container.example[0].name : null
  description = "SQL container name (if created)."
}

output "mongo_database_names" {
  value       = [for k, v in azurerm_cosmosdb_mongo_database.mongo_db : v.name]
  description = "Mongo databases created (if any)."
}

output "gremlin_database_name" {
  value       = length(azurerm_cosmosdb_gremlin_database.example) > 0 ? azurerm_cosmosdb_gremlin_database.example[0].name : null
  description = "Gremlin database name (if created)."
}

output "cassandra_keyspace_name" {
  value       = length(azurerm_cosmosdb_cassandra_keyspace.example) > 0 ? azurerm_cosmosdb_cassandra_keyspace.example[0].name : null
  description = "Cassandra keyspace name (if created)."
}

output "cosmos_account_read_endpoints" {
  value       = try(azurerm_cosmosdb_account.db[0].read_endpoints, null)
  description = "Read endpoints of the Cosmos DB account."
}

output "cosmos_account_write_endpoints" {
  value       = try(azurerm_cosmosdb_account.db[0].write_endpoints, null)
  description = "Write endpoints of the Cosmos DB account."
}

output "cosmos_account_identity" {
  value       = try(azurerm_cosmosdb_account.db[0].identity, null)
  description = "Managed identity of the Cosmos DB account."
}

output "cosmos_account_consistency_policy" {
  value       = try(azurerm_cosmosdb_account.db[0].consistency_policy, null)
  description = "Consistency policy of the Cosmos DB account."
}

##-----------------------------------------------------------------------------
## Standard outputs (Azure module standard item 2)
##-----------------------------------------------------------------------------
output "resource_id" {
  value       = try(azurerm_cosmosdb_account.db[0].id, null)
  description = "Resource ID of the Cosmos DB account."
}

output "name" {
  value       = try(azurerm_cosmosdb_account.db[0].name, null)
  description = "Name of the Cosmos DB account."
}

output "resource" {
  value       = try(azurerm_cosmosdb_account.db[0], null)
  description = "The whole Cosmos DB account object. Sensitive: it holds the account keys and connection strings."
  sensitive   = true
}

output "private_endpoints" {
  value = {
    for k, v in merge(azurerm_private_endpoint.this_managed_dns_zone_groups, azurerm_private_endpoint.this_unmanaged_dns_zone_groups) : k => {
      id                 = v.id
      name               = v.name
      private_ip_address = try(v.private_service_connection[0].private_ip_address, null)
    }
  }
  description = "Private endpoints created from `private_endpoints`, keyed like the input: `id`, `name` and `private_ip_address` of each."
}

output "system_assigned_principal_id" {
  value       = try(azurerm_cosmosdb_account.db[0].identity[0].principal_id, null)
  description = "Principal ID of the account's system assigned identity, null when it has none."
}
