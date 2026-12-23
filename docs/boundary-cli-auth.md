# Boundary CLI authentication

The controllers initialize the database without an auth method, scope or user. Boundary accepts requests authenticated with the recovery key.

Run these from a host that reaches the Boundary API and the Key Protect private endpoint, for example inside the VPC.

1. Read the API key that can use the recovery key from the secret in the `sm_recovery_kms_api_key_crn` output. It is in the secret group in `sm_bootstrap_secret_group_id`, which no instance can read.

1. Write a recovery configuration file with the `key_protect_recovery_key_id` and `key_protect_endpoint` outputs and the Key Protect instance GUID:

   ```hcl
   kms "ibmkp" {
     purpose     = "recovery"
     api_key     = "<api key>"
     instance_id = "<key protect instance guid>"
     key_id      = "<recovery key id>"
     endpoint    = "<key protect endpoint>"
   }
   ```

1. Use it:

   ```shell
   export BOUNDARY_ADDR=https://<boundary_fqdn>
   export BOUNDARY_RECOVERY_CONFIG=recovery.hcl
   boundary scopes list
   ```

The Boundary Terraform provider takes the same stanza in `recovery_kms_hcl`.
