# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

mock_provider "ibm" {
  mock_resource "ibm_iam_service_api_key" {
    defaults = {
      apikey = "mock-api-key"
    }
  }

  mock_resource "ibm_is_lb" {
    defaults = {
      hostname = "mock-eu-gb.lb.appdomain.cloud"
    }
  }

  mock_resource "ibm_kms_key" {
    defaults = {
      key_id = "mock-key-id"
    }
  }

  mock_resource "ibm_sm_arbitrary_secret" {
    defaults = {
      secret_id = "eeeeeeee-0000-0000-0000-000000000001"
      crn       = "crn:v1:bluemix:public:secrets-manager:eu-gb:a/0123456789abcdef0123456789abcdef:11111111-2222-3333-4444-555555555555:secret:eeeeeeee-0000-0000-0000-000000000001"
    }
  }

  mock_resource "ibm_resource_key" {
    defaults = {
      credentials = {
        "cos_hmac_keys.access_key_id"     = "mock-access-key-id"
        "cos_hmac_keys.secret_access_key" = "mock-secret-access-key"
      }
    }
  }

  mock_resource "ibm_sm_secret_group" {
    defaults = {
      secret_group_id = "ffffffff-0000-0000-0000-000000000001"
    }
  }

  mock_resource "ibm_is_security_group" {
    defaults = {
      id = "r018-mock-security-group"
    }
  }

  mock_data "ibm_is_vpc" {
    defaults = {
      cse_source_addresses = [
        { address = "10.16.0.1", zone_name = "eu-gb-1" },
        { address = "10.16.0.2", zone_name = "eu-gb-2" },
        { address = "10.16.0.3", zone_name = "eu-gb-3" },
      ]
    }
  }

  mock_data "ibm_resource_instance" {
    defaults = {
      location = "eu-gb"
      extensions = {
        "endpoints.private" = "https://mock-instance.api.private.eu-gb.kms.appdomain.cloud"
      }
    }
  }

  mock_data "ibm_sm_arbitrary_secret" {
    defaults = {
      payload = "MockDatabaseAdminPassword01"
    }
  }

  mock_data "ibm_database_connection" {
    defaults = {
      postgres = [{
        database = "ibmclouddb"
        hosts = [{
          hostname = "mock.private.databases.appdomain.cloud"
          port     = 31000
        }]
        certificate = [{
          certificate_base64 = "bW9jay1jYQ=="
        }]
      }]
    }
  }
}

# The startup script takes the database's connection data, which Terraform reads only at apply because it
# depends on the deployment. So the runs that read the script apply, against the mocked provider.
override_data {
  target = data.ibm_database_connection.boundary
  values = {
    postgres = [{
      database = "ibmclouddb"
      hosts = [{
        hostname = "mock.private.databases.appdomain.cloud"
        port     = 31000
      }]
      certificate = [{
        certificate_base64 = "bW9jay1jYQ=="
      }]
    }]
  }
}

override_data {
  target = data.ibm_is_subnet.controller[0]
  values = {
    zone            = "eu-gb-1"
    ipv4_cidr_block = "10.0.1.0/24"
  }
}

override_data {
  target = data.ibm_is_subnet.controller[1]
  values = {
    zone            = "eu-gb-2"
    ipv4_cidr_block = "10.0.17.0/24"
  }
}

override_data {
  target = data.ibm_is_subnet.controller[2]
  values = {
    zone            = "eu-gb-3"
    ipv4_cidr_block = "10.0.33.0/24"
  }
}

override_data {
  target = data.ibm_is_subnet.api_lb[0]
  values = {
    zone            = "eu-gb-1"
    ipv4_cidr_block = "10.0.2.0/24"
  }
}

override_data {
  target = data.ibm_is_subnet.api_lb[1]
  values = {
    zone            = "eu-gb-2"
    ipv4_cidr_block = "10.0.18.0/24"
  }
}

override_data {
  target = data.ibm_is_subnet.api_lb[2]
  values = {
    zone            = "eu-gb-3"
    ipv4_cidr_block = "10.0.34.0/24"
  }
}

override_resource {
  target = ibm_is_subnet_reserved_ip.controller[0]
  values = {
    address     = "10.0.1.10"
    reserved_ip = "reserved-ip-0"
  }
}

override_resource {
  target = ibm_is_subnet_reserved_ip.controller[1]
  values = {
    address     = "10.0.17.10"
    reserved_ip = "reserved-ip-1"
  }
}

override_resource {
  target = ibm_is_subnet_reserved_ip.controller[2]
  values = {
    address     = "10.0.33.10"
    reserved_ip = "reserved-ip-2"
  }
}

override_data {
  target = data.ibm_sm_arbitrary_secret.database_user_password
  values = {
    secret_id = "aaaaaaaa-0000-0000-0000-000000000004"
    payload   = "MockDatabaseUserPassword01"
  }
}

