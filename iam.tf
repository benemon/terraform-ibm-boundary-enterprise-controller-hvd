# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Controller node identity
#------------------------------------------------------------------------------
resource "ibm_iam_service_id" "node" {
  name        = "${var.friendly_name_prefix}-boundary-controller-node"
  description = "Identity the Boundary controllers use to read their secrets and send their logs"
  tags        = var.resource_tags
}

resource "ibm_iam_service_policy" "node_secrets" {
  iam_id = ibm_iam_service_id.node.iam_id
  roles  = ["SecretsReader"]

  resources {
    service              = "secrets-manager"
    resource_instance_id = local.sm_instance_guid
    resource_type        = "secret-group"
    resource             = var.sm_boundary_secret_group_id
  }
}

resource "ibm_iam_service_policy" "node_logs" {
  iam_id = ibm_iam_service_id.node.iam_id
  roles  = ["Sender"]

  resources {
    service              = "logs"
    resource_instance_id = local.cloud_logs_instance_guid
  }
}

resource "ibm_iam_service_api_key" "node" {
  name           = "${var.friendly_name_prefix}-boundary-controller-node"
  iam_service_id = ibm_iam_service_id.node.iam_id

  depends_on = [ibm_iam_service_policy.node_secrets, ibm_iam_service_policy.node_logs]
}

#------------------------------------------------------------------------------
# Key service identities: the keys each may use
#------------------------------------------------------------------------------
locals {
  kms_identities = {
    controller = local.kms_purposes
    worker     = ["worker-auth"]
    recovery   = ["recovery"]
  }
  kms_grants = merge([
    for identity, purposes in local.kms_identities : {
      for purpose in purposes : "${identity}-${purpose}" => { identity = identity, purpose = purpose }
    }
  ]...)

  # Where each identity's API key is kept: only the reader of that group can use those keys.
  kms_api_key_secret_group = {
    controller = var.sm_boundary_secret_group_id
    worker     = local.worker_secret_group_id
    recovery   = ibm_sm_secret_group.bootstrap.secret_group_id
  }
}

resource "ibm_iam_service_id" "kms" {
  for_each = local.kms_identities

  name        = "${var.friendly_name_prefix}-boundary-kms-${each.key}"
  description = "Identity Boundary uses for the ${join(", ", each.value)} key"
  tags        = var.resource_tags
}

resource "ibm_iam_service_policy" "kms" {
  for_each = local.kms_grants

  iam_id = ibm_iam_service_id.kms[each.value.identity].iam_id
  roles  = ["Reader"]

  resources {
    service              = "kms"
    resource_instance_id = var.key_protect_instance_guid
    resource_type        = "key"
    resource             = ibm_kms_key.boundary[each.value.purpose].key_id
  }
}

resource "ibm_iam_service_api_key" "kms" {
  for_each = local.kms_identities

  name           = "${var.friendly_name_prefix}-boundary-kms-${each.key}"
  iam_service_id = ibm_iam_service_id.kms[each.key].iam_id

  depends_on = [ibm_iam_service_policy.kms]
}

#------------------------------------------------------------------------------
# Secret groups and secrets
#------------------------------------------------------------------------------
locals {
  worker_secret_group_id = var.sm_boundary_worker_secret_group_id != null ? var.sm_boundary_worker_secret_group_id : ibm_sm_secret_group.worker[0].secret_group_id
}

# Created only when no group is given.
resource "ibm_sm_secret_group" "worker" {
  count = var.sm_boundary_worker_secret_group_id == null ? 1 : 0

  instance_id = local.sm_instance_guid
  region      = local.sm_region
  name        = "${var.friendly_name_prefix}-boundary-worker"
  description = "Boundary worker secrets."
}

data "ibm_sm_secret_group" "worker" {
  instance_id     = local.sm_instance_guid
  region          = local.sm_region
  secret_group_id = local.worker_secret_group_id
}

# What a worker needs to join the controllers. The worker module finds it by this name in the group it is
# given, so nothing else has to be handed from this module to that one.
resource "ibm_sm_arbitrary_secret" "worker_config" {
  instance_id     = local.sm_instance_guid
  region          = local.sm_region
  secret_group_id = local.worker_secret_group_id
  name            = "${data.ibm_sm_secret_group.worker.name}-config"
  description     = "Controller addresses and worker-auth key references for Boundary workers, as JSON. Holds no credential."
  payload = jsonencode({
    controller_cluster_addresses   = ibm_is_subnet_reserved_ip.controller[*].address
    key_protect_instance_guid      = var.key_protect_instance_guid
    key_protect_endpoint           = local.key_protect_endpoint
    key_protect_worker_auth_key_id = ibm_kms_key.boundary["worker-auth"].key_id
    kms_api_key_secret_id          = ibm_sm_arbitrary_secret.kms_api_key["worker"].secret_id
  })
}

resource "ibm_sm_secret_group" "bootstrap" {
  instance_id = local.sm_instance_guid
  region      = local.sm_region
  name        = "${var.friendly_name_prefix}-boundary-bootstrap"
  description = "Secrets for configuring Boundary after the controllers are deployed."
}

resource "ibm_sm_arbitrary_secret" "kms_api_key" {
  for_each = local.kms_identities

  instance_id     = local.sm_instance_guid
  region          = local.sm_region
  secret_group_id = local.kms_api_key_secret_group[each.key]
  name            = "${var.friendly_name_prefix}-boundary-kms-api-key-${each.key}"
  description     = "API key that can use the Boundary ${join(", ", each.value)} key."
  payload         = ibm_iam_service_api_key.kms[each.key].apikey
}
