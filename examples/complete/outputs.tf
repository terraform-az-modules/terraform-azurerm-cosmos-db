output "resource_id" {
  value       = module.cosmos_db.resource_id
  description = "Resource ID of the Cosmos DB account."
}

output "name" {
  value       = module.cosmos_db.name
  description = "Name of the Cosmos DB account."
}

output "endpoint" {
  value       = module.cosmos_db.cosmos_account_endpoint
  description = "Endpoint of the Cosmos DB account."
}

output "private_endpoint_ids" {
  value       = { for k, v in module.cosmos_db.private_endpoints : k => v.id }
  description = "Private endpoint IDs, keyed like the input."
}

output "system_assigned_principal_id" {
  value       = module.cosmos_db.system_assigned_principal_id
  description = "Principal ID of the account's system assigned identity."
}
