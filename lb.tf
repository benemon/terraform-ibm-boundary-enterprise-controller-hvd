# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

resource "ibm_is_lb" "api" {
  name            = "${var.friendly_name_prefix}-boundary-api"
  type            = var.api_lb_is_internal ? "private" : "public"
  subnets         = var.api_lb_subnet_ids
  security_groups = [ibm_is_security_group.api_lb.id]
  resource_group  = var.resource_group_id
  tags            = var.resource_tags
}

resource "ibm_is_lb_pool" "api" {
  lb        = ibm_is_lb.api.id
  name      = "${var.friendly_name_prefix}-boundary-api"
  protocol  = "tcp"
  algorithm = "round_robin"
  # The controllers read the client's address from the PROXY header.
  proxy_protocol = "v2"

  health_delay        = 5
  health_retries      = 2
  health_timeout      = 3
  health_type         = "https"
  health_monitor_url  = "/health"
  health_monitor_port = 9203
}

resource "ibm_is_lb_listener" "api" {
  lb           = ibm_is_lb.api.id
  port         = 443
  protocol     = "tcp"
  default_pool = ibm_is_lb_pool.api.pool_id
}

resource "ibm_is_lb_pool_member" "api" {
  count = var.instance_count

  lb             = ibm_is_lb.api.id
  pool           = ibm_is_lb_pool.api.pool_id
  port           = 9200
  target_address = ibm_is_subnet_reserved_ip.controller[count.index].address

  # IBM Cloud applies load balancer changes one at a time.
  timeouts {
    create = "60m"
    delete = "60m"
  }
}