override_data {
  target = data.ibm_sm_secret_group.worker
  values = {
    name = "test-boundary-worker"
  }
}

override_resource {
  target = ibm_sm_secret_group.bootstrap
  values = {
    secret_group_id = "ffffffff-0000-0000-0000-00000000000b"
  }
}

override_resource {
  target = ibm_iam_service_api_key.node
  values = {
    apikey = "mock-node-api-key"
  }
}

override_resource {
  target = ibm_kms_key.boundary["root"]
  values = {
    key_id = "mock-key-root"
  }
}

override_resource {
  target = ibm_kms_key.boundary["recovery"]
  values = {
    key_id = "mock-key-recovery"
  }
}

override_resource {
  target = ibm_kms_key.boundary["worker-auth"]
  values = {
    key_id = "mock-key-worker-auth"
  }
}

variables {
  friendly_name_prefix                   = "test"
  resource_group_id                      = "0123456789abcdef0123456789abcdef"
  boundary_fqdn                          = "boundary.example.com"
  sm_boundary_license_crn                = "crn:v1:bluemix:public:secrets-manager:eu-gb:a/0123456789abcdef0123456789abcdef:11111111-2222-3333-4444-555555555555:secret:aaaaaaaa-0000-0000-0000-000000000001"
  sm_boundary_tls_crn                    = "crn:v1:bluemix:public:secrets-manager:eu-gb:a/0123456789abcdef0123456789abcdef:11111111-2222-3333-4444-555555555555:secret:aaaaaaaa-0000-0000-0000-000000000002"
  sm_boundary_database_password_crn      = "crn:v1:bluemix:public:secrets-manager:eu-gb:a/0123456789abcdef0123456789abcdef:11111111-2222-3333-4444-555555555555:secret:aaaaaaaa-0000-0000-0000-000000000003"
  sm_boundary_database_user_password_crn = "crn:v1:bluemix:public:secrets-manager:eu-gb:a/0123456789abcdef0123456789abcdef:11111111-2222-3333-4444-555555555555:secret:aaaaaaaa-0000-0000-0000-000000000004"
  sm_boundary_secret_group_id            = "bbbbbbbb-0000-0000-0000-000000000001"
  sm_boundary_worker_secret_group_id     = "ffffffff-0000-0000-0000-00000000000a"
  vpc_id                                 = "r018-00000000-0000-0000-0000-000000000000"
  controller_subnet_ids                  = ["0000-00000000-0000-0000-0000-000000000001", "0000-00000000-0000-0000-0000-000000000002", "0000-00000000-0000-0000-0000-000000000003"]
  api_lb_subnet_ids                      = ["0000-00000000-0000-0000-0000-000000000004", "0000-00000000-0000-0000-0000-000000000005", "0000-00000000-0000-0000-0000-000000000006"]
  vm_image_id                            = "r018-00000000-0000-0000-0000-000000000001"
  vm_ssh_key_ids                         = ["r018-00000000-0000-0000-0000-000000000002"]
  key_protect_instance_guid              = "cccccccc-0000-0000-0000-000000000001"
  cloud_logs_instance_crn                = "crn:v1:bluemix:public:logs:eu-gb:a/0123456789abcdef0123456789abcdef:77777777-2222-3333-4444-555555555555::"
}

run "startup_script_shell_safety" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : strcontains(script, "set -Eeuo pipefail") && !can(regex("set -[a-zA-Z]*x", script))])
    error_message = "The startup script must use set -Eeuo pipefail and must not enable shell tracing."
  }
}

run "controllers_spread_over_the_subnets" {
  command = apply

  assert {
    condition     = length(ibm_is_instance.controller) == 3 && [for instance in ibm_is_instance.controller : instance.zone] == ["eu-gb-1", "eu-gb-2", "eu-gb-3"]
    error_message = "Three controllers by default, one in each controller subnet's zone."
  }
}

run "instance_count_must_divide_by_subnets" {
  command = plan

  variables {
    instance_count = 4
  }

  expect_failures = [var.instance_count]
}

run "load_balancer_subnets_must_not_hold_controllers" {
  command = plan

  variables {
    api_lb_subnet_ids = ["0000-00000000-0000-0000-0000-000000000001", "0000-00000000-0000-0000-0000-000000000005", "0000-00000000-0000-0000-0000-000000000006"]
  }

  expect_failures = [var.api_lb_subnet_ids]
}

run "controller_advertises_its_own_address" {
  command = apply

  assert {
    condition = [
      for script in local.user_data_rendered : regex("public_cluster_addr = \"([^\"]+)\"", script)[0]
    ] == ["10.0.1.10", "10.0.17.10", "10.0.33.10"]
    error_message = "Each controller must advertise its own reserved address to workers, never the load balancer."
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : !strcontains(script, "mock-eu-gb.lb.appdomain.cloud")])
    error_message = "The load balancer's name must not appear in a controller's configuration."
  }
}

