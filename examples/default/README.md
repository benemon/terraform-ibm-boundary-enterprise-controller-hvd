# Default Example

This example deploys the Boundary controllers with the module's defaults. Copy `terraform.tfvars.example` to `terraform.tfvars` and set the values from the outputs of the `terraform-ibm-prereqs` module.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9 |
| <a name="requirement_ibm"></a> [ibm](#requirement\_ibm) | >= 2.12.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_boundary"></a> [boundary](#module\_boundary) | ../.. | n/a |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_api_lb_subnet_ids"></a> [api\_lb\_subnet\_ids](#input\_api\_lb\_subnet\_ids) | List of subnet IDs to use for the API load balancer. The controllers accept the client address the load balancer reports only from these subnets, so they must not hold controllers. | `list(string)` | n/a | yes |
| <a name="input_boundary_fqdn"></a> [boundary\_fqdn](#input\_boundary\_fqdn) | Fully qualified domain name of the Boundary cluster. This name should resolve to the load balancer and is what clients use to reach the Boundary API. | `string` | n/a | yes |
| <a name="input_cloud_logs_instance_crn"></a> [cloud\_logs\_instance\_crn](#input\_cloud\_logs\_instance\_crn) | CRN of the IBM Cloud Logs instance the controllers send their startup log, Boundary's events and Boundary's audit events to. | `string` | n/a | yes |
| <a name="input_controller_subnet_ids"></a> [controller\_subnet\_ids](#input\_controller\_subnet\_ids) | List of subnet IDs to use for the Boundary controller instances. | `list(string)` | n/a | yes |
| <a name="input_friendly_name_prefix"></a> [friendly\_name\_prefix](#input\_friendly\_name\_prefix) | Friendly name prefix used for uniquely naming IBM Cloud resources. This should be unique across all deployments. | `string` | n/a | yes |
| <a name="input_key_protect_instance_guid"></a> [key\_protect\_instance\_guid](#input\_key\_protect\_instance\_guid) | GUID of the Key Protect or Key Protect Dedicated instance to create the Boundary root, recovery, worker-auth and session recording keys in. | `string` | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | IBM Cloud region to deploy Boundary into. | `string` | n/a | yes |
| <a name="input_resource_group_id"></a> [resource\_group\_id](#input\_resource\_group\_id) | ID of the resource group to create resources in. | `string` | n/a | yes |
| <a name="input_sm_boundary_database_password_crn"></a> [sm\_boundary\_database\_password\_crn](#input\_sm\_boundary\_database\_password\_crn) | CRN of the Secrets Manager secret holding the password of the database's `admin` user. The password must be 15 to 32 characters, begin with a letter or number, contain an upper case letter and a number, and have no special characters other than `-` and `_`. | `string` | n/a | yes |
| <a name="input_sm_boundary_database_user_password_crn"></a> [sm\_boundary\_database\_user\_password\_crn](#input\_sm\_boundary\_database\_user\_password\_crn) | CRN of the Secrets Manager secret holding the password of the database user the controllers connect as. The module creates that user with this password; it follows the same rules as the `admin` password. | `string` | n/a | yes |
| <a name="input_sm_boundary_license_crn"></a> [sm\_boundary\_license\_crn](#input\_sm\_boundary\_license\_crn) | CRN of the Secrets Manager secret holding the Boundary license file contents. | `string` | n/a | yes |
| <a name="input_sm_boundary_secret_group_id"></a> [sm\_boundary\_secret\_group\_id](#input\_sm\_boundary\_secret\_group\_id) | ID of the Secrets Manager secret group that holds the Boundary secrets. The controllers are given read access to this group, and the key-service API key this module creates for them is stored in it. | `string` | n/a | yes |
| <a name="input_sm_boundary_tls_crn"></a> [sm\_boundary\_tls\_crn](#input\_sm\_boundary\_tls\_crn) | CRN of the Secrets Manager imported or public certificate secret holding the Boundary TLS certificate and private key. | `string` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | ID of the VPC to deploy Boundary into. | `string` | n/a | yes |
| <a name="input_additional_package_names"></a> [additional\_package\_names](#input\_additional\_package\_names) | List of additional repository package names to install. | `set(string)` | `[]` | no |
| <a name="input_api_lb_is_internal"></a> [api\_lb\_is\_internal](#input\_api\_lb\_is\_internal) | Boolean to create an internal (private) API load balancer. When `false` the load balancer is public. | `bool` | `true` | no |
| <a name="input_api_lb_security_group_id"></a> [api\_lb\_security\_group\_id](#input\_api\_lb\_security\_group\_id) | ID of an existing security group for the API load balancer, to which this module adds its rules. The prereqs module creates one. When `null`, the module creates the group. | `string` | `null` | no |
| <a name="input_boundary_database_user"></a> [boundary\_database\_user](#input\_boundary\_database\_user) | Name of the database user the controllers connect as. The `admin` user is used only to initialize and migrate the database. | `string` | `"boundary"` | no |
| <a name="input_boundary_database_version"></a> [boundary\_database\_version](#input\_boundary\_database\_version) | PostgreSQL major version of the Databases for PostgreSQL deployment. | `string` | `"17"` | no |
| <a name="input_boundary_public_dns_record_proxied"></a> [boundary\_public\_dns\_record\_proxied](#input\_boundary\_public\_dns\_record\_proxied) | Boolean to proxy the public record through Cloud Internet Services. Boundary then records the edge's address as the client's, the nodes need a publicly trusted certificate unless the domain's TLS mode is relaxed, and `api_lb_is_internal` must be `false`. | `bool` | `false` | no |
| <a name="input_boundary_version"></a> [boundary\_version](#input\_boundary\_version) | Version of Boundary to install. | `string` | `"1.2.0+ent"` | no |
| <a name="input_cidr_allow_ingress_boundary_443"></a> [cidr\_allow\_ingress\_boundary\_443](#input\_cidr\_allow\_ingress\_boundary\_443) | List of CIDR ranges to allow ingress traffic on port 443 to the API load balancer. | `list(string)` | `[]` | no |
| <a name="input_cidr_allow_ingress_boundary_9201"></a> [cidr\_allow\_ingress\_boundary\_9201](#input\_cidr\_allow\_ingress\_boundary\_9201) | List of CIDR ranges to allow ingress traffic on port 9201 to the controllers, for workers. | `list(string)` | `[]` | no |
| <a name="input_cidr_allow_ingress_vm_ssh"></a> [cidr\_allow\_ingress\_vm\_ssh](#input\_cidr\_allow\_ingress\_vm\_ssh) | List of CIDR ranges to allow SSH ingress to the controllers. | `list(string)` | `[]` | no |
| <a name="input_cis_domain_id"></a> [cis\_domain\_id](#input\_cis\_domain\_id) | ID of the Cloud Internet Services domain to create `boundary_fqdn` in. Required if `create_boundary_public_dns_record` is `true`. | `string` | `null` | no |
| <a name="input_cis_instance_crn"></a> [cis\_instance\_crn](#input\_cis\_instance\_crn) | CRN of the Cloud Internet Services instance holding the public domain. Required if `create_boundary_public_dns_record` is `true`. | `string` | `null` | no |
| <a name="input_cloud_logs_agent_version"></a> [cloud\_logs\_agent\_version](#input\_cloud\_logs\_agent\_version) | Version of the IBM Cloud Logs agent to install on the controllers. | `string` | `"1.9.2"` | no |
| <a name="input_controller_security_group_id"></a> [controller\_security\_group\_id](#input\_controller\_security\_group\_id) | ID of an existing security group for the controllers, to which this module adds its rules. The prereqs module creates one. When `null`, the module creates the group. | `string` | `null` | no |
| <a name="input_cos_instance_crn"></a> [cos\_instance\_crn](#input\_cos\_instance\_crn) | CRN of the Cloud Object Storage instance to create the session recording bucket in. Required if `enable_session_recording` is `true`. | `string` | `null` | no |
| <a name="input_create_boundary_dns_record"></a> [create\_boundary\_dns\_record](#input\_create\_boundary\_dns\_record) | Boolean to create a DNS Services CNAME record for `boundary_fqdn` resolving to the load balancer DNS name. If `true`, `dns_services_instance_guid` and `dns_zone_id` are also required. | `bool` | `false` | no |
| <a name="input_create_boundary_public_dns_record"></a> [create\_boundary\_public\_dns\_record](#input\_create\_boundary\_public\_dns\_record) | Boolean to create a Cloud Internet Services CNAME record for `boundary_fqdn` resolving to the load balancer DNS name. If `true`, `cis_instance_crn` and `cis_domain_id` are also required. | `bool` | `false` | no |
| <a name="input_custom_install_template"></a> [custom\_install\_template](#input\_custom\_install\_template) | Filename of a custom install script template to use in place of the built-in startup script. The file must exist within a directory named `./templates` in your current working directory. | `string` | `null` | no |
| <a name="input_database_host_flavor"></a> [database\_host\_flavor](#input\_database\_host\_flavor) | Host flavor of the Databases for PostgreSQL deployment members. | `string` | `"multitenant"` | no |
| <a name="input_database_kms_key_crn"></a> [database\_kms\_key\_crn](#input\_database\_kms\_key\_crn) | CRN of the Key Protect root key to encrypt the database with. Databases for PostgreSQL must be authorized to use the key. Leave null to use provider-managed encryption. | `string` | `null` | no |
| <a name="input_database_plan"></a> [database\_plan](#input\_database\_plan) | Plan of the Databases for PostgreSQL deployment. | `string` | `"standard"` | no |
| <a name="input_dns_services_instance_guid"></a> [dns\_services\_instance\_guid](#input\_dns\_services\_instance\_guid) | GUID of the DNS Services instance holding the private zone. Required if `create_boundary_dns_record` is `true`. | `string` | `null` | no |
| <a name="input_dns_zone_id"></a> [dns\_zone\_id](#input\_dns\_zone\_id) | ID of the DNS Services private zone to create `boundary_fqdn` in. The zone must have the VPC as a permitted network. Required if `create_boundary_dns_record` is `true`. | `string` | `null` | no |
| <a name="input_enable_session_recording"></a> [enable\_session\_recording](#input\_enable\_session\_recording) | Boolean to enable session recording: a `bsr` key, a Cloud Object Storage bucket and HMAC credentials for it. If `true`, `cos_instance_crn` is also required. | `bool` | `false` | no |
| <a name="input_instance_count"></a> [instance\_count](#input\_instance\_count) | Number of Boundary controller instances, spread evenly over `controller_subnet_ids`. | `number` | `3` | no |
| <a name="input_kms_key_force_delete"></a> [kms\_key\_force\_delete](#input\_kms\_key\_force\_delete) | Boolean to delete the Boundary keys even when resources are still registered against them. | `bool` | `false` | no |
| <a name="input_resource_tags"></a> [resource\_tags](#input\_resource\_tags) | List of tags to assign to all resources that accept them. IBM Cloud stores tags in lowercase. | `list(string)` | `[]` | no |
| <a name="input_sg_allow_ingress_boundary_443"></a> [sg\_allow\_ingress\_boundary\_443](#input\_sg\_allow\_ingress\_boundary\_443) | List of security group IDs to allow ingress traffic on port 443 to the API load balancer. | `list(string)` | `[]` | no |
| <a name="input_sg_allow_ingress_boundary_9201"></a> [sg\_allow\_ingress\_boundary\_9201](#input\_sg\_allow\_ingress\_boundary\_9201) | List of security group IDs to allow ingress traffic on port 9201 to the controllers, for workers. | `list(string)` | `[]` | no |
| <a name="input_sg_allow_ingress_vm_ssh"></a> [sg\_allow\_ingress\_vm\_ssh](#input\_sg\_allow\_ingress\_vm\_ssh) | List of security group IDs to allow SSH ingress to the controllers. | `list(string)` | `[]` | no |
| <a name="input_sm_boundary_worker_secret_group_id"></a> [sm\_boundary\_worker\_secret\_group\_id](#input\_sm\_boundary\_worker\_secret\_group\_id) | ID of an existing Secrets Manager secret group for the workers' secrets. The prereqs module creates one. The module stores there the API key that can use the worker-auth key and the settings a worker needs to join the controllers. When `null`, the module creates the group. | `string` | `null` | no |
| <a name="input_vm_boot_disk_configuration"></a> [vm\_boot\_disk\_configuration](#input\_vm\_boot\_disk\_configuration) | The boot volume configuration to use for the controllers | <pre>object(<br/>    {<br/>      volume_profile = string<br/>      volume_size    = number<br/>    }<br/>  )</pre> | <pre>{<br/>  "volume_profile": "general-purpose",<br/>  "volume_size": 100<br/>}</pre> | no |
| <a name="input_vm_image_id"></a> [vm\_image\_id](#input\_vm\_image\_id) | Image ID for the controllers, in place of the stock image looked up for `vm_os_distro`. Ubuntu and Red Hat Enterprise Linux on amd64 are supported. | `string` | `null` | no |
| <a name="input_vm_os_distro"></a> [vm\_os\_distro](#input\_vm\_os\_distro) | Distribution of the IBM stock image to look up for the controllers when `vm_image_id` is `null`. The newest image of the newest release is used. | `string` | `"ubuntu"` | no |
| <a name="input_vm_profile"></a> [vm\_profile](#input\_vm\_profile) | Instance profile for the controllers. | `string` | `"bx2-8x32"` | no |
| <a name="input_vm_ssh_key_ids"></a> [vm\_ssh\_key\_ids](#input\_vm\_ssh\_key\_ids) | List of SSH key IDs to use for the controllers. | `list(string)` | `[]` | no |
| <a name="input_vm_volume_encryption_key_crn"></a> [vm\_volume\_encryption\_key\_crn](#input\_vm\_volume\_encryption\_key\_crn) | CRN of the Key Protect root key to encrypt the boot volumes with. Leave null to use provider-managed encryption. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_boundary_url"></a> [boundary\_url](#output\_boundary\_url) | URL of the Boundary API, based on `boundary_fqdn`. |
| <a name="output_controller_security_group_id"></a> [controller\_security\_group\_id](#output\_controller\_security\_group\_id) | ID of the controllers' security group. |
| <a name="output_key_protect_endpoint"></a> [key\_protect\_endpoint](#output\_key\_protect\_endpoint) | Private endpoint of the Key Protect instance holding the Boundary keys. |
| <a name="output_key_protect_recovery_key_id"></a> [key\_protect\_recovery\_key\_id](#output\_key\_protect\_recovery\_key\_id) | ID of the Key Protect recovery key, for configuring Boundary after the controllers are deployed. |
| <a name="output_session_recording_bucket_name"></a> [session\_recording\_bucket\_name](#output\_session\_recording\_bucket\_name) | Name of the Cloud Object Storage bucket for session recordings. |
| <a name="output_session_recording_endpoint"></a> [session\_recording\_endpoint](#output\_session\_recording\_endpoint) | Direct S3 endpoint of the session recording bucket, for workers in the VPC. |
| <a name="output_sm_bootstrap_secret_group_id"></a> [sm\_bootstrap\_secret\_group\_id](#output\_sm\_bootstrap\_secret\_group\_id) | ID of the Secrets Manager secret group holding the secrets for configuring Boundary after the controllers are deployed. |
| <a name="output_sm_recovery_kms_api_key_crn"></a> [sm\_recovery\_kms\_api\_key\_crn](#output\_sm\_recovery\_kms\_api\_key\_crn) | CRN of the Secrets Manager secret holding the API key that can use the recovery key. |
| <a name="output_sm_session_recording_hmac_key_crn"></a> [sm\_session\_recording\_hmac\_key\_crn](#output\_sm\_session\_recording\_hmac\_key\_crn) | CRN of the Secrets Manager secret holding the HMAC credentials for session recordings. |
| <a name="output_sm_worker_secret_group_id"></a> [sm\_worker\_secret\_group\_id](#output\_sm\_worker\_secret\_group\_id) | ID of the Secrets Manager secret group holding the workers' secrets. |
<!-- END_TF_DOCS -->
