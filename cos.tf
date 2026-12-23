# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Session recording
#------------------------------------------------------------------------------
locals {
  cos_instance_guid = var.enable_session_recording ? split(":", var.cos_instance_crn)[7] : null
}

resource "ibm_cos_bucket" "session_recording" {
  count = var.enable_session_recording ? 1 : 0

  bucket_name          = "${var.friendly_name_prefix}-boundary-recordings-${substr(local.cos_instance_guid, 0, 8)}"
  resource_instance_id = var.cos_instance_crn
  region_location      = local.region
  storage_class        = "standard"
}

resource "ibm_iam_service_id" "session_recording" {
  count = var.enable_session_recording ? 1 : 0

  name        = "${var.friendly_name_prefix}-boundary-recordings"
  description = "Identity Boundary workers use to write session recordings to the recording bucket"
  tags        = var.resource_tags
}

resource "ibm_iam_service_policy" "session_recording" {
  count = var.enable_session_recording ? 1 : 0

  iam_id = ibm_iam_service_id.session_recording[0].iam_id
  roles  = ["Writer"]

  resources {
    service              = "cloud-object-storage"
    resource_instance_id = local.cos_instance_guid
    resource_type        = "bucket"
    resource             = ibm_cos_bucket.session_recording[0].bucket_name
  }
}

resource "ibm_resource_key" "session_recording" {
  count = var.enable_session_recording ? 1 : 0

  name                 = "${var.friendly_name_prefix}-boundary-recordings"
  resource_instance_id = var.cos_instance_crn
  # Any other role is granted on the whole instance; access comes from the bucket policy alone.
  role = "NONE"

  parameters = {
    HMAC          = true
    serviceid_crn = ibm_iam_service_id.session_recording[0].crn
  }
}

resource "ibm_sm_arbitrary_secret" "session_recording_hmac_key" {
  count = var.enable_session_recording ? 1 : 0

  instance_id     = local.sm_instance_guid
  region          = local.sm_region
  secret_group_id = ibm_sm_secret_group.bootstrap.secret_group_id
  name            = "${var.friendly_name_prefix}-boundary-recordings-hmac-key"
  description     = "HMAC access key ID and secret access key for Boundary session recordings, as JSON."
  payload = jsonencode({
    access_key_id     = ibm_resource_key.session_recording[0].credentials["cos_hmac_keys.access_key_id"]
    secret_access_key = ibm_resource_key.session_recording[0].credentials["cos_hmac_keys.secret_access_key"]
  })
}