run "one_listener_on_443_and_nothing_on_the_cluster_port" {
  command = apply

  assert {
    condition     = ibm_is_lb_listener.api.port == 443 && ibm_is_lb_listener.api.protocol == "tcp" && alltrue([for member in ibm_is_lb_pool_member.api : member.port == 9200])
    error_message = "The load balancer serves the API on 443 and nothing else."
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : length(regexall("purpose += \"cluster\"", script)) == 1]) && length(ibm_is_lb_pool_member.api) == 3
    error_message = "The cluster listener is on each controller, not on the load balancer."
  }
}

run "client_address_through_proxy_protocol" {
  command = apply

  assert {
    condition     = ibm_is_lb_pool.api.protocol == "tcp" && ibm_is_lb_pool.api.proxy_protocol == "v2"
    error_message = "The API pool must be TCP with PROXY protocol v2."
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : strcontains(script, "proxy_protocol_authorized_addrs = \"10.0.2.0/24,10.0.18.0/24,10.0.34.0/24\"") && strcontains(script, "proxy_protocol_behavior         = \"allow_authorized\"")])
    error_message = "The API listener must trust the PROXY header from the load balancer subnets and from nowhere else."
  }
}

run "health_check" {
  command = apply

  assert {
    condition     = ibm_is_lb_pool.api.health_type == "https" && ibm_is_lb_pool.api.health_monitor_url == "/health" && ibm_is_lb_pool.api.health_monitor_port == 9203
    error_message = "The pool's health check is HTTPS /health on the ops port."
  }
}

run "internal_load_balancer_by_default" {
  command = apply

  assert {
    condition     = ibm_is_lb.api.type == "private"
    error_message = "The API load balancer is private unless asked otherwise."
  }
}

run "keys_without_session_recording" {
  command = apply

  assert {
    condition     = sort(keys(ibm_kms_key.boundary)) == tolist(["recovery", "root", "worker-auth"]) && alltrue([for key in ibm_kms_key.boundary : key.standard_key == false && key.instance_id == "cccccccc-0000-0000-0000-000000000001"])
    error_message = "Root, recovery and worker-auth root keys in the given instance; no bsr key without session recording."
  }
}

run "key_access_is_scoped_to_single_keys" {
  command = apply

  assert {
    condition     = sort(keys(ibm_iam_service_policy.kms)) == tolist(["controller-recovery", "controller-root", "controller-worker-auth", "recovery-recovery", "worker-worker-auth"])
    error_message = "The controller may use every key; the worker identity worker-auth alone; the recovery identity recovery alone."
  }

  assert {
    condition     = alltrue([for policy in ibm_iam_service_policy.kms : length(policy.roles) == 1 && contains(policy.roles, "Reader") && one(policy.resources).service == "kms" && one(policy.resources).resource_type == "key" && one(policy.resources).resource_instance_id == "cccccccc-0000-0000-0000-000000000001"])
    error_message = "Every key policy is Reader on one key, never on the instance."
  }

  assert {
    condition     = { for grant, policy in ibm_iam_service_policy.kms : grant => one(policy.resources).resource } == { "controller-recovery" = "mock-key-recovery", "controller-root" = "mock-key-root", "controller-worker-auth" = "mock-key-worker-auth", "recovery-recovery" = "mock-key-recovery", "worker-worker-auth" = "mock-key-worker-auth" }
    error_message = "Each grant names the key of its own purpose."
  }
}

run "each_key_service_api_key_is_kept_in_its_own_secret_group" {
  command = apply

  assert {
    condition     = ibm_sm_arbitrary_secret.kms_api_key["controller"].secret_group_id == "bbbbbbbb-0000-0000-0000-000000000001" && ibm_sm_arbitrary_secret.kms_api_key["worker"].secret_group_id == "ffffffff-0000-0000-0000-00000000000a" && ibm_sm_arbitrary_secret.kms_api_key["recovery"].secret_group_id == "ffffffff-0000-0000-0000-00000000000b"
    error_message = "The controller's key is in the controller group, the worker's in the worker group and the recovery key in the bootstrap group."
  }

}

run "node_identity_reads_the_controller_group_and_sends_logs" {
  command = apply

  assert {
    condition     = ibm_iam_service_policy.node_secrets.roles == tolist(["SecretsReader"]) && ibm_iam_service_policy.node_secrets.resources[0].resource_type == "secret-group" && ibm_iam_service_policy.node_secrets.resources[0].resource == "bbbbbbbb-0000-0000-0000-000000000001"
    error_message = "The node identity reads the controller secret group and no other."
  }

  assert {
    condition     = ibm_iam_service_policy.node_logs.roles == tolist(["Sender"]) && ibm_iam_service_policy.node_logs.resources[0].service == "logs" && ibm_iam_service_policy.node_logs.resources[0].resource_instance_id == "77777777-2222-3333-4444-555555555555"
    error_message = "The node identity holds Sender on the given Cloud Logs instance and no other."
  }
}

