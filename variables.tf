
##-----------------------------------------------------------------------------
## Naming convention
##-----------------------------------------------------------------------------
variable "custom_name" {
  type        = string
  default     = null
  description = "Override default naming convention"
}

variable "resource_position_prefix" {
  type        = bool
  default     = true
  description = <<EOT
Controls the placement of the resource type keyword (e.g., "vnet", "ddospp") in the resource name.

- If true, the keyword is prepended: "vnet-core-dev".
- If false, the keyword is appended: "core-dev-vnet".

This helps maintain naming consistency based on organizational preferences.
EOT
}

##-----------------------------------------------------------------------------
## Labels
##-----------------------------------------------------------------------------
variable "name" {
  type        = string
  default     = null
  description = "Name  (e.g. `app` or `cluster`)."
}

variable "location" {
  type        = string
  default     = null
  description = "The location/region where the virtual network is created. Changing this forces a new resource to be created."
}

variable "environment" {
  type        = string
  default     = null
  description = "Environment (e.g. `prod`, `dev`, `staging`)."
}

variable "managedby" {
  type        = string
  default     = "terraform-az-modules"
  description = "ManagedBy, eg 'terraform-az-modules'."
}

variable "label_order" {
  type        = list(string)
  default     = ["name", "environment", "location"]
  description = "The order of labels used to construct resource names or tags. If not specified, defaults to ['name', 'environment', 'location']."
}

variable "repository" {
  type        = string
  default     = "https://github.com/terraform-az-modules/terraform-azure-vnet"
  description = "Terraform current module repo"

  validation {
    # regex(...) fails if it cannot find a match
    condition     = can(regex("^https://", var.repository))
    error_message = "The module-repo value must be a valid Git repo link."
  }
}

variable "deployment_mode" {
  type        = string
  default     = "terraform"
  description = "Specifies how the infrastructure/resource is deployed"
}

variable "extra_tags" {
  type        = map(string)
  default     = null
  description = "Variable to pass extra tags."
  sensitive   = true
}

##-----------------------------------------------------------------------------
## Global Variables
##-----------------------------------------------------------------------------
variable "resource_group_name" {
  type        = string
  default     = null
  description = "A container that holds related resources for an Azure solution."
}

variable "enabled" {
  type        = bool
  default     = true
  description = "Flag to control module creation. If false, module resources are not created."
}

variable "geo_location" {
  type = list(object({
    location          = string
    failover_priority = number
  }))
  default     = []
  description = "A list of geo locations for the Cosmos DB account."
}

variable "offer_type" {
  type        = string
  default     = "Standard"
  description = "The offer type for Cosmos DB, e.g. 'Standard'."
}

variable "kind" {
  type        = string
  default     = "GlobalDocumentDB"
  description = "The kind of Cosmos DB account to create. Possible values are GlobalDocumentDB, MongoDB, Parse, Gremlin, Cassandra, and Table."
}

variable "ip_range_filter" {
  type        = list(string)
  default     = []
  description = "A set of IP addresses or IP address ranges in CIDR form to be included as the allowed list of client IPs for the Cosmos DB account. Defaults to none. Only takes effect with `public_network_access_enabled = true`."
}

variable "free_tier_enabled" {
  type        = bool
  default     = false
  description = "Enable the Free Tier pricing option for this Cosmos DB account."
}

variable "analytical_storage_enabled" {
  type        = bool
  default     = false
  description = "Enable Analytical Storage option for this Cosmos DB account."
}

variable "automatic_failover_enabled" {
  type        = bool
  default     = false
  description = "Enable automatic failover for this Cosmos DB account."
}

variable "partition_merge_enabled" {
  type        = bool
  default     = false
  description = "Is partition merge on the Cosmos DB account enabled?"
}

variable "burst_capacity_enabled" {
  type        = bool
  default     = false
  description = "Enable burst capacity for this Cosmos DB account."
}

variable "public_network_access_enabled" {
  type        = bool
  default     = false
  description = "Whether or not public network access is allowed for this Cosmos DB account. Defaults to `false`: reach the account through a private endpoint, or set this to `true` together with `ip_range_filter` and `virtual_network_rule`."
}

variable "capabilities" {
  type = list(object({
    name = string
  }))
  default     = []
  description = "The capabilities which should be enabled for this Cosmos DB account."
}

variable "is_virtual_network_filter_enabled" {
  type        = bool
  default     = false
  description = "Enables virtual network filtering for this Cosmos DB account."
}

