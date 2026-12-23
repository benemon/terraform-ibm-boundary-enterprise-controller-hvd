# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# API load balancer
#------------------------------------------------------------------------------
resource "ibm_is_security_group" "api_lb" {
  name           = "${var.friendly_name_prefix}-boundary-api-lb"
  vpc            = var.vpc_id
  resource_group = var.resource_group_id
  tags           = var.resource_tags
}

resource "ibm_is_security_group_rule" "api_lb_ingress_443_cidr" {
  count = length(var.cidr_allow_ingress_boundary_443)

  group     = ibm_is_security_group.api_lb.id
  direction = "inbound"
  remote    = var.cidr_allow_ingress_boundary_443[count.index]

  tcp {
    port_min = 443
    port_max = 443
  }
}

resource "ibm_is_security_group_rule" "api_lb_ingress_443_sg" {
  count = length(var.sg_allow_ingress_boundary_443)

  group     = ibm_is_security_group.api_lb.id
  direction = "inbound"
  remote    = var.sg_allow_ingress_boundary_443[count.index]

  tcp {
    port_min = 443
    port_max = 443
  }
}

resource "ibm_is_security_group_rule" "api_lb_egress_controllers" {
  for_each = toset(["9200", "9203"])

  group     = ibm_is_security_group.api_lb.id
  direction = "outbound"
  remote    = ibm_is_security_group.controller.id

  tcp {
    port_min = tonumber(each.value)
    port_max = tonumber(each.value)
  }
}

#------------------------------------------------------------------------------
# Controllers
#------------------------------------------------------------------------------
resource "ibm_is_security_group" "controller" {
  name           = "${var.friendly_name_prefix}-boundary-controller"
  vpc            = var.vpc_id
  resource_group = var.resource_group_id
  tags           = var.resource_tags
}

# API (9200) and health (9203), from the load balancer only.
resource "ibm_is_security_group_rule" "controller_ingress_api_lb" {
  for_each = toset(["9200", "9203"])

  group     = ibm_is_security_group.controller.id
  direction = "inbound"
  remote    = ibm_is_security_group.api_lb.id

  tcp {
    port_min = tonumber(each.value)
    port_max = tonumber(each.value)
  }
}

resource "ibm_is_security_group_rule" "controller_ingress_9201_cidr" {
  count = length(var.cidr_allow_ingress_boundary_9201)

  group     = ibm_is_security_group.controller.id
  direction = "inbound"
  remote    = var.cidr_allow_ingress_boundary_9201[count.index]

  tcp {
    port_min = 9201
    port_max = 9201
  }
}

resource "ibm_is_security_group_rule" "controller_ingress_9201_sg" {
  count = length(var.sg_allow_ingress_boundary_9201)

  group     = ibm_is_security_group.controller.id
  direction = "inbound"
  remote    = var.sg_allow_ingress_boundary_9201[count.index]

  tcp {
    port_min = 9201
    port_max = 9201
  }
}

resource "ibm_is_security_group_rule" "controller_ingress_ssh_cidr" {
  count = length(var.cidr_allow_ingress_vm_ssh)

  group     = ibm_is_security_group.controller.id
  direction = "inbound"
  remote    = var.cidr_allow_ingress_vm_ssh[count.index]

  tcp {
    port_min = 22
    port_max = 22
  }
}

resource "ibm_is_security_group_rule" "controller_ingress_ssh_sg" {
  count = length(var.sg_allow_ingress_vm_ssh)

  group     = ibm_is_security_group.controller.id
  direction = "inbound"
  remote    = var.sg_allow_ingress_vm_ssh[count.index]

  tcp {
    port_min = 22
    port_max = 22
  }
}

resource "ibm_is_security_group_rule" "controller_egress_all" {
  group     = ibm_is_security_group.controller.id
  direction = "outbound"
  remote    = "0.0.0.0/0"
}
