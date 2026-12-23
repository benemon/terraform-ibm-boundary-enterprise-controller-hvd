# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

# The database checks a user's password when it is planned, so the password cannot be generated in the apply
# that creates the database. It is read from Secrets Manager, where it exists already.
resource "ibm_database" "boundary" {
  name              = "${var.friendly_name_prefix}-boundary-postgresql"
  service           = "databases-for-postgresql"
  plan              = var.database_plan
  location          = local.region
  version           = var.boundary_database_version
  resource_group_id = var.resource_group_id
  service_endpoints = "private"

  key_protect_key = var.database_kms_key_crn
  adminpassword   = data.ibm_sm_arbitrary_secret.database_admin_password.payload

  group {
    group_id = "member"

    host_flavor {
      id = var.database_host_flavor
    }
  }

  users {
    name     = var.boundary_database_user
    password = data.ibm_sm_arbitrary_secret.database_user_password.payload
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