run "user_data_holds_one_credential" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : length(regexall("mock-node-api-key", script)) == 1 && can(regex("function get_iam_token \\{[^}]*\ndata-urlencode = \"apikey=mock-node-api-key\"\n", script))])
    error_message = "The node API key appears once, in the token request, and never in a URL."
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : !strcontains(script, "MockDatabaseAdminPassword01") && !strcontains(script, "MockDatabaseUserPassword01") && !strcontains(script, "mock-api-key")])
    error_message = "No database password or key-service API key may be in user data: the node reads them from Secrets Manager."
  }
}

run "database_is_private_and_admits_the_vpc_only" {
  command = apply

  assert {
    condition     = ibm_database.boundary.service_endpoints == "private" && ibm_database.boundary.service == "databases-for-postgresql"
    error_message = "The database has a private endpoint only."
  }

  assert {
    condition     = sort([for entry in ibm_database.boundary.allowlist : entry.address]) == tolist(["10.16.0.1/32", "10.16.0.2/32", "10.16.0.3/32"]) && length(distinct([for entry in ibm_database.boundary.allowlist : entry.description])) == 3
    error_message = "The allow-list holds the VPC's service endpoint source addresses, each with its own description."
  }

  assert {
    condition     = one(ibm_database.boundary.users).name == "boundary"
    error_message = "The controllers have their own database user."
  }
}

run "controller_connects_as_its_own_user" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : strcontains(script, "url           = \"file://$BOUNDARY_DIR_CONFIG/database-url\"") && strcontains(script, "migration_url = \"file://$BOUNDARY_DIR_CONFIG/database-migration-url\"") && can(regex("printf 'postgresql://%s:%s@%s:%s/%s\\?%s' \"boundary\" ", script))])
    error_message = "The controller's URL uses its own user and is read from a file; admin is the migration URL only."
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : strcontains(script, "sslmode=verify-full")])
    error_message = "The database connection verifies the server's certificate."
  }
}

run "privileges_are_granted_before_init_under_a_lock" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : can(regex("(?s)\n  grant_database_privileges\n.*\n  init_boundary_db\n.*\n  start_enable_boundary\n.*\n  wait_for_health \\|\\| exit_script 1\n", script))])
    error_message = "Privileges first, then init, then start, then the health gate."
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : can(regex("begin;\nselect pg_advisory_xact_lock\\(hashtext\\('boundary default privileges'\\)\\);\n", script)) && strcontains(script, "alter default privileges in schema public grant select, insert, update, delete on tables to \"ibm-cloud-base-user\";")])
    error_message = "Default privileges are set in one transaction that takes an advisory lock first."
  }
}

run "database_command_output_stays_on_the_node" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : strcontains(script, "-config $BOUNDARY_CONFIG_PATH > \"$BOUNDARY_DIR_DATABASE_LOGS/init.log\" 2>&1 || init_exit=$?") && strcontains(script, "chmod 700 $BOUNDARY_DIR_DATABASE_LOGS") && strcontains(script, "\nBOUNDARY_DIR_DATABASE_LOGS=\"/var/log/boundary-database\"\n") && strcontains(script, "\nBOUNDARY_DIR_LOGS=\"/var/log/boundary\"\n") && length(regexall("/init\\.log", script)) == 2])
    error_message = "Init output goes to a root-only directory: Boundary prints the database URL when it cannot connect."
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : strcontains(script, "Path              $LOGFILE,$MAINTENANCE_LOGFILE,$BOUNDARY_DIR_LOGS/*.log\n") && length(regexall("\\[INPUT\\]\n  Name              tail\n", script)) == 1 && length(regexall("\\[INPUT\\]", script)) == 1 && can(regex("Name    grep\n  Match   \\*\n  Exclude log postgresql://", script))])
    error_message = "The agent reads the startup log and the event directory through one file input, and drops any record holding a database URL."
  }
}

run "logs_go_to_cloud_logs" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : can(regex("Target_Host         77777777-2222-3333-4444-555555555555\\.ingress\\.private\\.eu-gb\\.logs\\.cloud\\.ibm\\.com\n  Target_Port         3443", script)) && can(regex("sha256sum -c \"\\$package\\.sha256\"\\)\n  if", script))])
    error_message = "The agent's package is checked and it sends to the instance's private ingestion endpoint."
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : can(regex("(?s)\n  install_logs_agent \"\\$OS_DISTRO\"\n.*\n  checksum_verify ", script))])
    error_message = "The log agent is installed before the binary, the secrets and the database are handled."
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : length(regexall("rotate_bytes     = 104857600\n      rotate_duration  = \"24h\"\n      rotate_max_files = ", script)) == 2])
    error_message = "Both event files are bounded by size, by day and by count."
  }
}

