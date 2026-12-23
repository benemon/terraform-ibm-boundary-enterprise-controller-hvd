# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

# The service's rules for a password: 15 to 32 characters, not beginning with a special character, with an
# upper case letter and a number.
resource "random_password" "database_user" {
  length      = 32
  special     = false
  min_upper   = 2
  min_lower   = 2
  min_numeric = 2
}

resource "ibm_sm_arbitrary_secret" "database_user_password" {
  instance_id     = local.sm_instance_guid
  region          = local.sm_region
  secret_group_id = var.sm_boundary_secret_group_id
  name            = "${var.friendly_name_prefix}-boundary-database-user-password"
  description     = "Password of the database user the Boundary controllers connect as."
  payload         = random_password.database_user.result
}

resource "ibm_database" "boundary" {
  name              = "${var.friendly_name_prefix}-boundary-postgresql"
  service           = "databases-for-postgresql"
  plan              = var.database_plan
  location          = local.region
  version           = var.boundary_database_version
  resource_group_id = var.resource_group_id
  service_endpoints = "private"
  adminpassword     = data.ibm_sm_arbitrary_secret.database_admin_password.payload

  group {
    group_id = "member"

    host_flavor {
      id = var.database_host_flavor
    }
  }

  users {
    name     = var.boundary_database_user
    password = random_password.database_user.result
  }

  # The private endpoint answers any IBM Cloud account on the private network. The allow-list admits this
  # VPC's service endpoint source addresses only. The service refuses two entries with one description.
  dynamic "allowlist" {
    for_each = data.ibm_is_vpc.this.cse_source_addresses

    content {
      address     = "${allowlist.value.address}/32"
      description = "${var.friendly_name_prefix} VPC ${allowlist.value.zone_name}"
    }
  }

  tags = var.resource_tags

  timeouts {
    create = "90m"
    update = "60m"
  }
}