variable "network_acl_bypass_for_azure_services" {
  type        = bool
  default     = false
  description = "If Azure services can bypass ACLs."
}

variable "identity" {
  type        = any
  default     = "SystemAssigned"
  description = "An identity block as defined below."
}

variable "minimal_tls_version" {
  type        = string
  default     = "Tls12"
  description = "The minimum TLS version that clients must use to connect to the Cosmos DB account."
}

variable "consistency_level" {
  default     = "BoundedStaleness"
  type        = string
  description = "Consistency level for the Cosmos DB account."
}

variable "max_interval_in_seconds" {
  default     = 300
  type        = number
  description = "The maximum interval (in seconds) allowed between read requests for the Cosmos DB account."
}

variable "max_staleness_prefix" {
  default     = 100000
  type        = number
  description = "The maximum staleness prefix in Cosmos DB to determine how long a request can be stale."
}

variable "role_definition_name" {
  type        = string
  default     = "Network Contributor"
  description = "Role definition name for Azure role assignments (e.g., 'Network Contributor')."
}

variable "role_principal_id" {
  type        = string
  default     = ""
  description = "Object ID (UUID) of the principal for the role assignment (user, group, or service principal). Required when `enable_role` is `true`, or when `cassandra_enable` and `enable_cassandra_core` are both `true`."

  validation {
    condition     = !(var.enabled && (var.enable_role || (var.cassandra_enable && var.enable_cassandra_core))) || can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.role_principal_id))
    error_message = "role_principal_id must be a principal object ID (UUID) when enable_role is true, or when cassandra_enable and enable_cassandra_core are both true."
  }
}

variable "delegated_management_subnet_id" {
  type        = string
  default     = ""
  description = "The resource ID of the delegated management subnet to associate with the Cosmos DB account.Used in cassandra cluster and datacenter."
}

variable "default_admin_password" {
  type        = string
  default     = null
  description = "The initial admin password of the Cassandra managed instance cluster. No default: required when `cassandra_enable` and `enable_cassandra_core` are both `true`."
  sensitive   = true

  validation {
    condition     = !(var.enabled && var.cassandra_enable && var.enable_cassandra_core) || try(trimspace(var.default_admin_password) != "", false)
    error_message = "default_admin_password must be set when cassandra_enable and enable_cassandra_core are true."
  }
}

variable "virtual_network_id" {
  type        = string
  default     = ""
  description = "The resource ID of the virtual network to associate with the Cosmos DB account."
}

variable "local_authentication_method" {
  type        = string
  default     = "None"
  description = "The authentication method for local users, e.g., 'None', 'Password', or 'Active Directory'."
}

variable "hours_between_backups" {
  type        = number
  default     = 24
  description = "Number of hours between backups for the Cosmos DB account."
}

variable "repair_enabled" {
  type        = bool
  default     = true
  description = "Flag to enable repair for the Cosmos DB account."
}

variable "cassandra_version" {
  default     = 3.11
  type        = number
  description = "Version of Cassandra to use in the Cosmos DB account."
}

variable "timeouts" {
  type = list(object({
    create = string
    read   = string
    update = string
    delete = string
  }))
  default = [
    {
      create = "10m"
      read   = "5m"
      update = "10m"
      delete = "5m"
    }
  ]
  description = "Timeout settings for resource creation, update, and deletion."
}

variable "node_count" {
  default     = 3
  type        = number
  description = "The number of nodes for the Cosmos DB account."
}

variable "disk_count" {
  default     = 4
  type        = number
  description = "The number of disks associated with the Cosmos DB account."
}

variable "sku_name" {
  default     = "Standard_E16s_v5"
  type        = string
  description = "SKU name for the Cosmos DB account."
}

variable "availability_zones_enabled" {
  default     = true
  type        = bool
  description = "Enable or disable availability zones for the Cosmos DB account."
}

variable "disk_sku" {
  type        = string
  default     = "P30"
  description = "The SKU for the disk storage associated with the Cosmos DB account."
}

variable "throughput" {
  default     = 400
  type        = number
  description = "The throughput (RU/s) for the Cosmos DB account."
}

variable "max_throughput" {
  default     = 1000
  type        = number
  description = "Maximum throughput (RU/s) for the Cosmos DB account."
}

variable "local_authentication_enabled" {
  type        = bool
  default     = false
  description = "Whether local authentication is enabled for the Cosmos DB account."
}