run "ssh_accepts_keys_only" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : can(regex("00-key-only\\.conf <<EOF\nPasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin prohibit-password\nEOF", script)) && can(regex("  sshd -t\n  systemctl reload-or-restart ssh", script))])
    error_message = "The startup script refuses password logins, checks the setting and reloads sshd."
  }
}

run "no_session_recording_by_default" {
  command = apply

  assert {
    condition     = length(ibm_cos_bucket.session_recording) == 0 && length(ibm_resource_key.session_recording) == 0
    error_message = "Session recording resources are created only on request."
  }
}

run "session_recording" {
  command = apply

  variables {
    enable_session_recording = true
    cos_instance_crn         = "crn:v1:bluemix:public:cloud-object-storage:global:a/0123456789abcdef0123456789abcdef:99999999-8888-7777-6666-555555555555::"
  }

  assert {
    condition     = contains(keys(ibm_kms_key.boundary), "bsr") && contains(keys(ibm_iam_service_policy.kms), "controller-bsr") && !contains(keys(ibm_iam_service_policy.kms), "worker-bsr")
    error_message = "With session recording there is a bsr key, which the controller may use and the worker identity may not."
  }

  assert {
    condition     = ibm_resource_key.session_recording[0].role == "NONE" && ibm_iam_service_policy.session_recording[0].roles == tolist(["Writer"]) && ibm_iam_service_policy.session_recording[0].resources[0].resource_type == "bucket" && ibm_iam_service_policy.session_recording[0].resources[0].resource_instance_id == "99999999-8888-7777-6666-555555555555" && ibm_iam_service_policy.session_recording[0].resources[0].resource == ibm_cos_bucket.session_recording[0].bucket_name && ibm_cos_bucket.session_recording[0].bucket_name != ""
    error_message = "The recording credentials write to one bucket and hold no role on the instance."
  }

  assert {
    condition     = ibm_sm_arbitrary_secret.session_recording_hmac_key[0].secret_group_id == "ffffffff-0000-0000-0000-00000000000b"
    error_message = "The HMAC credentials are kept in the bootstrap group, which no node can read."
  }
}

run "session_recording_requires_an_object_storage_instance" {
  command = plan

  variables {
    enable_session_recording = true
  }

  expect_failures = [var.cos_instance_crn]
}

run "no_dns_records_by_default" {
  command = apply

  assert {
    condition     = length(ibm_dns_resource_record.boundary) == 0 && length(ibm_cis_dns_record.boundary) == 0
    error_message = "DNS records are created only on request."
  }
}

run "proxied_public_record" {
  command = apply

  variables {
    api_lb_is_internal                 = false
    create_boundary_public_dns_record  = true
    boundary_public_dns_record_proxied = true
    cis_instance_crn                   = "crn:v1:bluemix:public:internet-svcs:global:a/0123456789abcdef0123456789abcdef:11111111-2222-3333-4444-555555555555::"
    cis_domain_id                      = "0123456789abcdef0123456789abcdef"
  }

  override_data {
    target = data.ibm_cis_ip_addresses.edge
    values = {
      ipv4_cidrs = ["198.51.100.0/24", "203.0.113.0/24"]
    }
  }

  assert {
    condition     = sort([for r in ibm_is_security_group_rule.api_lb_ingress_443_edge : "${r.remote}:${r.tcp[0].port_min}-${r.tcp[0].port_max}:${r.direction}"]) == tolist(["198.51.100.0/24:443-443:inbound", "203.0.113.0/24:443-443:inbound"]) && length(ibm_is_security_group_rule.api_lb_ingress_443_cidr) == 0
    error_message = "With a proxied record the load balancer admits the edge's ranges on 443 and no other range unless given."
  }

  assert {
    condition     = ibm_cis_dns_record.boundary[0].proxied == true && ibm_cis_dns_record.boundary[0].ttl == 1 && ibm_cis_dns_record.boundary[0].name == "boundary.example.com" && ibm_is_lb.api.type == "public"
    error_message = "A proxied record takes the automatic TTL and points at a public load balancer."
  }
}

run "proxied_record_requires_a_public_load_balancer" {
  command = plan

  variables {
    create_boundary_public_dns_record  = true
    boundary_public_dns_record_proxied = true
    cis_instance_crn                   = "crn:v1:bluemix:public:internet-svcs:global:a/0123456789abcdef0123456789abcdef:11111111-2222-3333-4444-555555555555::"
    cis_domain_id                      = "0123456789abcdef0123456789abcdef"
  }

  expect_failures = [var.boundary_public_dns_record_proxied]
}

