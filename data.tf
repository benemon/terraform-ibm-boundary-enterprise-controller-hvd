# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

data "ibm_is_vpc" "this" {
  identifier = var.vpc_id
}

data "ibm_is_subnet" "controller" {
  count = length(var.controller_subnet_ids)

  identifier = var.controller_subnet_ids[count.index]
}

locals {
  # eu-gb-1 is a zone of the region eu-gb.
  region = regex("^(.+)-[0-9]+$", data.ibm_is_subnet.controller[0].zone)[0]
}

data "ibm_is_subnet" "api_lb" {
  count = length(var.api_lb_subnet_ids)

  identifier = var.api_lb_subnet_ids[count.index]
}

data "ibm_is_images" "stock" {
  count = var.vm_image_id == null ? 1 : 0

  visibility = "public"
  status     = "available"
}

locals {
  # The base images of each distribution, e.g. red-10-amd64 and ubuntu-26-04-amd64, not the SAP or AI variants.
  vm_image_os_pattern = var.vm_os_distro == "rhel" ? "^red-[0-9]+-amd64$" : "^ubuntu-[0-9]+-[0-9]+-amd64$"

  # Stock image names end in version and build numbers, e.g. ibm-redhat-10-2-minimal-amd64-4. The numbers are
  # zero-padded so that the newest image of the newest release sorts last.
  stock_images = var.vm_image_id == null ? {
    for image in data.ibm_is_images.stock[0].images :
    join("-", [for number in regexall("[0-9]+", image.name) : format("%05d", tonumber(number))]) => image.id
    if can(regex(local.vm_image_os_pattern, image.os))
  } : {}
  vm_image_id = var.vm_image_id != null ? var.vm_image_id : local.stock_images[reverse(sort(keys(local.stock_images)))[0]]
}

data "ibm_resource_instance" "key_protect" {
  identifier = var.key_protect_instance_guid
}

locals {
  # A Key Protect Dedicated instance has its own endpoint; a standard instance uses the region's.
  key_protect_endpoint = lookup(data.ibm_resource_instance.key_protect.extensions, "endpoints.private", "https://private.${data.ibm_resource_instance.key_protect.location}.kms.cloud.ibm.com")
}

data "ibm_sm_arbitrary_secret" "database_admin_password" {
  region      = local.sm_region
  instance_id = local.sm_instance_guid
  secret_id   = local.sm_secret_ids.database_admin_password
}

data "ibm_sm_arbitrary_secret" "database_user_password" {
  region      = local.sm_region
  instance_id = local.sm_instance_guid
  secret_id   = local.sm_secret_ids.database_user_password
}

data "ibm_database_connection" "boundary" {
  deployment_id = ibm_database.boundary.id
  endpoint_type = "private"
  user_id       = "admin"
  user_type     = "database"
}