variable "access_key_metadata_writes_enabled" {
  type        = bool
  default     = false
  description = "Whether access key metadata writes are enabled for the Cosmos DB account."
}

variable "default_ttl" {
  default     = 1
  type        = number
  description = "The default TTL (time-to-live) for items in the Cosmos DB account."
}

variable "unique_key_path" {
  default     = []
  type        = list(string)
  description = "Paths for the unique key constraint."
}

variable "partition_key_version" {
  type        = number
  default     = 1
  description = "Version of the partition key for Cosmos DB schema."
}

variable "allowed_headers" {
  type        = list(string)
  default     = ["Content-Type", "Authorization"]
  description = "A list of headers that are allowed to be part of the cross-origin request."
}

variable "allowed_origins" {
  type        = list(string)
  default     = ["*"]
  description = "A list of origin domains that are allowed by CORS."
}

variable "exposed_headers" {
  type        = list(string)
  default     = ["Content-Type", "X-Custom-Header"]
  description = "A list of response headers that are exposed to CORS clients."
}

variable "backup_type" {
  type        = string
  default     = "Periodic"
  description = "The type of the backup. Possible values are 'Continuous' and 'Periodic'. Migration from Periodic to Continuous is one-way."
}

variable "interval_in_minutes" {
  type        = number
  default     = 60
  description = "The interval in minutes between two backups (60 to 1440). Defaults to 240."
}

variable "retention_in_hours" {
  type        = number
  default     = 8
  description = "The time in hours that each backup is retained (8 to 720). Defaults to 8."
}

variable "storage_redundancy" {
  type        = string
  default     = null
  description = "The type of backup residency. Possible values are 'Geo', 'Local', and 'Zone'. Defaults to 'Geo'."
}

variable "role_name" {
  default     = "test123"
  type        = string
  description = "The name of the role definition for Cosmos DB Mongo collection."
}

variable "privileges" {
  type = list(object({
    actions = list(string)
    resource = object({
      collection_name = string
      db_name         = string
    })
  }))
  default = [
    {
      actions = ["find", "insert"]
      resource = {
        collection_name = "my_collection"
        db_name         = "my_database"
      }
    }
  ]
  description = "A list of privileges that define actions and resources in Cosmos DB Mongo collection."
}

variable "username" {
  default     = "testuser"
  type        = string
  description = "The username for the Cosmos DB Mongo collection."
}

variable "password" {
  default     = null
  type        = string
  description = "The password of the Mongo user (`enable_mongo_user`) and of the PostgreSQL role (`postgresql_enable`). No default: required when either of them is created."
  sensitive   = true

  validation {
    condition = !(var.enabled && (
      var.postgresql_enable ||
      (var.mongodb_enable && var.kind == "MongoDB" && var.enable_mongo_user && try(length(var.mongodb_databases) > 0, false))
    )) || try(trimspace(var.password) != "", false)
    error_message = "password must be set when postgresql_enable is true or a Mongo user is created (mongodb_enable, kind = \"MongoDB\", enable_mongo_user and at least one mongodb_databases entry)."
  }
}

variable "administrator_login_password" {
  type        = string
  default     = null
  description = "The administrator login password of the Cosmos DB for PostgreSQL cluster (and its replica). No default: required when `postgresql_enable` is `true`."
  sensitive   = true

  validation {
    condition     = !(var.enabled && var.postgresql_enable) || try(trimspace(var.administrator_login_password) != "", false)
    error_message = "administrator_login_password must be set when postgresql_enable is true."
  }
}

variable "coordinator_storage_quota_in_mb" {
  type        = number
  default     = 131072
  description = "The storage quota for the coordinator in megabytes."
}

variable "coordinator_vcore_count" {
  type        = number
  default     = 2
  description = "The number of vCores allocated to the coordinator."
}

variable "node_public_ip_access_enabled" {
  type        = bool
  default     = false
  description = "Indicates if public access is enabled on worker nodes."
}

variable "node_server_edition" {
  type        = string
  default     = "MemoryOptimized"
  description = "The edition of the node server. Possible values are BurstableGeneralPurpose, BurstableMemoryOptimized, GeneralPurpose, and MemoryOptimized."
}

