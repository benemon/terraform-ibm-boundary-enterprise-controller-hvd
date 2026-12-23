# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

output "boundary_url" {
  description = "URL of the Boundary API, based on `boundary_fqdn`."
  value       = module.boundary.boundary_url
}

output "controller_cluster_addresses" {
  description = "Addresses of the controllers for workers to connect to on port 9201."
  value       = module.boundary.controller_cluster_addresses
}

output "controller_security_group_id" {
  description = "ID of the controllers' security group."
  value       = module.boundary.controller_security_group_id
}

output "key_protect_endpoint" {
  description = "Private endpoint of the Key Protect instance holding the Boundary keys."
  value       = module.boundary.key_protect_endpoint
}

output "key_protect_worker_auth_key_id" {
  description = "ID of the Key Protect key workers authenticate to the controllers with."
  value       = module.boundary.key_protect_worker_auth_key_id
}

output "key_protect_recovery_key_id" {
  description = "ID of the Key Protect recovery key, for configuring Boundary after the controllers are deployed."
  value       = module.boundary.key_protect_recovery_key_id
}

output "sm_worker_secret_group_id" {
  description = "ID of the Secrets Manager secret group holding the workers' secrets."
  value       = module.boundary.sm_worker_secret_group_id
}

output "sm_worker_kms_api_key_crn" {
  description = "CRN of the Secrets Manager secret holding the API key that can use the worker-auth key."
  value       = module.boundary.sm_worker_kms_api_key_crn
}

output "sm_bootstrap_secret_group_id" {
  description = "ID of the Secrets Manager secret group holding the secrets for configuring Boundary after the controllers are deployed."
  value       = module.boundary.sm_bootstrap_secret_group_id
}

output "sm_recovery_kms_api_key_crn" {
  description = "CRN of the Secrets Manager secret holding the API key that can use the recovery key."
  value       = module.boundary.sm_recovery_kms_api_key_crn
}

output "session_recording_bucket_name" {
  description = "Name of the Cloud Object Storage bucket for session recordings."
  value       = module.boundary.session_recording_bucket_name
}

output "session_recording_endpoint" {
  description = "Direct S3 endpoint of the session recording bucket, for workers in the VPC."
  value       = module.boundary.session_recording_endpoint
}

output "sm_session_recording_hmac_key_crn" {
  description = "CRN of the Secrets Manager secret holding the HMAC credentials for session recordings."
  value       = module.boundary.sm_session_recording_hmac_key_crn
}
