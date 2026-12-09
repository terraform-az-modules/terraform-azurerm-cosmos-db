##-----------------------------------------------------------------------------
## Locals
##-----------------------------------------------------------------------------
locals {
  name = var.custom_name != null ? var.custom_name : module.labels.id

  # Detect actual API type from kind + capabilities [web:66]
  has_gremlin_capability   = contains([for c in var.capabilities : c.name], "EnableGremlin")
  has_cassandra_capability = contains([for c in var.capabilities : c.name], "EnableCassandra")
  has_table_capability     = contains([for c in var.capabilities : c.name], "EnableTable")

  # Determine effective API type
  effective_api_type = (
    var.kind == "MongoDB" ? "MongoDB" :
    var.kind == "Parse" ? "Table" :
    local.has_gremlin_capability ? "Gremlin" :
    local.has_cassandra_capability ? "Cassandra" :
    local.has_table_capability ? "Table" :
    "Sql" # Default to SQL for GlobalDocumentDB without special capabilities
  )

  # Map effective API type to private endpoint subresource name
  subresource_mapping = {
    "Sql"       = "Sql"
    "MongoDB"   = "MongoDB"
    "Cassandra" = "Cassandra"
    "Gremlin"   = "Gremlin"
    "Table"     = "Table"
  }

  subresource_name = local.subresource_mapping[local.effective_api_type]

  # Base diagnostic logs common to all APIs (REMOVED MongoRequests from here)
  # base_diagnostic_logs = [
  #   "DataPlaneRequests",
  #   "ControlPlaneRequests",
  #   "PartitionKeyStatistics",
  #   "PartitionKeyRUConsumption"
  # ]

  # API-specific additional logs
  api_specific_logs = {
    "MongoDB"   = ["MongoRequests"]
    "Sql"       = ["QueryRuntimeStatistics", "PartitionKeyStatistics"]
    "Gremlin"   = ["GremlinRequests"]
    "Cassandra" = ["CassandraRequests"]
    "Table"     = ["TableApiRequests"]
  }

  # Combine base + API-specific logs (no duplicates now)
  diagnostic_logs = distinct(concat(
    var.diagnostic_logs,
    lookup(local.api_specific_logs, local.effective_api_type, [])
  ))

  # API-specific capabilities to auto-inject
  api_capabilities = {
    "MongoDB"   = [{ name = "EnableMongo" }, { name = "EnableMongoRoleBasedAccessControl" }]
    "Gremlin"   = [{ name = "EnableGremlin" }]
    "Cassandra" = [{ name = "EnableCassandra" }]
    "Table"     = [{ name = "EnableTable" }]
  }

  # Merge user capabilities with API-required capabilities
  merged_capabilities = distinct(concat(
    var.capabilities,
    lookup(local.api_capabilities, local.effective_api_type, [])
  ))

  # Role definition IDs contain this path; anything else is a role name.
  role_definition_resource_substring = "/providers/Microsoft.Authorization/roleDefinitions"

  # Managed identities (standard item 7), backwards compatible with the
  # CMK-driven identity the module always set.
  managed_identities_set = var.managed_identities.system_assigned || length(var.managed_identities.user_assigned_resource_ids) > 0

  # Customer managed key: the module's own key and identity
  # (cmk_encryption_enabled) or an existing key (customer_managed_key).
  cmk_uai_given = var.customer_managed_key != null ? var.customer_managed_key.user_assigned_identity != null : false
  cmk_identity_id = (
    var.enabled && var.cmk_encryption_enabled ? azurerm_user_assigned_identity.identity[0].id :
    var.enabled && local.cmk_uai_given ? var.customer_managed_key.user_assigned_identity.resource_id :
    null
  )
  cmk_key_versionless_id = (
    var.enabled && var.cmk_encryption_enabled ? azurerm_key_vault_key.kvkey[0].versionless_id :
    var.enabled && var.customer_managed_key != null ? data.azurerm_key_vault_key.cmk[0].versionless_id :
    null
  )
  # Built from input flags, so the list length is known at plan.
  cmk_identity_ids = (var.enabled && var.cmk_encryption_enabled) || (var.enabled && local.cmk_uai_given) ? [local.cmk_identity_id] : []
  system_assigned  = local.managed_identities_set ? var.managed_identities.system_assigned : !(var.cmk_encryption_enabled || local.cmk_uai_given)
  user_assigned_identity_ids = distinct(concat(
    local.managed_identities_set ? tolist(var.managed_identities.user_assigned_resource_ids) : [],
    local.cmk_identity_ids,
  ))
  # Built from inputs only, so the type is known at plan.
  has_user_assigned = (local.managed_identities_set && length(var.managed_identities.user_assigned_resource_ids) > 0) || (var.enabled && (var.cmk_encryption_enabled || local.cmk_uai_given))
  identity_type = join(", ", compact([
    local.system_assigned ? "SystemAssigned" : "",
    local.has_user_assigned ? "UserAssigned" : "",
  ]))
}