variable "sql_version" {
  type    = number
  default = 15
  validation {
    condition     = contains([11, 12, 13, 14, 15, 16, 9.5], var.sql_version)
    error_message = "The PostgreSQL version must be one of the allowed values: 11, 12, 13, 14, 15, or 16."
  }
  description = "The major PostgreSQL version on the Azure Cosmos DB for PostgreSQL cluster. Possible values are 11, 12, 13, 14, 15, and 16."
}

variable "point_in_time_in_utc" {
  type        = string
  default     = "2024-11-05T00:00:00Z"
  description = "The date and time in UTC (ISO8601 format) for the Azure Cosmos DB for PostgreSQL cluster restore. Changing this forces a new resource to be created."
}

variable "node_storage_quota_in_mb" {
  type        = number
  default     = 1048576
  description = "The storage quota in MB on each worker node."

  validation {
    condition = contains(
      [
        32768,
        65536,
        131072,
        262144,
        524288,
        1048576,
        2097152,
        4194304,
        8388608,
        16777216
      ],
      var.node_storage_quota_in_mb
    )
    error_message = "The storage quota must be one of: 32768, 65536, 131072, 262144, 524288, 1048576, 2097152, 4194304, 8388608, or 16777216."
  }
}

variable "ha_enabled" {
  type        = bool
  default     = false
  description = "Is high availability enabled for the Azure Cosmos DB for PostgreSQL cluster? Defaults to false."
}

variable "citus_version" {
  type        = number
  default     = 11.1
  description = "The Citus extension version on the Azure Cosmos DB for PostgreSQL cluster."
}

variable "node_vcores" {
  type        = number
  default     = 2
  description = "The vCores count on each worker node. Possible values are 1, 2, 4, 8, 16, 32, 64, 96, and 104."
}

variable "maintenance_window" {
  type = object({
    day_of_week  = number
    start_hour   = number
    start_minute = number
  })
  default = {
    day_of_week  = 0
    start_hour   = 0
    start_minute = 0
  }
  description = "The maintenance window for Azure Cosmos DB for PostgreSQL cluster."
}

variable "ip_ranges" {
  type = list(object({
    start_ip_address = string
    end_ip_address   = string
  }))
  default     = []
  description = "List of IP ranges (start and end) for firewall rules"
}

variable "unique_key" {
  type = object({
    paths = list(string)
  })
  default = {
    paths = ["/container/id"]
  }
  description = "Unique key configuration for the Cosmos DB collection."
}

variable "instance_count" {
  type        = number
  default     = 1
  description = "The number of Cosmos DB instances."
}

variable "instance_size" {
  type        = string
  default     = "Cosmos.D4s"
  description = "The size of the Cosmos DB instance."
}

variable "function_body" {
  type        = string
  default     = "function trigger() { console.log('Hello, world!'); }"
  description = "The body of the function in the trigger."
}

variable "user_object_id" {
  type        = string
  default     = ""
  description = "The ID of the Principal (User, Group or Service Principal) to assign the Role Definition to. Changing this forces a new resource to be created."
}

variable "permissions_data_actions" {
  type        = list(string)
  default     = ["Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers/items/read"]
  description = "List of data actions for CosmosDB permissions."
}

variable "role_type" {
  description = "Type of the Cosmos DB SQL role definition: BuiltInRole or CustomRole."
  type        = string
  default     = "CustomRole"
}

variable "operation_type" {
  type        = string
  default     = "Delete"
  description = "The type of operation for the API request or custom role action."
}

variable "request_type" {
  type        = string
  default     = "Post"
  description = "The HTTP method type (e.g., Post, Get, Put, Delete) for the API request."
}

variable "postgres_replica_enable" {
  type        = bool
  default     = false
  description = "Enable it when you want to replicate your Main Postgres SQL"
}

variable "postgresql_node_configurations" {
  description = "A map of PostgreSQL node configurations (key = configuration name, value = configuration value)."
  type        = map(string)
  default     = {}
  # Example input:
  # {
  #   "array_nulls"     = "on"
  #   "backslash_quote" = "on"
  # }
}

variable "source_resource_id" {
  type        = string
  default     = null
  description = "ID PASS"
}

variable "gremlin_enable" {
  type        = bool
  default     = false
  description = "Enable Gremlin DataBase By Defaullt its True"
}

variable "postgresql_enable" {
  type        = bool
  default     = false
  description = "Enable PostgreSQL DataBase By Defaullt its True"
}

variable "cassandra_enable" {
  type        = bool
  default     = false
  description = "Enable Cassandra DataBase By Defaullt its True"
}

