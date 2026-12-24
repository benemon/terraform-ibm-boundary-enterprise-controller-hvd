# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# API load balancer
#------------------------------------------------------------------------------
locals {
  api_lb_security_group_id = var.api_lb_security_group_id != null ? var.api_lb_security_group_id : ibm_is_security_group.api_lb[0].id
}

# Created only when no group is given.
resource "ibm_is_security_group" "api_lb" {
  count = var.api_lb_security_group_id == null ? 1 : 0

  name           = "${var.friendly_name_prefix}-boundary-api-lb"
  vpc            = var.vpc_id
  resource_group = var.resource_group_id
  tags           = var.resource_tags
}

# The address ranges of the Cloud Internet Services edge, which change: IBM publishes them.
data "ibm_cis_ip_addresses" "edge" {
  count = var.boundary_public_dns_record_proxied ? 1 : 0
}

# A proxied record sends clients to the edge, and the edge to the load balancer.
resource "ibm_is_security_group_rule" "api_lb_ingress_443_edge" {
  for_each = toset(var.boundary_public_dns_record_proxied ? data.ibm_cis_ip_addresses.edge[0].ipv4_cidrs : [])

  group     = local.api_lb_security_group_id
  direction = "inbound"
  remote    = each.value

  tcp {
    port_min = 443
    port_max = 443
  }
}

resource "ibm_is_security_group_rule" "api_lb_ingress_443_cidr" {
  count = length(var.cidr_allow_ingress_boundary_443)

  group     = local.api_lb_security_group_id
  direction = "inbound"
  remote    = var.cidr_allow_ingress_boundary_443[count.index]

  tcp {
    port_min = 443
    port_max = 443
  }
}

resource "ibm_is_security_group_rule" "api_lb_ingress_443_sg" {
  count = length(var.sg_allow_ingress_boundary_443)

  group     = local.api_lb_security_group_id
  direction = "inbound"
  remote    = var.sg_allow_ingress_boundary_443[count.index]

  tcp {
    port_min = 443
    port_max = 443
  }
}

resource "ibm_is_security_group_rule" "api_lb_egress_controllers" {
  for_each = toset(["9200", "9203"])

  group     = local.api_lb_security_group_id
  direction = "outbound"
  remote    = local.controller_security_group_id

  tcp {
    port_min = tonumber(each.value)
    port_max = tonumber(each.value)
  }
}

#------------------------------------------------------------------------------
# Controllers
#------------------------------------------------------------------------------
locals {
  controller_security_group_id = var.controller_security_group_id != null ? var.controller_security_group_id : ibm_is_security_group.controller[0].id
}

# Created only when no group is given.
resource "ibm_is_security_group" "controller" {
  count = var.controller_security_group_id == null ? 1 : 0

  name           = "${var.friendly_name_prefix}-boundary-controller"
  vpc            = var.vpc_id
  resource_group = var.resource_group_id
  tags           = var.resource_tags
}

# API (9200) and health (9203), from the load balancer only.
resource "ibm_is_security_group_rule" "controller_ingress_api_lb" {
  for_each = toset(["9200", "9203"])

  group     = local.controller_security_group_id
  direction = "inbound"
  remote    = local.api_lb_security_group_id

  tcp {
    port_min = tonumber(each.value)
    port_max = tonumber(each.value)
  }
}

resource "ibm_is_security_group_rule" "controller_ingress_9201_cidr" {
  count = length(var.cidr_allow_ingress_boundary_9201)

  group     = local.controller_security_group_id
  direction = "inbound"
  remote    = var.cidr_allow_ingress_boundary_9201[count.index]

  tcp {
    port_min = 9201
    port_max = 9201
  }
}

resource "ibm_is_security_group_rule" "controller_ingress_9201_sg" {
  count = length(var.sg_allow_ingress_boundary_9201)

  group     = local.controller_security_group_id
  direction = "inbound"
  remote    = var.sg_allow_ingress_boundary_9201[count.index]

  tcp {
    port_min = 9201
    port_max = 9201
  }
}

resource "ibm_is_security_group_rule" "controller_ingress_ssh_cidr" {
  count = length(var.cidr_allow_ingress_vm_ssh)

  group     = local.controller_security_group_id
  direction = "inbound"
  remote    = var.cidr_allow_ingress_vm_ssh[count.index]

  tcp {
    port_min = 22
    port_max = 22
  }
}

resource "ibm_is_security_group_rule" "controller_ingress_ssh_sg" {
  count = length(var.sg_allow_ingress_vm_ssh)

  group     = local.controller_security_group_id
  direction = "inbound"
  remote    = var.sg_allow_ingress_vm_ssh[count.index]

  tcp {
    port_min = 22
    port_max = 22
  }
}

resource "ibm_is_security_group_rule" "controller_egress_all" {
  group     = local.controller_security_group_id
  direction = "outbound"
  remote    = "0.0.0.0/0"
}
