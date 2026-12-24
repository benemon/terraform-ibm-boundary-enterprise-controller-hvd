# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

locals {
  user_data_template = var.custom_install_template != null ? "${path.cwd}/templates/${var.custom_install_template}" : "${path.module}/templates/boundary_custom_data.sh.tpl"

  user_data_args = {
    friendly_name_prefix     = var.friendly_name_prefix
    boundary_version         = var.boundary_version
    auth_token_time_to_live  = var.boundary_auth_token_time_to_live == null ? "" : var.boundary_auth_token_time_to_live
    additional_package_names = join(" ", var.additional_package_names)

    node_api_key     = ibm_iam_service_api_key.node.apikey
    sm_region        = local.sm_region
    sm_instance_guid = local.sm_instance_guid
    sm_secret_ids    = local.sm_secret_ids

    db_ca_base64 = data.ibm_database_connection.boundary.postgres[0].certificate[0].certificate_base64
    db_host      = data.ibm_database_connection.boundary.postgres[0].hosts[0].hostname
    db_port      = data.ibm_database_connection.boundary.postgres[0].hosts[0].port
    db_name      = data.ibm_database_connection.boundary.postgres[0].database
    db_user      = var.boundary_database_user

    kms_instance_id = var.key_protect_instance_guid
    kms_endpoint    = local.key_protect_endpoint
    kms_keys        = { for purpose in local.kms_purposes : purpose => ibm_kms_key.boundary[purpose].key_id }

    api_lb_cidrs = data.ibm_is_subnet.api_lb[*].ipv4_cidr_block

    cloud_logs_ingress_host  = local.cloud_logs_ingress_host
    cloud_logs_agent_version = var.cloud_logs_agent_version
  }
}

locals {
  # Workers are told this address, so each controller advertises its own.
  user_data_rendered = [
    for address in ibm_is_subnet_reserved_ip.controller[*].address :
    templatefile(local.user_data_template, merge(local.user_data_args, { cluster_addr = address }))
  ]
}

resource "ibm_is_subnet_reserved_ip" "controller" {
  count = var.instance_count

  subnet = var.controller_subnet_ids[count.index % length(var.controller_subnet_ids)]
  name   = "${var.friendly_name_prefix}-boundary-controller-${count.index}"
}

resource "ibm_is_instance" "controller" {
  count = var.instance_count

  name           = "${var.friendly_name_prefix}-boundary-controller-${count.index}"
  image          = local.vm_image_id
  profile        = var.vm_profile
  vpc            = var.vpc_id
  zone           = data.ibm_is_subnet.controller[count.index % length(var.controller_subnet_ids)].zone
  keys           = var.vm_ssh_key_ids
  resource_group = var.resource_group_id
  tags           = var.resource_tags

  user_data = local.user_data_rendered[count.index]

  boot_volume {
    encryption = var.vm_volume_encryption_key_crn
    profile    = var.vm_boot_disk_configuration.volume_profile
    size       = var.vm_boot_disk_configuration.volume_size
  }

  primary_network_interface {
    subnet          = var.controller_subnet_ids[count.index % length(var.controller_subnet_ids)]
    security_groups = [local.controller_security_group_id]

    primary_ip {
      reserved_ip = ibm_is_subnet_reserved_ip.controller[count.index].reserved_ip
    }
  }

  # A change to the database re-reads its connection data, and a new stock image is published for every
  # controller at once, so either would replace the whole control plane in one apply. A controller takes a
  # new startup script and a new image when it is replaced.
  lifecycle {
    ignore_changes = [user_data, image]
  }

  depends_on = [
    ibm_iam_service_policy.kms,
    ibm_sm_arbitrary_secret.kms_api_key,
    ibm_is_security_group_rule.controller_egress_all,
  ]
}