variable "enable_cassandra_core" {
  type        = bool
  default     = false
  description = "Enable Cassandra Core functionality"
}

variable "mongodb_enable" {
  type        = bool
  default     = false
  description = "Enable MongoDB DataBase By Defaullt its True"
}

variable "enable_sql_database" {
  type        = bool
  default     = false
  description = "Enable SQL Database By Defaullt its True"
}

variable "sql_partition_key_paths" {
  type        = list(string)
  default     = ["/definition/id"]
  description = "Partition key paths for the Cosmos DB SQL container."
}

variable "sql_partition_key_version" {
  type        = number
  default     = 1
  description = "Partition key version for the Cosmos DB SQL container."
}

variable "partition_key_path" {
  description = "Partition key path of the Gremlin graph."
  type        = string
  default     = "/Example"
}

variable "index_policy_settings" {
  type = object({
    indexing_automatic = bool
    indexing_mode      = string
    included_paths     = list(string)
    excluded_paths     = list(string)
  })
  default = {
    indexing_automatic = true
    indexing_mode      = "consistent"
    included_paths     = ["/*"]
    excluded_paths     = ["/\"_etag\"/?"]
  }
  description = "Indexing policy settings for the database"
}

variable "conflict_resolution_mode" {
  type        = string
  default     = "LastWriterWins"
  description = "Conflict resolution mode for Cosmos DB"
}

variable "conflict_resolution_path" {
  type        = string
  default     = "/_ts"
  description = "Path to resolve conflicts for LastWriterWins mode"
}

variable "conflict_resolution_procedure" {
  type        = string
  default     = ""
  description = "Procedure to resolve conflicts for Custom mode"
}

variable "sql_indexing_policy_settings" {
  type = object({
    sql_indexing_mode = string
    sql_included_path = string
    sql_excluded_path = string
  })
  default = {
    sql_indexing_mode = "consistent"
    sql_included_path = "/*"
    sql_excluded_path = "/excluded/*"
  }
  description = "Indexing policy settings for Cosmos DB"
}

variable "cassandra_schema_settings" {
  type = object({
    column = list(object({
      column_key_name = string
      column_key_type = string
    }))
    partition_key = list(object({
      partition_key_name = string
    }))
    cluster_key = optional(list(object({
      cluster_key_name     = string
      cluster_key_order_by = string
    })), [])
  })

  default = {
    column = [
      { column_key_name = "loadid", column_key_type = "uuid" },
      { column_key_name = "machine", column_key_type = "uuid" },
      { column_key_name = "mtime", column_key_type = "int" }
    ]
    partition_key = [
      { partition_key_name = "loadid" }
    ]
    cluster_key = []
  }

  description = "Schema settings for the Cassandra table."
}

variable "mongo_server_version" {
  type        = string
  default     = "4.2"
  description = "MongoDB server version (3.2, 3.6, 4.0, 4.2, 5.0, 6.0)"
}

variable "backup_tier" {
  type        = string
  default     = "Continuous7Days"
  description = "Backup tier for Continuous mode: Continuous7Days or Continuous30Days"
  validation {
    condition     = contains(["Continuous7Days", "Continuous30Days"], var.backup_tier)
    error_message = "Backup tier must be Continuous7Days or Continuous30Days."
  }
}

variable "virtual_network_rule" {
  type = list(object({
    id                                   = string
    ignore_missing_vnet_service_endpoint = bool
  }))
  default     = []
  description = "List of virtual network rules for Cosmos DB"
}

variable "enable_cors" {
  type        = bool
  default     = false
  description = "Enable CORS configuration"
}

variable "allowed_methods" {
  type        = list(string)
  default     = ["GET", "HEAD", "POST", "PUT", "DELETE", "PATCH"]
  description = "List of allowed HTTP methods for CORS"
}

##-----------------------------------------------------------------------------
## Private Endpoint Variables
##-----------------------------------------------------------------------------

variable "enable_private_endpoint_pgsql" {
  type        = bool
  default     = false
  description = "Flag to enable creation of private endpoint"
}

variable "private_endpoint_subnet_id" {
  type        = string
  default     = null
  description = "The subnet ID to create the private endpoint in."
}

variable "private_dns_zone_ids" {
  type        = string
  default     = null
  description = "List of private DNS zone IDs to link with the private endpoint."
}

##-----------------------------------------------------------------------------
## Role Assignment Variables
##-----------------------------------------------------------------------------
variable "enable_role" {
  type        = bool
  default     = false
  description = "Flag to enable role assignment"
}