run "no_ingress_is_open_by_default" {
  command = apply

  assert {
    condition     = length(ibm_is_security_group_rule.api_lb_ingress_443_cidr) == 0 && length(ibm_is_security_group_rule.api_lb_ingress_443_sg) == 0 && length(ibm_is_security_group_rule.controller_ingress_9201_cidr) == 0 && length(ibm_is_security_group_rule.controller_ingress_9201_sg) == 0 && length(ibm_is_security_group_rule.controller_ingress_ssh_cidr) == 0 && length(ibm_is_security_group_rule.controller_ingress_ssh_sg) == 0
    error_message = "No port is open to anyone until an allow-list is given."
  }

  assert {
    condition     = sort(keys(ibm_is_security_group_rule.controller_ingress_api_lb)) == tolist(["9200", "9203"]) && alltrue([for rule in ibm_is_security_group_rule.controller_ingress_api_lb : rule.remote == local.api_lb_security_group_id])
    error_message = "The API and health ports on the controllers are open to the load balancer's group only."
  }
}

run "secret_reference_rejects_secret_value" {
  command = plan

  variables {
    sm_boundary_database_password_crn = "MockDatabaseAdminPassword01"
  }

  expect_failures = [var.sm_boundary_database_password_crn]
}

run "secrets_must_share_one_secrets_manager_instance" {
  command = plan

  variables {
    sm_boundary_tls_crn = "crn:v1:bluemix:public:secrets-manager:eu-gb:a/0123456789abcdef0123456789abcdef:99999999-2222-3333-4444-555555555555:secret:aaaaaaaa-0000-0000-0000-000000000002"
  }

  expect_failures = [var.sm_boundary_tls_crn]
}

run "cloud_logs_instance_must_be_a_logs_crn" {
  command = plan

  variables {
    cloud_logs_instance_crn = "crn:v1:bluemix:public:kms:eu-gb:a/0123456789abcdef0123456789abcdef:77777777-2222-3333-4444-555555555555::"
  }

  expect_failures = [var.cloud_logs_instance_crn]
}

run "given_image_is_used_without_a_lookup" {
  command = apply

  assert {
    condition     = length(data.ibm_is_images.stock) == 0 && alltrue([for instance in ibm_is_instance.controller : instance.image == var.vm_image_id])
    error_message = "A given image ID is used as it is, with no stock image lookup."
  }
}

run "controllers_have_no_public_address" {
  command = apply

  assert {
    condition     = alltrue([for instance in ibm_is_instance.controller : length(instance.primary_network_interface) == 1 && length(instance.network_interfaces) == 0])
    error_message = "A controller has one interface, on its own subnet, and the module declares no floating IP."
  }
}

run "renewed_certificate_is_fetched_daily" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : strcontains(script, "/api/v2/secrets/aaaaaaaa-0000-0000-0000-000000000002\" > \"$work/secret.json\"") && strcontains(script, "systemctl reload boundary") && strcontains(script, "OnCalendar=daily") && strcontains(script, "systemctl enable --now boundary-tls-refresh.timer")])
    error_message = "A daily timer must fetch the TLS secret and reload Boundary when the certificate has changed."
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : length(regexall("mock-node-api-key", script)) == 1])
    error_message = "The refresh script must take the API key from the node, not from user data."
  }
}

run "ports_open_to_the_given_sources_only" {
  command = apply

  variables {
    cidr_allow_ingress_boundary_443  = ["10.0.9.0/24"]
    sg_allow_ingress_boundary_9201   = ["r018-ingress-workers"]
    cidr_allow_ingress_boundary_9201 = ["10.0.8.0/24"]
    sg_allow_ingress_vm_ssh          = ["r018-bastion"]
  }

  assert {
    condition     = ibm_is_security_group_rule.api_lb_ingress_443_cidr[0].remote == "10.0.9.0/24" && ibm_is_security_group_rule.api_lb_ingress_443_cidr[0].tcp[0].port_min == 443 && ibm_is_security_group_rule.api_lb_ingress_443_cidr[0].tcp[0].port_max == 443 && ibm_is_security_group_rule.api_lb_ingress_443_cidr[0].group == local.api_lb_security_group_id
    error_message = "443 opens on the load balancer's group to the given ranges."
  }

  assert {
    condition     = ibm_is_security_group_rule.controller_ingress_9201_sg[0].remote == "r018-ingress-workers" && ibm_is_security_group_rule.controller_ingress_9201_sg[0].tcp[0].port_min == 9201 && ibm_is_security_group_rule.controller_ingress_9201_sg[0].tcp[0].port_max == 9201 && ibm_is_security_group_rule.controller_ingress_9201_cidr[0].remote == "10.0.8.0/24" && ibm_is_security_group_rule.controller_ingress_9201_cidr[0].tcp[0].port_min == 9201 && ibm_is_security_group_rule.controller_ingress_9201_cidr[0].tcp[0].port_max == 9201
    error_message = "The cluster port opens on 9201 alone to the given group and ranges."
  }

  assert {
    condition     = ibm_is_security_group_rule.controller_ingress_ssh_sg[0].remote == "r018-bastion" && ibm_is_security_group_rule.controller_ingress_ssh_sg[0].tcp[0].port_min == 22 && ibm_is_security_group_rule.controller_ingress_ssh_sg[0].tcp[0].port_max == 22 && length(ibm_is_security_group_rule.controller_ingress_ssh_cidr) == 0
    error_message = "SSH opens on 22 alone to the given group."
  }

  assert {
    condition     = alltrue([for port, rule in ibm_is_security_group_rule.controller_ingress_api_lb : rule.tcp[0].port_min == tonumber(port) && rule.tcp[0].port_max == tonumber(port)])
    error_message = "The load balancer reaches the controllers on 9200 and 9203 alone."
  }
}

