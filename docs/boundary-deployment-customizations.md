# Deployment customizations

## DNS

Set `boundary_fqdn` to the name clients use. It must resolve to the load balancer.

### Private zone

```hcl
create_boundary_dns_record = true
dns_services_instance_guid = "<dns-services-instance-guid>"
dns_zone_id                = "<dns-zone-id>"
```

### Public domain in Cloud Internet Services

```hcl
create_boundary_public_dns_record = true
cis_instance_crn                  = "<cloud-internet-services-instance-crn>"
cis_domain_id                     = "<domain-id>"
```

The record resolves to the load balancer's addresses, which are private when `api_lb_is_internal` is `true`.

A private zone attached to the VPC answers for the whole domain there. When the VPC has one for the same domain, set `create_boundary_dns_record` as well, or nothing inside the VPC resolves the Boundary name.

### Proxied through Cloud Internet Services

```hcl
api_lb_is_internal                 = false
create_boundary_public_dns_record  = true
boundary_public_dns_record_proxied = true
```

Clients then reach the Boundary API through the Cloud Internet Services edge. The load balancer admits the edge's address ranges, which the module reads from IBM, and whatever is in `cidr_allow_ingress_boundary_443`: leave that empty for the edge to be the only way in. With a proxied record:

* Boundary records the edge's address as the client's.
* The edge verifies the controllers' certificate by default: use a certificate from a public authority, or relax the domain's TLS mode.
* Session traffic does not pass through the edge. Clients connect to the workers.

## Public load balancer

```hcl
api_lb_is_internal              = false
cidr_allow_ingress_boundary_443 = ["<client cidr>"]
```

The load balancer's security group is the only control on who reaches the Boundary API.

## Workers

Workers connect to each controller on 9201. Allow them with `sg_allow_ingress_boundary_9201` or `cidr_allow_ingress_boundary_9201`.

The module stores what a worker needs to join the controllers in the worker secret group: the controllers' addresses, the Key Protect endpoint, the worker-auth key's ID, and the API key that can use that key. The worker module reads them from the group, so it is given the group's ID and nothing else from this module. Give both modules the same group's ID. The prereqs module creates the group and writes its ID into both modules' tfvars files.

Workers trust what they find in that group. Give write access to it only to whoever deploys the controllers: anyone who can write there can change the controllers a new worker connects to.

## Session recording

```hcl
enable_session_recording = true
cos_instance_crn         = "<cloud-object-storage-instance-crn>"
```

The module creates a `bsr` key, a bucket, and HMAC credentials that can write to that bucket only, stored in the bootstrap secret group. Attach the bucket in Boundary with the MinIO storage plugin, the `session_recording_endpoint` and `session_recording_bucket_name` outputs and those credentials, with credential rotation disabled.

IBM Cloud Object Storage is not among the S3-compatible stores HashiCorp lists as tested with Boundary.

## Database

The controllers connect as `boundary_database_user`. Databases for PostgreSQL runs every user it creates as one role, `ibm-cloud-base-user`, so that user is separate from `admin` and not from other users of the deployment.

Do not drop the `public` schema of the deployment's database: it holds the service's own functions.

Set `database_kms_key_crn` to encrypt the database with a Key Protect root key. Databases for PostgreSQL must be authorized to use the key's instance, with the `Reader` role; the prereqs module creates that authorization for an instance it creates. Backups stay under the service's own key: the service accepts a backup key in some regions only.

## SSH

The startup script refuses password logins over SSH on every controller, whatever the image's own setting: only the keys in `vm_ssh_key_ids` are accepted. Port 22 is open only to `cidr_allow_ingress_vm_ssh` and `sg_allow_ingress_vm_ssh`.

## Logs

Every controller sends its logs to the IBM Cloud Logs instance in `cloud_logs_instance_crn`, over the instance's private ingestion endpoint:

| Log | File on the controller |
|-----|------------------------|
| Startup script | `/var/log/boundary-cloud-init.log` |
| Boundary system, error and observation events | `/var/log/boundary/events.log` |
| Boundary audit events | `/var/log/boundary/audit.log` |

In Cloud Logs the application name is `<friendly_name_prefix>-boundary` and the subsystem name is the controller's name. Boundary rotates both files at 100 MB or a day.

The output of `boundary database init` is kept in `/var/log/boundary-database`, readable by root, and is not sent: Boundary prints the database URL, with its password, when it cannot connect. The agent also drops any record that holds a database URL.

IBM does not publish the agent for Red Hat Enterprise Linux 10: the Red Hat Enterprise Linux 9 package is installed there.

## Custom startup script

Set `custom_install_template` to the name of a template in a `./templates` directory beside your configuration. It receives the same variables as the built-in script.