variable "mongodb_databases" {
  type = list(object({
    name           = string
    throughput     = optional(number, null)
    max_throughput = optional(number, null)
    collections = optional(list(object({
      name                   = string
      shard_key              = optional(string, "_id")
      throughput             = optional(number, null)
      max_throughput         = optional(number, null)
      default_ttl_seconds    = optional(number, null)
      analytical_storage_ttl = optional(number, null)
      indexes = optional(list(object({
        keys   = list(string)
        unique = optional(bool, false)
      })), [])
    })), [])
  }))
  default     = []
  description = "A list of Cosmos DB MongoDB databases and their collections"
}

##-----------------------------------------------------------------------------
## Role Assignment Variables
##-----------------------------------------------------------------------------
variable "enable_mongo_user" {
  type        = bool
  default     = false
  description = "Flag to enable mongo user creation"
}

##-----------------------------------------------------------------------------
## Key Vault & CMK
##-----------------------------------------------------------------------------
variable "cmk_encryption_enabled" {
  type        = bool
  default     = false
  description = "Whether to create CMK or not"
}

variable "key_vault_id" {
  description = "ID of the Key Vault that holds the customer managed key. Required when cmk_encryption_enabled is true."
  type        = string
  default     = null
}

variable "expiration_date" {
  type        = string
  default     = "2034-10-22T18:29:59Z"
  description = "Expiration UTC datetime (Y-m-d'T'H:M:S'Z')"
}

variable "key_type" {
  type        = string
  default     = "RSA"
  description = "The type of key to use. Possible values are `RSA` and `RSA-HSM`."
}

variable "key_size" {
  type        = number
  default     = 2048
  description = "The size of the key in bits. Possible values are `2048`, `3072`, and `4096` for RSA and `256` and `384` for EC."
}

variable "key_opts" {
  type        = list(string)
  default     = ["encrypt", "decrypt", "wrapKey", "unwrapKey", "sign", "verify"]
  description = "A list of key operations that the key supports. Possible values are `encrypt`, `decrypt`, `wrapKey`, `unwrapKey`, `sign`, `verify`, `get`, `list`, `create`, `update`, `import`, `delete`, `recover`, and `backup`."
}

variable "admin_objects_ids" {
  description = "IDs of the objects that can do all operations on all keys, secrets and certificates."
  type        = list(string)
  default     = []
}

variable "rotation_policy_enabled" {
  type        = bool
  default     = false
  description = "Whether or not to enable rotation policy"
}

variable "rotation_policy" {
  description = "Rotation policies for the customer managed key, used when rotation_policy_enabled is true."
  type = map(object({
    time_before_expiry   = string
    expire_after         = string
    notify_before_expiry = string
  }))
  default = null
}

variable "key_vault_rbac_auth_enabled" {
  type        = bool
  default     = true
  description = <<DESCRIPTION
Whether the Key Vault in `key_vault_id` uses Azure RBAC (`true`) or access policies (`false`). Used with `cmk_encryption_enabled`.

- `true`: the module grants its identity `Key Vault Crypto Service Encryption User` on the key, and `Key Vault Crypto Officer` on the vault to `admin_objects_ids`.
- `false`: the module creates a Key Vault access policy for its identity (key permissions Get, WrapKey, UnwrapKey). The identity running Terraform needs its own access policy to create the key. A vault that declares inline `access_policy` blocks (for example the terraform-azurerm-key-vault module with `access_policies` set) overwrites separate access policies on its next apply, so add the module's identity there too or use RBAC.
DESCRIPTION
}
##-----------------------------------------------------------------------------
## Standard interfaces (Azure module standard items 3 to 7)
##-----------------------------------------------------------------------------
variable "lock" {
  type = object({
    kind = string
    name = optional(string, null)
  })
  default     = null
  description = <<DESCRIPTION
Management lock on the Cosmos DB account. Default `null` (no lock).

- `kind` - (Required) `CanNotDelete`. `ReadOnly` is not allowed: it blocks every update and POST action, including the `listKeys` call the provider makes to read the account keys and connection strings, so every later plan fails.
- `name` - (Optional) Lock name. Defaults to `lock-<kind>`.

The lock is created after every other resource of the module.
DESCRIPTION

  validation {
    condition     = var.lock == null || try(var.lock.kind, "") == "CanNotDelete"
    error_message = "lock.kind must be CanNotDelete. A ReadOnly lock blocks the listKeys call the provider makes on every plan."
  }
}

