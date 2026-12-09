##-----------------------------------------------------------------------------
## Standard interfaces (Azure module standard items 3 to 7).
## These sit next to the older flags (enable_private_endpoint,
## diagnostic_settings_enabled, ...), which keep working until the next major.
##-----------------------------------------------------------------------------

##-----------------------------------------------------------------------------
## Management lock on the Cosmos DB account
##-----------------------------------------------------------------------------
resource "azurerm_management_lock" "this" {
  count      = var.enabled && var.lock != null ? 1 : 0
  name       = coalesce(var.lock.name, "lock-${var.lock.kind}")
  scope      = azurerm_cosmosdb_account.db[0].id
  lock_level = var.lock.kind
  notes      = var.lock.kind == "CanNotDelete" ? "Cannot delete the resource or its child resources." : "Cannot delete or modify the resource or its child resources."

  depends_on = [
    azurerm_role_assignment.this,
    azurerm_private_endpoint.this_managed_dns_zone_groups,
    azurerm_private_endpoint.this_unmanaged_dns_zone_groups,
    azurerm_monitor_diagnostic_setting.this,
  ]
}

##-----------------------------------------------------------------------------
## Azure RBAC role assignments on the Cosmos DB account (control plane)
##-----------------------------------------------------------------------------
resource "azurerm_role_assignment" "this" {
  for_each = var.enabled ? var.role_assignments : {}

  scope                                  = azurerm_cosmosdb_account.db[0].id
  principal_id                           = each.value.principal_id
  role_definition_id                     = strcontains(lower(each.value.role_definition_id_or_name), lower(local.role_definition_resource_substring)) ? each.value.role_definition_id_or_name : null
  role_definition_name                   = strcontains(lower(each.value.role_definition_id_or_name), lower(local.role_definition_resource_substring)) ? null : each.value.role_definition_id_or_name
  condition                              = each.value.condition
  condition_version                      = each.value.condition_version
  description                            = each.value.description
  delegated_managed_identity_resource_id = each.value.delegated_managed_identity_resource_id
  principal_type                         = each.value.principal_type
  skip_service_principal_aad_check       = each.value.skip_service_principal_aad_check
}

##-----------------------------------------------------------------------------
## Diagnostic settings (any number, any destination)
##-----------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = var.enabled ? var.diagnostic_settings : {}

  name                           = coalesce(each.value.name, var.resource_position_prefix ? format("diag-%s-cosmos-%s", each.key, local.name) : format("%s-cosmos-diag-%s", local.name, each.key))
  target_resource_id             = azurerm_cosmosdb_account.db[0].id
  log_analytics_workspace_id     = each.value.workspace_resource_id
  log_analytics_destination_type = each.value.workspace_resource_id != null ? each.value.log_analytics_destination_type : null
  storage_account_id             = each.value.storage_account_resource_id
  eventhub_authorization_rule_id = each.value.event_hub_authorization_rule_resource_id
  eventhub_name                  = each.value.event_hub_name
  partner_solution_id            = each.value.marketplace_partner_resource_id

  dynamic "enabled_log" {
    for_each = each.value.log_categories
    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_log" {
    for_each = each.value.log_groups
    content {
      category_group = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = each.value.metric_categories
    content {
      category = enabled_metric.value
    }
  }
}

##-----------------------------------------------------------------------------
## Private endpoints for the Cosmos DB account.
## Two resources so that, with private_endpoints_manage_dns_zone_group = false,
## a DNS zone group managed elsewhere (e.g. Azure Policy) is left alone.
##-----------------------------------------------------------------------------
resource "azurerm_private_endpoint" "this_managed_dns_zone_groups" {
  for_each = var.enabled && var.private_endpoints_manage_dns_zone_group ? var.private_endpoints : {}

  name                          = coalesce(each.value.name, var.resource_position_prefix ? format("pe-%s-cosmos-%s", each.key, local.name) : format("%s-cosmos-pe-%s", local.name, each.key))
  location                      = coalesce(each.value.location, var.location)
  resource_group_name           = coalesce(each.value.resource_group_name, var.resource_group_name)
  subnet_id                     = each.value.subnet_resource_id
  custom_network_interface_name = each.value.network_interface_name
  tags                          = coalesce(each.value.tags, module.labels.tags)

  private_service_connection {
    name                           = coalesce(each.value.private_service_connection_name, format("psc-%s-cosmos-%s", each.key, local.name))
    is_manual_connection           = false
    private_connection_resource_id = azurerm_cosmosdb_account.db[0].id
    subresource_names              = [coalesce(each.value.subresource_name, local.subresource_name)]
  }

  dynamic "private_dns_zone_group" {
    for_each = length(each.value.private_dns_zone_resource_ids) > 0 ? ["this"] : []
    content {
      name                 = each.value.private_dns_zone_group_name
      private_dns_zone_ids = each.value.private_dns_zone_resource_ids
    }
  }

}

resource "azurerm_private_endpoint" "this_unmanaged_dns_zone_groups" {
  for_each = var.enabled && !var.private_endpoints_manage_dns_zone_group ? var.private_endpoints : {}

  name                          = coalesce(each.value.name, var.resource_position_prefix ? format("pe-%s-cosmos-%s", each.key, local.name) : format("%s-cosmos-pe-%s", local.name, each.key))
  location                      = coalesce(each.value.location, var.location)
  resource_group_name           = coalesce(each.value.resource_group_name, var.resource_group_name)
  subnet_id                     = each.value.subnet_resource_id
  custom_network_interface_name = each.value.network_interface_name
  tags                          = coalesce(each.value.tags, module.labels.tags)

  private_service_connection {
    name                           = coalesce(each.value.private_service_connection_name, format("psc-%s-cosmos-%s", each.key, local.name))
    is_manual_connection           = false
    private_connection_resource_id = azurerm_cosmosdb_account.db[0].id
    subresource_names              = [coalesce(each.value.subresource_name, local.subresource_name)]
  }


  lifecycle {
    ignore_changes = [private_dns_zone_group]
  }
}