run "private_dns_record" {
  command = apply

  variables {
    create_boundary_dns_record = true
    dns_services_instance_guid = "12345678-0000-0000-0000-000000000001"
    dns_zone_id                = "example.com:12345678-0000-0000-0000-000000000002"
  }

  assert {
    condition     = ibm_dns_resource_record.boundary[0].type == "CNAME" && ibm_dns_resource_record.boundary[0].name == "boundary.example.com" && ibm_dns_resource_record.boundary[0].rdata == "mock-eu-gb.lb.appdomain.cloud" && length(ibm_cis_dns_record.boundary) == 0
    error_message = "The private record is a CNAME from the Boundary name to the load balancer."
  }
}

run "controllers_must_not_connect_as_admin" {
  command = plan

  variables {
    boundary_database_user = "admin"
  }

  expect_failures = [var.boundary_database_user]
}

run "a_failed_privilege_step_leaves_no_password_copies" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : can(regex("(?s)<<EOF \\|\\| psql_exit=\\$\\?\n.*\ncommit;\nEOF\n  # [^\n]*\n  rm -f \"\\$BOUNDARY_DIR_CONFIG/database-admin-password\" \"\\$BOUNDARY_DIR_CONFIG/database-user-password\" \"\\$BOUNDARY_DIR_CONFIG/kms-api-key\"\n  if \\[\\[ \\$psql_exit -ne 0 \\]\\]; then\n    log \"ERROR\" [^\n]*\n    exit_script 1\n", script))])
    error_message = "The password and key copies are removed whether or not the privilege step succeeds, and a failure is logged and ends the script."
  }
}

run "database_user_password_comes_from_secrets_manager" {
  command = apply

  assert {
    condition     = data.ibm_sm_arbitrary_secret.database_user_password.secret_id == "aaaaaaaa-0000-0000-0000-000000000004" && nonsensitive(one(ibm_database.boundary.users).password) == "MockDatabaseUserPassword01" && nonsensitive(ibm_database.boundary.adminpassword) == "MockDatabaseAdminPassword01"
    error_message = "The database user is created with the password read from the given secret."
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : strcontains(script, "retrieve_secret_from_sm \"aaaaaaaa-0000-0000-0000-000000000004\" \"payload\" \"$BOUNDARY_DIR_CONFIG/database-user-password\"")])
    error_message = "Each controller reads the same secret for its own connection."
  }
}

run "database_user_password_reference_rejects_a_value" {
  command = plan

  variables {
    sm_boundary_database_user_password_crn = "MockDatabaseUserPassword01"
  }

  expect_failures = [var.sm_boundary_database_user_password_crn]
}

run "given_security_groups_are_used" {
  command = apply

  variables {
    controller_security_group_id   = "r018-given-controllers"
    api_lb_security_group_id       = "r018-given-api-lb"
    sg_allow_ingress_boundary_9201 = ["r018-ingress-workers"]
  }

  assert {
    condition     = length(ibm_is_security_group.controller) == 0 && length(ibm_is_security_group.api_lb) == 0
    error_message = "No security group is created when both are given."
  }

  assert {
    condition     = alltrue([for instance in ibm_is_instance.controller : one(instance.primary_network_interface).security_groups == toset(["r018-given-controllers"])]) && ibm_is_lb.api.security_groups == toset(["r018-given-api-lb"]) && ibm_is_security_group_rule.controller_ingress_9201_sg[0].group == "r018-given-controllers" && alltrue([for rule in ibm_is_security_group_rule.controller_ingress_api_lb : rule.group == "r018-given-controllers" && rule.remote == "r018-given-api-lb"])
    error_message = "The controllers, the load balancer and the rules use the given groups."
  }
}

run "security_groups_are_created_when_none_is_given" {
  command = apply

  assert {
    condition     = length(ibm_is_security_group.controller) == 1 && length(ibm_is_security_group.api_lb) == 1
    error_message = "With no group given the module creates its own."
  }
}