variable "role_assignments" {
  type = map(object({
    role_definition_id_or_name             = string
    principal_id                           = string
    description                            = optional(string, null)
    skip_service_principal_aad_check       = optional(bool, false)
    condition                              = optional(string, null)
    condition_version                      = optional(string, null)
    delegated_managed_identity_resource_id = optional(string, null)
    principal_type                         = optional(string, null)
  }))
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Azure RBAC role assignments on the Cosmos DB account, keyed by any static name.

- `role_definition_id_or_name` - (Required) Role definition ID (`/providers/Microsoft.Authorization/roleDefinitions/...`) or built-in role name, e.g. `Cosmos DB Account Reader Role`.
- `principal_id` - (Required) Object ID of the user, group or service principal.
- `description` - (Optional) Description of the assignment.
- `skip_service_principal_aad_check` - (Optional) Skip the Entra ID check for a new service principal. Default `false`.
- `condition` - (Optional) ABAC condition.
- `condition_version` - (Optional) Condition version, `2.0`.
- `delegated_managed_identity_resource_id` - (Optional) Delegated managed identity resource ID (cross tenant).
- `principal_type` - (Optional) `User`, `Group` or `ServicePrincipal`.
DESCRIPTION

  validation {
    condition     = alltrue([for k, v in var.role_assignments : v.principal_type == null || contains(["User", "Group", "ServicePrincipal"], coalesce(v.principal_type, "User"))])
    error_message = "role_assignments[*].principal_type must be User, Group or ServicePrincipal."
  }

  validation {
    condition     = alltrue([for k, v in var.role_assignments : v.condition_version == null || v.condition_version == "2.0"])
    error_message = "role_assignments[*].condition_version must be 2.0."
  }
}

variable "diagnostic_settings" {
  type = map(object({
    name                                     = optional(string, null)
    log_categories                           = optional(set(string), [])
    log_groups                               = optional(set(string), ["allLogs"])
    metric_categories                        = optional(set(string), ["Requests"])
    log_analytics_destination_type           = optional(string, "Dedicated")
    workspace_resource_id                    = optional(string, null)
    storage_account_resource_id              = optional(string, null)
    event_hub_authorization_rule_resource_id = optional(string, null)
    event_hub_name                           = optional(string, null)
    marketplace_partner_resource_id          = optional(string, null)
  }))
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Diagnostic settings for the Cosmos DB account, keyed by any static name. Each needs at least one destination.

- `name` - (Optional) Setting name. Defaults to a name built from the key and the module name.
- `log_categories` - (Optional) Log categories, e.g. `DataPlaneRequests`. Default `[]`.
- `log_groups` - (Optional) Log category groups, `allLogs` or `audit`. Default `["allLogs"]`. Set `[]` when using `log_categories`.
- `metric_categories` - (Optional) Metric categories. Default `["Requests"]`.
- `log_analytics_destination_type` - (Optional) `Dedicated` (resource specific tables) or `AzureDiagnostics`. Default `Dedicated`.
- `workspace_resource_id` - (Optional) Log Analytics workspace ID.
- `storage_account_resource_id` - (Optional) Storage account ID.
- `event_hub_authorization_rule_resource_id` - (Optional) Event Hub namespace authorization rule ID.
- `event_hub_name` - (Optional) Event Hub name. Defaults to one per category when unset.
- `marketplace_partner_resource_id` - (Optional) Marketplace partner solution ID.
DESCRIPTION

  validation {
    condition = alltrue([for k, v in var.diagnostic_settings :
      v.workspace_resource_id != null || v.storage_account_resource_id != null || v.event_hub_authorization_rule_resource_id != null || v.marketplace_partner_resource_id != null
    ])
    error_message = "Each diagnostic_settings entry needs a workspace, storage account, event hub or marketplace partner destination."
  }

  validation {
    condition     = alltrue([for k, v in var.diagnostic_settings : contains(["Dedicated", "AzureDiagnostics"], v.log_analytics_destination_type)])
    error_message = "diagnostic_settings[*].log_analytics_destination_type must be Dedicated or AzureDiagnostics."
  }

  validation {
    condition     = alltrue([for k, v in var.diagnostic_settings : alltrue([for g in v.log_groups : contains(["allLogs", "audit"], g)])])
    error_message = "diagnostic_settings[*].log_groups may contain allLogs and audit only."
  }
}

