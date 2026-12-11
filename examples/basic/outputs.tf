output "cosmos_account_id" {
  value       = module.cosmos-db.cosmos_account_id
  description = "ID of the Cosmos DB account."
}

output "cosmos_account_name" {
  value       = module.cosmos-db.cosmos_account_name
  description = "Name of the Cosmos DB account."
}

output "cosmos_account_endpoint" {
  value       = module.cosmos-db.cosmos_account_endpoint
  description = "Primary endpoint of the Cosmos DB account."
}
