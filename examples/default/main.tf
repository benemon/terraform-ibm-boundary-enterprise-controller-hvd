# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

terraform {
  required_version = ">= 1.9"

  required_providers {
    ibm = {
      source  = "IBM-Cloud/ibm"
      version = ">= 2.12.0"
    }
  }
}

provider "ibm" {
  region = var.region
}

module "boundary" {
  source = "../.."

  #------------------------------------------------------------------------------
  # Common
  #------------------------------------------------------------------------------
  friendly_name_prefix = var.friendly_name_prefix
  resource_group_id    = var.resource_group_id
  resource_tags        = var.resource_tags

  #------------------------------------------------------------------------------
  # Prereqs
  #------------------------------------------------------------------------------
  sm_boundary_license_crn                = var.sm_boundary_license_crn
  sm_boundary_tls_crn                    = var.sm_boundary_tls_crn
  sm_boundary_database_password_crn      = var.sm_boundary_database_password_crn
  sm_boundary_database_user_password_crn = var.sm_boundary_database_user_password_crn
  sm_boundary_secret_group_id            = var.sm_boundary_secret_group_id
  additional_package_names               = var.additional_package_names

  #------------------------------------------------------------------------------
  # Boundary configuration settings
  #------------------------------------------------------------------------------
  boundary_fqdn                    = var.boundary_fqdn
  boundary_version                 = var.boundary_version
  boundary_auth_token_time_to_live = var.boundary_auth_token_time_to_live
  enable_session_recording         = var.enable_session_recording
  cos_instance_crn                 = var.cos_instance_crn

  #------------------------------------------------------------------------------
  # Networking
  #------------------------------------------------------------------------------
  vpc_id                           = var.vpc_id
  controller_subnet_ids            = var.controller_subnet_ids
  api_lb_subnet_ids                = var.api_lb_subnet_ids
  api_lb_is_internal               = var.api_lb_is_internal
  cidr_allow_ingress_boundary_443  = var.cidr_allow_ingress_boundary_443
  sg_allow_ingress_boundary_443    = var.sg_allow_ingress_boundary_443
  cidr_allow_ingress_boundary_9201 = var.cidr_allow_ingress_boundary_9201
  sg_allow_ingress_boundary_9201   = var.sg_allow_ingress_boundary_9201
  cidr_allow_ingress_vm_ssh        = var.cidr_allow_ingress_vm_ssh
  sg_allow_ingress_vm_ssh          = var.sg_allow_ingress_vm_ssh

  #------------------------------------------------------------------------------
  # DNS
  #------------------------------------------------------------------------------
  create_boundary_dns_record         = var.create_boundary_dns_record
  dns_services_instance_guid         = var.dns_services_instance_guid
  dns_zone_id                        = var.dns_zone_id
  create_boundary_public_dns_record  = var.create_boundary_public_dns_record
  cis_instance_crn                   = var.cis_instance_crn
  cis_domain_id                      = var.cis_domain_id
  boundary_public_dns_record_proxied = var.boundary_public_dns_record_proxied

  #------------------------------------------------------------------------------
  # Compute
  #------------------------------------------------------------------------------
  instance_count               = var.instance_count
  vm_os_distro                 = var.vm_os_distro
  vm_image_id                  = var.vm_image_id
  vm_profile                   = var.vm_profile
  vm_boot_disk_configuration   = var.vm_boot_disk_configuration
  vm_ssh_key_ids               = var.vm_ssh_key_ids
  vm_volume_encryption_key_crn = var.vm_volume_encryption_key_crn
  custom_install_template      = var.custom_install_template

  #------------------------------------------------------------------------------
  # Databases for PostgreSQL
  #------------------------------------------------------------------------------
  boundary_database_version = var.boundary_database_version
  boundary_database_user    = var.boundary_database_user
  database_plan             = var.database_plan
  database_host_flavor      = var.database_host_flavor
  database_kms_key_crn      = var.database_kms_key_crn

  #------------------------------------------------------------------------------
  # Key Protect
  #------------------------------------------------------------------------------
  key_protect_instance_guid = var.key_protect_instance_guid
  kms_key_force_delete      = var.kms_key_force_delete

  #------------------------------------------------------------------------------
  # Logs
  #------------------------------------------------------------------------------
  cloud_logs_instance_crn            = var.cloud_logs_instance_crn
  cloud_logs_agent_version           = var.cloud_logs_agent_version
  controller_security_group_id       = var.controller_security_group_id
  api_lb_security_group_id           = var.api_lb_security_group_id
  sm_boundary_worker_secret_group_id = var.sm_boundary_worker_secret_group_id
}