variable "private_endpoints" {
  type = map(object({
    name                            = optional(string, null)
    subnet_resource_id              = string
    subresource_name                = optional(string, null)
    private_dns_zone_group_name     = optional(string, "default")
    private_dns_zone_resource_ids   = optional(set(string), [])
    private_service_connection_name = optional(string, null)
    network_interface_name          = optional(string, null)
    location                        = optional(string, null)
    resource_group_name             = optional(string, null)
    tags                            = optional(map(string), null)
  }))
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Private endpoints for the Cosmos DB account, keyed by any static name.

- `name` - (Optional) Endpoint name. Defaults to a name built from the key and the module name.
- `subnet_resource_id` - (Required) Subnet ID for the endpoint.
- `subresource_name` - (Optional) `Sql`, `MongoDB`, `Cassandra`, `Gremlin`, `Table` or `SqlDedicated`. Defaults to the account's API.
- `private_dns_zone_group_name` - (Optional) DNS zone group name. Default `default`.
- `private_dns_zone_resource_ids` - (Optional) Private DNS zone IDs, e.g. `privatelink.documents.azure.com`. Default `[]` (no zone group).
- `private_service_connection_name` - (Optional) Private service connection name.
- `network_interface_name` - (Optional) Custom NIC name.
- `location` - (Optional) Endpoint region. Defaults to `var.location`.
- `resource_group_name` - (Optional) Endpoint resource group. Defaults to `var.resource_group_name`.
- `tags` - (Optional) Tags. Defaults to the module tags.
DESCRIPTION

  validation {
    condition     = alltrue([for k, v in var.private_endpoints : v.subresource_name == null || contains(["Sql", "SqlDedicated", "MongoDB", "Cassandra", "Gremlin", "Table"], coalesce(v.subresource_name, "Sql"))])
    error_message = "private_endpoints[*].subresource_name must be Sql, SqlDedicated, MongoDB, Cassandra, Gremlin or Table."
  }

  validation {
    condition     = alltrue([for k, v in var.private_endpoints : can(regex("(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", v.subnet_resource_id))])
    error_message = "private_endpoints[*].subnet_resource_id must be a subnet resource ID."
  }
}

variable "private_endpoints_manage_dns_zone_group" {
  type        = bool
  default     = true
  nullable    = false
  description = "Whether the module manages the private DNS zone group of each endpoint in `private_endpoints`. Set `false` when Azure Policy or another tool manages the zone groups."
}

variable "managed_identities" {
  type = object({
    system_assigned            = optional(bool, false)
    user_assigned_resource_ids = optional(set(string), [])
  })
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Managed identities of the Cosmos DB account.

- `system_assigned` - (Optional) Turn on the system assigned identity. Default `false`.
- `user_assigned_resource_ids` - (Optional) User assigned identity IDs. Default `[]`.

Left at the default `{}`, the account keeps its earlier behaviour: system assigned without CMK, the module's own user assigned identity with CMK. The module's CMK identity is always added when `cmk_encryption_enabled = true`.
DESCRIPTION
}

variable "customer_managed_key" {
  type = object({
    key_vault_resource_id = string
    key_name              = string
    user_assigned_identity = optional(object({
      resource_id = string
    }), null)
  })
  default     = null
  description = <<DESCRIPTION
Customer managed key from an existing Key Vault key (standard item 8). Default `null` (no CMK from this input).

- `key_vault_resource_id` - (Required) Resource ID of the Key Vault that holds the key.
- `key_name` - (Required) Name of the key. Cosmos DB takes a versionless key, so the newest version is always used.
- `user_assigned_identity` - (Optional) Identity that reads the key. `resource_id` is attached to the account and set as its default identity. Left `null`, Azure uses the Cosmos DB first party identity.

The caller grants the identity access to the key (for example `Key Vault Crypto Service Encryption User`). Use this or `cmk_encryption_enabled` (the module creates the key and identity), not both.
DESCRIPTION

  validation {
    condition     = var.customer_managed_key == null || !var.cmk_encryption_enabled
    error_message = "Set either customer_managed_key or cmk_encryption_enabled, not both."
  }

  validation {
    condition     = var.customer_managed_key == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.KeyVault/vaults/[^/]+$", var.customer_managed_key.key_vault_resource_id))
    error_message = "customer_managed_key.key_vault_resource_id must be a Key Vault resource ID."
  }
}