run "workers_settings_are_handed_over_in_the_worker_secret_group" {
  command = apply

  assert {
    condition     = ibm_sm_arbitrary_secret.worker_config.secret_group_id == "ffffffff-0000-0000-0000-00000000000a" && ibm_sm_arbitrary_secret.worker_config.name == "test-boundary-worker-config"
    error_message = "The workers' settings are one secret in the worker group, named after the group."
  }

  assert {
    condition = jsondecode(nonsensitive(ibm_sm_arbitrary_secret.worker_config.payload)) == {
      controller_cluster_addresses   = ["10.0.1.10", "10.0.17.10", "10.0.33.10"]
      key_protect_instance_guid      = "cccccccc-0000-0000-0000-000000000001"
      key_protect_endpoint           = "https://mock-instance.api.private.eu-gb.kms.appdomain.cloud"
      key_protect_worker_auth_key_id = "mock-key-worker-auth"
      kms_api_key_secret_id          = "eeeeeeee-0000-0000-0000-000000000001"
    }
    error_message = "The secret holds the controllers' addresses, the key references and the ID of the worker key's API key secret, and no credential."
  }

  assert {
    condition     = !strcontains(nonsensitive(ibm_sm_arbitrary_secret.worker_config.payload), "mock-api-key")
    error_message = "No API key is in the settings secret."
  }
}

run "worker_secret_group_must_not_be_the_controllers" {
  command = plan

  variables {
    sm_boundary_worker_secret_group_id = "bbbbbbbb-0000-0000-0000-000000000001"
  }

  expect_failures = [var.sm_boundary_worker_secret_group_id]
}

run "renewed_certificate_must_match_its_key" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : can(regex("-checkend 86400\n# [^\n]*\n\\[\\[ \"\\$\\(openssl x509 -in \"\\$work/cert\\.pem\" -noout -pubkey \\| openssl sha256\\)\" == \"\\$\\(openssl pkey -in \"\\$work/key\\.pem\" -pubout \\| openssl sha256\\)\" \\]\\]\ninstall ", script))])
    error_message = "The refresh must compare the certificate's public key with the private key before installing either."
  }
}

run "database_is_encrypted_with_the_given_key" {
  command = apply

  variables {
    database_kms_key_crn = "crn:v1:bluemix:public:kms:eu-gb:a/0123456789abcdef0123456789abcdef:cccccccc-0000-0000-0000-000000000009:key:dddddddd-0000-0000-0000-000000000009"
  }

  assert {
    condition     = ibm_database.boundary.key_protect_key == var.database_kms_key_crn
    error_message = "The database must use the given key."
  }
}

run "auth_token_lifetime" {
  command = apply

  variables {
    boundary_auth_token_time_to_live = "8h"
  }

  assert {
    condition     = alltrue([for script in local.user_data_rendered : length(regexall("controller \\{[^}]*auth_token_time_to_live = \"8h\"", script)) == 1])
    error_message = "The sign-in lifetime is set in the controller stanza of every controller."
  }
}

run "auth_token_lifetime_default_is_boundarys" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : !strcontains(script, "auth_token_time_to_live")])
    error_message = "Without the input the setting is absent, so Boundary's default applies."
  }
}

run "auth_token_lifetime_rejects_a_bare_number" {
  command = plan

  variables {
    boundary_auth_token_time_to_live = "8"
  }

  expect_failures = [var.boundary_auth_token_time_to_live]
}

run "edge_ranges_only_when_proxied" {
  command = plan

  variables {
    api_lb_is_internal                = false
    create_boundary_public_dns_record = true
    cis_instance_crn                  = "crn:v1:bluemix:public:internet-svcs:global:a/0123456789abcdef0123456789abcdef:11111111-2222-3333-4444-555555555555::"
    cis_domain_id                     = "0123456789abcdef0123456789abcdef"
  }

  assert {
    condition     = length(ibm_is_security_group_rule.api_lb_ingress_443_edge) == 0 && length(data.ibm_cis_ip_addresses.edge) == 0
    error_message = "Without a proxied record the edge's ranges are neither read nor admitted."
  }
}

run "timer_output_reaches_the_log_agent" {
  command = apply

  assert {
    condition     = alltrue([for script in local.user_data_rendered : length(regexall("\\nExecStart=/usr/local/sbin/boundary-tls-refresh\\nStandardOutput=append:\\$MAINTENANCE_LOGFILE\\nStandardError=append:\\$MAINTENANCE_LOGFILE\\n", script)) == 1 && length(regexall("\\n  Path +\\$LOGFILE,\\$MAINTENANCE_LOGFILE,", script)) == 1])
    error_message = "The timer's service writes to a file, and the log agent reads it: it does not read the journal."
  }
}
