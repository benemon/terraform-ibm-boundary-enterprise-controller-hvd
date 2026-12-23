# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

locals {
  kms_purposes = concat(["root", "recovery", "worker-auth"], var.enable_session_recording ? ["bsr"] : [])
}

resource "ibm_kms_key" "boundary" {
  for_each = toset(local.kms_purposes)

  instance_id  = var.key_protect_instance_guid
  key_name     = "${var.friendly_name_prefix}-boundary-${each.value}"
  standard_key = false
  force_delete = var.kms_key_force_delete
}
