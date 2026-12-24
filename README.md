# Boundary Enterprise Controller HVD on IBM Cloud VPC

Terraform module aligned with HashiCorp Validated Designs (HVD) to deploy Boundary Enterprise controllers on IBM Cloud VPC virtual server instances. This module is designed to work with the complementary [Boundary Enterprise Worker HVD on IBM Cloud VPC](https://github.com/hashicorp/terraform-ibm-boundary-enterprise-worker-hvd) module.

## Prerequisites

* Terraform CLI `>= 1.9` installed on workstations
* `Git` CLI and Visual Studio Code editor installed on workstations are strongly recommended
* IBM Cloud account that Boundary will be hosted in with permissions to provision these [resources](#resources) via Terraform CLI
* A VPC with subnets for the controllers and separate subnets for the load balancer, with outbound internet access for the controllers
* A [Secrets Manager](https://cloud.ibm.com/docs/secrets-manager) instance with one secret group holding the Boundary license, the TLS certificate and private key as one certificate secret, and the passwords of the database's `admin` user and of the user the controllers connect as
* A second secret group in that instance for the workers, which the workers can read and the controllers' secrets are not in
* A [Key Protect or Key Protect Dedicated](https://cloud.ibm.com/docs/key-protect) instance
* An [IBM Cloud Logs](https://cloud.ibm.com/docs/cloud-logs) instance, which the controllers send their logs to
* (Optional) A [DNS Services](https://cloud.ibm.com/docs/dns-svcs) private zone or a [Cloud Internet Services](https://cloud.ibm.com/docs/cis) domain for the Boundary name
* (Optional) A [Cloud Object Storage](https://cloud.ibm.com/docs/cloud-object-storage) instance, for session recording

The `terraform-ibm-prereqs` module creates all of these except the DNS Services zone.

## Supported operating systems

| Distribution | Architecture | Image source |
|--------------|--------------|--------------|
| Ubuntu 26.04 LTS | amd64 | IBM stock image: the newest for `vm_os_distro = "ubuntu"`, or `vm_image_id` |
| Red Hat Enterprise Linux 10 | amd64 | IBM stock image: the newest for `vm_os_distro = "rhel"`, or `vm_image_id` |

## Architecture

* `instance_count` controllers, three by default, spread over `controller_subnet_ids`. Each has a reserved address that it keeps when it is replaced. Controllers hold no data.
* A Databases for PostgreSQL deployment on its private endpoint. Its allow-list admits this VPC only. The controllers connect as `boundary_database_user`; the `admin` user initializes and migrates the database.
* Four Key Protect root keys: root, recovery, worker-auth, and bsr with session recording. Boundary uses them through its `ibmkp` KMS with an API key that can use those keys and nothing else.
* One Application Load Balancer on `api_lb_subnet_ids` serves the Boundary API on 443 with TCP passthrough. It sends the PROXY protocol header, so Boundary records the client's address.
* No load balancer serves the cluster port. Workers connect to each controller's own address on 9201: the worker module reads them from the worker secret group.
* No controller has a public address. No port is open to anyone until an allow-list input names them.

## Identities

| Identity | Can read | Can use |
|----------|----------|---------|
| Controller instances | The secret group in `sm_boundary_secret_group_id` | Sender on the Cloud Logs instance |
| Controller key service | | The root, recovery, worker-auth and bsr keys |
| Worker key service | | The worker-auth key |
| Recovery key service | | The recovery key |

The API key of each key service identity is a Secrets Manager secret: the controller's in the controller secret group, the worker's in the worker secret group and the recovery key's in a bootstrap secret group, which this module creates and outputs the ID of. A worker can therefore read nothing of the controllers'.

## After the controllers are deployed

Boundary is initialized without an auth method. Configure it through the recovery key, from a host that reaches the Boundary API and the Key Protect private endpoint: see [Boundary CLI authentication](./docs/boundary-cli-auth.md).

## Replacing a controller

Nothing replaces a controller that fails. The load balancer stops sending it traffic, and workers use the others.

```shell
terraform apply -replace='module.boundary.ibm_is_instance.controller[1]'
```

The new instance has the same name and address. A running instance keeps the startup script and the image it booted with: a change to the module's inputs, or a newer stock image, reaches a controller only when it is replaced. Replace one at a time.

## Deployment

1. Deploy the prerequisites with the `terraform-ibm-prereqs` module. It writes `boundary-controller.auto.tfvars`, which sets this module's inputs for everything it created, including the controllers' security groups and the ingress workers' group that the controllers admit.
1. Copy [`examples/default`](./examples/default) and that file into one directory, set the remaining inputs in `terraform.tfvars` from `terraform.tfvars.example`, and run `terraform init` and `terraform apply`.
1. Deploy the workers with the worker module.
1. Configure Boundary through the recovery key.

Without the prereqs module's security groups, the module creates its own. The workers' group then exists only after the workers are deployed: apply this module again with it in `sg_allow_ingress_boundary_9201`.

Each controller's startup script writes `/var/log/boundary-cloud-init.log`, which is also sent to Cloud Logs, and ends by waiting for Boundary to answer on its health endpoint. A controller that does not become healthy reports an error there.

## Docs

* [Boundary CLI authentication](./docs/boundary-cli-auth.md)
* [Deployment customizations](./docs/boundary-deployment-customizations.md)
* [Version upgrades](./docs/boundary-version-upgrades.md)
* [Certificate rotation](./docs/boundary-cert-rotation.md)
* [Configuration settings](./docs/boundary-config-settings.md)

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9 |
| <a name="requirement_ibm"></a> [ibm](#requirement\_ibm) | >= 2.12.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_ibm"></a> [ibm](#provider\_ibm) | >= 2.12.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [ibm_cis_dns_record.boundary](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/cis_dns_record) | resource |
| [ibm_cos_bucket.session_recording](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/cos_bucket) | resource |
| [ibm_database.boundary](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/database) | resource |
| [ibm_dns_resource_record.boundary](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/dns_resource_record) | resource |
| [ibm_iam_service_api_key.kms](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_api_key) | resource |
| [ibm_iam_service_api_key.node](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_api_key) | resource |
| [ibm_iam_service_id.kms](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_id) | resource |
| [ibm_iam_service_id.node](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_id) | resource |
| [ibm_iam_service_id.session_recording](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_id) | resource |
| [ibm_iam_service_policy.kms](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_policy) | resource |
| [ibm_iam_service_policy.node_logs](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_policy) | resource |
| [ibm_iam_service_policy.node_secrets](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_policy) | resource |
| [ibm_iam_service_policy.session_recording](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_policy) | resource |
| [ibm_is_instance.controller](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_instance) | resource |
| [ibm_is_lb.api](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_lb) | resource |
| [ibm_is_lb_listener.api](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_lb_listener) | resource |
| [ibm_is_lb_pool.api](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_lb_pool) | resource |
| [ibm_is_lb_pool_member.api](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_lb_pool_member) | resource |
| [ibm_is_security_group.api_lb](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group) | resource |
| [ibm_is_security_group.controller](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group) | resource |
| [ibm_is_security_group_rule.api_lb_egress_controllers](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_security_group_rule.api_lb_ingress_443_cidr](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_security_group_rule.api_lb_ingress_443_edge](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_security_group_rule.api_lb_ingress_443_sg](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_security_group_rule.controller_egress_all](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_security_group_rule.controller_ingress_9201_cidr](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_security_group_rule.controller_ingress_9201_sg](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_security_group_rule.controller_ingress_api_lb](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_security_group_rule.controller_ingress_ssh_cidr](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_security_group_rule.controller_ingress_ssh_sg](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_subnet_reserved_ip.controller](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_subnet_reserved_ip) | resource |
| [ibm_kms_key.boundary](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/kms_key) | resource |
| [ibm_resource_key.session_recording](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/resource_key) | resource |
| [ibm_sm_arbitrary_secret.kms_api_key](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.session_recording_hmac_key](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.worker_config](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_secret_group.bootstrap](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_secret_group) | resource |
| [ibm_cis_ip_addresses.edge](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/cis_ip_addresses) | data source |
| [ibm_database_connection.boundary](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/database_connection) | data source |
| [ibm_is_images.stock](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/is_images) | data source |
| [ibm_is_subnet.api_lb](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/is_subnet) | data source |
| [ibm_is_subnet.controller](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/is_subnet) | data source |
| [ibm_is_vpc.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/is_vpc) | data source |
| [ibm_resource_instance.key_protect](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/resource_instance) | data source |
| [ibm_sm_arbitrary_secret.database_admin_password](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/sm_arbitrary_secret) | data source |
| [ibm_sm_arbitrary_secret.database_user_password](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/sm_arbitrary_secret) | data source |
| [ibm_sm_secret_group.worker](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/sm_secret_group) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_api_lb_subnet_ids"></a> [api\_lb\_subnet\_ids](#input\_api\_lb\_subnet\_ids) | List of subnet IDs to use for the API load balancer. The controllers accept the client address the load balancer reports only from these subnets, so they must not hold controllers. | `list(string)` | n/a | yes |
| <a name="input_boundary_fqdn"></a> [boundary\_fqdn](#input\_boundary\_fqdn) | Fully qualified domain name of the Boundary cluster. This name should resolve to the load balancer and is what clients use to reach the Boundary API. | `string` | n/a | yes |
| <a name="input_cloud_logs_instance_crn"></a> [cloud\_logs\_instance\_crn](#input\_cloud\_logs\_instance\_crn) | CRN of the IBM Cloud Logs instance the controllers send their startup log, Boundary's events and Boundary's audit events to. | `string` | n/a | yes |
| <a name="input_controller_subnet_ids"></a> [controller\_subnet\_ids](#input\_controller\_subnet\_ids) | List of subnet IDs to use for the Boundary controller instances. | `list(string)` | n/a | yes |
| <a name="input_friendly_name_prefix"></a> [friendly\_name\_prefix](#input\_friendly\_name\_prefix) | Friendly name prefix used for uniquely naming IBM Cloud resources. This should be unique across all deployments. | `string` | n/a | yes |
| <a name="input_key_protect_instance_guid"></a> [key\_protect\_instance\_guid](#input\_key\_protect\_instance\_guid) | GUID of the Key Protect or Key Protect Dedicated instance to create the Boundary root, recovery, worker-auth and session recording keys in. | `string` | n/a | yes |
| <a name="input_resource_group_id"></a> [resource\_group\_id](#input\_resource\_group\_id) | ID of the resource group to create resources in. | `string` | n/a | yes |
| <a name="input_sm_boundary_database_password_crn"></a> [sm\_boundary\_database\_password\_crn](#input\_sm\_boundary\_database\_password\_crn) | CRN of the Secrets Manager secret holding the password of the database's `admin` user. The password must be 15 to 32 characters, begin with a letter or number, contain an upper case letter and a number, and have no special characters other than `-` and `_`. | `string` | n/a | yes |
| <a name="input_sm_boundary_database_user_password_crn"></a> [sm\_boundary\_database\_user\_password\_crn](#input\_sm\_boundary\_database\_user\_password\_crn) | CRN of the Secrets Manager secret holding the password of the database user the controllers connect as. The module creates that user with this password; it follows the same rules as the `admin` password. | `string` | n/a | yes |
| <a name="input_sm_boundary_license_crn"></a> [sm\_boundary\_license\_crn](#input\_sm\_boundary\_license\_crn) | CRN of the Secrets Manager secret holding the Boundary license file contents. | `string` | n/a | yes |
| <a name="input_sm_boundary_secret_group_id"></a> [sm\_boundary\_secret\_group\_id](#input\_sm\_boundary\_secret\_group\_id) | ID of the Secrets Manager secret group that holds the Boundary secrets. The controllers are given read access to this group, and the key-service API key this module creates for them is stored in it. | `string` | n/a | yes |
| <a name="input_sm_boundary_tls_crn"></a> [sm\_boundary\_tls\_crn](#input\_sm\_boundary\_tls\_crn) | CRN of the Secrets Manager imported or public certificate secret holding the Boundary TLS certificate and private key. | `string` | n/a | yes |
| <a name="input_sm_boundary_worker_secret_group_id"></a> [sm\_boundary\_worker\_secret\_group\_id](#input\_sm\_boundary\_worker\_secret\_group\_id) | ID of the Secrets Manager secret group for the workers' secrets. The module stores there the API key that can use the worker-auth key and the settings a worker needs to join the controllers. | `string` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | ID of the VPC to deploy Boundary into. | `string` | n/a | yes |
| <a name="input_additional_package_names"></a> [additional\_package\_names](#input\_additional\_package\_names) | List of additional repository package names to install. | `set(string)` | `[]` | no |
| <a name="input_api_lb_is_internal"></a> [api\_lb\_is\_internal](#input\_api\_lb\_is\_internal) | Boolean to create an internal (private) API load balancer. When `false` the load balancer is public. | `bool` | `true` | no |
| <a name="input_api_lb_security_group_id"></a> [api\_lb\_security\_group\_id](#input\_api\_lb\_security\_group\_id) | ID of an existing security group for the API load balancer, to which this module adds its rules. The prereqs module creates one. When `null`, the module creates the group. | `string` | `null` | no |
| <a name="input_boundary_auth_token_time_to_live"></a> [boundary\_auth\_token\_time\_to\_live](#input\_boundary\_auth\_token\_time\_to\_live) | Longest time a sign-in to Boundary lasts, as a Go duration such as `8h`. When `null`, Boundary's default of 7 days applies. Signing out of Boundary Desktop does not end the client agent's sign-in. | `string` | `null` | no |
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
<!-- END_TF_DOCS -->
