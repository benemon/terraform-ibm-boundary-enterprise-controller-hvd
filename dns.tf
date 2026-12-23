# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

resource "ibm_dns_resource_record" "boundary" {
  count = var.create_boundary_dns_record ? 1 : 0

  instance_id = var.dns_services_instance_guid
  zone_id     = var.dns_zone_id
  type        = "CNAME"
  name        = var.boundary_fqdn
  rdata       = ibm_is_lb.api.hostname
  ttl         = 60
}

resource "ibm_cis_dns_record" "boundary" {
  count = var.create_boundary_public_dns_record ? 1 : 0

  cis_id    = var.cis_instance_crn
  domain_id = var.cis_domain_id
  type      = "CNAME"
  name      = var.boundary_fqdn
  content   = ibm_is_lb.api.hostname
  # A proxied record takes the automatic TTL.
  ttl     = var.boundary_public_dns_record_proxied ? 1 : 60
  proxied = var.boundary_public_dns_record_proxied
}
