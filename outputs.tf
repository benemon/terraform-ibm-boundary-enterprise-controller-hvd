# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

output "boundary_url" {
  description = "URL of the Boundary API, based on `boundary_fqdn`."
  value       = "https://${var.boundary_fqdn}"
}

output "controller_cluster_addresses" {
  description = "Addresses of the controllers for workers to connect to on port 9201."
  value       = ibm_is_subnet_reserved_ip.controller[*].address
}

output "controller_security_group_id" {
  description = "ID of the controllers' security group."
  value       = ibm_is_security_group.controller.id
}

output "key_protect_endpoint" {
  description = "Private endpoint of the Key Protect instance holding the Boundary keys."
  value       = local.key_protect_endpoint
}

output "key_protect_worker_auth_key_id" {
  description = "ID of the Key Protect key workers authenticate to the controllers with."
  value       = ibm_kms_key.boundary["worker-auth"].key_id
}

output "key_protect_recovery_key_id" {
  description = "ID of the Key Protect recovery key, for configuring Boundary after the controllers are deployed."
  value       = ibm_kms_key.boundary["recovery"].key_id
}

output "sm_worker_secret_group_id" {
  description = "ID of the Secrets Manager secret group holding the workers' secrets."
  value       = ibm_sm_secret_group.worker.secret_group_id
}

output "sm_worker_kms_api_key_crn" {
  description = "CRN of the Secrets Manager secret holding the API key that can use the worker-auth key."
  value       = ibm_sm_arbitrary_secret.kms_api_key["worker"].crn
}

output "sm_bootstrap_secret_group_id" {
  description = "ID of the Secrets Manager secret group holding the secrets for configuring Boundary after the controllers are deployed."
  value       = ibm_sm_secret_group.bootstrap.secret_group_id
}

output "sm_recovery_kms_api_key_crn" {
  description = "CRN of the Secrets Manager secret holding the API key that can use the recovery key."
  value       = ibm_sm_arbitrary_secret.kms_api_key["recovery"].crn
}

output "session_recording_bucket_name" {
  description = "Name of the Cloud Object Storage bucket for session recordings."
  value       = try(ibm_cos_bucket.session_recording[0].bucket_name, null)
}

output "session_recording_endpoint" {
  description = "Direct S3 endpoint of the session recording bucket, for workers in the VPC."
  value       = var.enable_session_recording ? "https://s3.direct.${local.region}.cloud-object-storage.appdomain.cloud" : null
}

output "sm_session_recording_hmac_key_crn" {
  description = "CRN of the Secrets Manager secret holding the HMAC credentials for session recordings."
  value       = try(ibm_sm_arbitrary_secret.session_recording_hmac_key[0].crn, null)
}
