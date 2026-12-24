# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Common
#------------------------------------------------------------------------------
variable "friendly_name_prefix" {
  type        = string
  description = "Friendly name prefix used for uniquely naming IBM Cloud resources. This should be unique across all deployments."

  validation {
    condition     = length(var.friendly_name_prefix) > 0 && length(var.friendly_name_prefix) < 17
    error_message = "Friendly name prefix must be between 1 and 16 characters."
  }
}

variable "resource_group_id" {
  type        = string
  description = "ID of the resource group to create resources in."
  nullable    = false
}

variable "resource_tags" {
  type        = list(string)
  description = "List of tags to assign to all resources that accept them. IBM Cloud stores tags in lowercase."
  default     = []

  validation {
    condition     = alltrue([for tag in var.resource_tags : tag == lower(tag)])
    error_message = "Tags must be lowercase."
  }
}

#------------------------------------------------------------------------------
# Prereqs
#------------------------------------------------------------------------------
variable "sm_boundary_license_crn" {
  type        = string
  description = "CRN of the Secrets Manager secret holding the Boundary license file contents."
  nullable    = false

  validation {
    condition     = can(regex("^crn:v1:[a-z0-9-]+:[a-z0-9-]+:secrets-manager:[a-z0-9-]+:a/[0-9a-f]+:[0-9a-f-]+:secret:[0-9a-f-]+$", var.sm_boundary_license_crn))
    error_message = "Value must be the CRN of a Secrets Manager secret, not the secret's value."
  }
}

variable "sm_boundary_tls_crn" {
  type        = string
  description = "CRN of the Secrets Manager imported or public certificate secret holding the Boundary TLS certificate and private key."
  nullable    = false

  validation {
    condition     = can(regex("^crn:v1:[a-z0-9-]+:[a-z0-9-]+:secrets-manager:[a-z0-9-]+:a/[0-9a-f]+:[0-9a-f-]+:secret:[0-9a-f-]+$", var.sm_boundary_tls_crn))
    error_message = "Value must be the CRN of a Secrets Manager secret, not the secret's value."
  }

  validation {
    condition     = try(split(":", var.sm_boundary_tls_crn)[7], null) == try(split(":", var.sm_boundary_license_crn)[7], null)
    error_message = "The Boundary secrets must be in one Secrets Manager instance."
  }
}

variable "sm_boundary_database_password_crn" {
  type        = string
  description = "CRN of the Secrets Manager secret holding the password of the database's `admin` user. The password must be 15 to 32 characters, begin with a letter or number, contain an upper case letter and a number, and have no special characters other than `-` and `_`."
  nullable    = false

  validation {
    condition     = can(regex("^crn:v1:[a-z0-9-]+:[a-z0-9-]+:secrets-manager:[a-z0-9-]+:a/[0-9a-f]+:[0-9a-f-]+:secret:[0-9a-f-]+$", var.sm_boundary_database_password_crn))
    error_message = "Value must be the CRN of a Secrets Manager secret, not the secret's value."
  }

  validation {
    condition     = try(split(":", var.sm_boundary_database_password_crn)[7], null) == try(split(":", var.sm_boundary_license_crn)[7], null)
    error_message = "The Boundary secrets must be in one Secrets Manager instance."
  }
}

variable "sm_boundary_database_user_password_crn" {
  type        = string
  description = "CRN of the Secrets Manager secret holding the password of the database user the controllers connect as. The module creates that user with this password; it follows the same rules as the `admin` password."
  nullable    = false

  validation {
    condition     = can(regex("^crn:v1:[a-z0-9-]+:[a-z0-9-]+:secrets-manager:[a-z0-9-]+:a/[0-9a-f]+:[0-9a-f-]+:secret:[0-9a-f-]+$", var.sm_boundary_database_user_password_crn))
    error_message = "Value must be the CRN of a Secrets Manager secret, not the secret's value."
  }

  validation {
    condition     = try(split(":", var.sm_boundary_database_user_password_crn)[7], null) == try(split(":", var.sm_boundary_license_crn)[7], null)
    error_message = "The Boundary secrets must be in one Secrets Manager instance."
  }
}

variable "sm_boundary_secret_group_id" {
  type        = string
  description = "ID of the Secrets Manager secret group that holds the Boundary secrets. The controllers are given read access to this group, and the key-service API key this module creates for them is stored in it."
  nullable    = false
}

variable "sm_boundary_worker_secret_group_id" {
  type        = string
  description = "ID of the Secrets Manager secret group for the workers' secrets. The module stores there the API key that can use the worker-auth key and the settings a worker needs to join the controllers."

  validation {
    condition     = var.sm_boundary_worker_secret_group_id != var.sm_boundary_secret_group_id
    error_message = "The workers' secret group must not be the controllers': a worker can read everything in its group."
  }
}

variable "additional_package_names" {
  type        = set(string)
  description = "List of additional repository package names to install."
  default     = []
}

#------------------------------------------------------------------------------
# Boundary configuration settings
#------------------------------------------------------------------------------
variable "boundary_fqdn" {
  type        = string
  description = "Fully qualified domain name of the Boundary cluster. This name should resolve to the load balancer and is what clients use to reach the Boundary API."
  nullable    = false
}

variable "boundary_version" {
  type        = string
  description = "Version of Boundary to install."
  default     = "1.2.0+ent"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+\\+ent$", var.boundary_version))
    error_message = "Value must be in the format `X.Y.Z+ent`."
  }
}

variable "boundary_auth_token_time_to_live" {
  type        = string
  description = "Longest time a sign-in to Boundary lasts, as a Go duration such as `8h`. When `null`, Boundary's default of 7 days applies. Signing out of Boundary Desktop does not end the client agent's sign-in."
  default     = null

  validation {
    condition     = var.boundary_auth_token_time_to_live == null ? true : can(regex("^([0-9]+(h|m|s))+$", var.boundary_auth_token_time_to_live))
    error_message = "Value must be a Go duration in hours, minutes and seconds, such as `8h` or `1h30m`."
  }
}

variable "enable_session_recording" {
  type        = bool
  description = "Boolean to enable session recording: a `bsr` key, a Cloud Object Storage bucket and HMAC credentials for it. If `true`, `cos_instance_crn` is also required."
  default     = false
}

variable "cos_instance_crn" {
  type        = string
  description = "CRN of the Cloud Object Storage instance to create the session recording bucket in. Required if `enable_session_recording` is `true`."
  default     = null

  validation {
    condition     = var.enable_session_recording ? var.cos_instance_crn != null : true
    error_message = "Value must be set when `enable_session_recording` is `true`."
  }
}

#------------------------------------------------------------------------------
# Networking
#------------------------------------------------------------------------------
variable "vpc_id" {
  type        = string
  description = "ID of the VPC to deploy Boundary into."
  nullable    = false
}

variable "controller_subnet_ids" {
  type        = list(string)
  description = "List of subnet IDs to use for the Boundary controller instances."
  nullable    = false

  validation {
    condition     = length(var.controller_subnet_ids) > 0
    error_message = "At least one subnet is required."
  }
}

variable "api_lb_subnet_ids" {
  type        = list(string)
  description = "List of subnet IDs to use for the API load balancer. The controllers accept the client address the load balancer reports only from these subnets, so they must not hold controllers."
  nullable    = false

  validation {
    condition     = length(setintersection(var.api_lb_subnet_ids, var.controller_subnet_ids)) == 0
    error_message = "The load balancer subnets must not include a controller subnet."
  }
}

variable "controller_security_group_id" {
  type        = string
  description = "ID of an existing security group for the controllers, to which this module adds its rules. The prereqs module creates one. When `null`, the module creates the group."
  default     = null
}

variable "api_lb_security_group_id" {
  type        = string
  description = "ID of an existing security group for the API load balancer, to which this module adds its rules. The prereqs module creates one. When `null`, the module creates the group."
  default     = null
}

variable "api_lb_is_internal" {
  type        = bool
  description = "Boolean to create an internal (private) API load balancer. When `false` the load balancer is public."
  default     = true
}

variable "cidr_allow_ingress_boundary_443" {
  type        = list(string)
  description = "List of CIDR ranges to allow ingress traffic on port 443 to the API load balancer."
  default     = []
}

variable "sg_allow_ingress_boundary_443" {
  type        = list(string)
  description = "List of security group IDs to allow ingress traffic on port 443 to the API load balancer."
  default     = []
}

variable "cidr_allow_ingress_boundary_9201" {
  type        = list(string)
  description = "List of CIDR ranges to allow ingress traffic on port 9201 to the controllers, for workers."
  default     = []
}

variable "sg_allow_ingress_boundary_9201" {
  type        = list(string)
  description = "List of security group IDs to allow ingress traffic on port 9201 to the controllers, for workers."
  default     = []
}

variable "cidr_allow_ingress_vm_ssh" {
  type        = list(string)
  description = "List of CIDR ranges to allow SSH ingress to the controllers."
  default     = []
}

variable "sg_allow_ingress_vm_ssh" {
  type        = list(string)
  description = "List of security group IDs to allow SSH ingress to the controllers."
  default     = []
}

#------------------------------------------------------------------------------
# DNS
#------------------------------------------------------------------------------
variable "create_boundary_dns_record" {
  type        = bool
  description = "Boolean to create a DNS Services CNAME record for `boundary_fqdn` resolving to the load balancer DNS name. If `true`, `dns_services_instance_guid` and `dns_zone_id` are also required."
  default     = false
}

variable "dns_services_instance_guid" {
  type        = string
  description = "GUID of the DNS Services instance holding the private zone. Required if `create_boundary_dns_record` is `true`."
  default     = null

  validation {
    condition     = var.create_boundary_dns_record ? var.dns_services_instance_guid != null : true
    error_message = "Value must be set when `create_boundary_dns_record` is `true`."
  }
}

variable "dns_zone_id" {
  type        = string
  description = "ID of the DNS Services private zone to create `boundary_fqdn` in. The zone must have the VPC as a permitted network. Required if `create_boundary_dns_record` is `true`."
  default     = null

  validation {
    condition     = var.create_boundary_dns_record ? var.dns_zone_id != null : true
    error_message = "Value must be set when `create_boundary_dns_record` is `true`."
  }
}

variable "create_boundary_public_dns_record" {
  type        = bool
  description = "Boolean to create a Cloud Internet Services CNAME record for `boundary_fqdn` resolving to the load balancer DNS name. If `true`, `cis_instance_crn` and `cis_domain_id` are also required."
  default     = false
}

variable "cis_instance_crn" {
  type        = string
  description = "CRN of the Cloud Internet Services instance holding the public domain. Required if `create_boundary_public_dns_record` is `true`."
  default     = null

  validation {
    condition     = var.create_boundary_public_dns_record ? var.cis_instance_crn != null : true
    error_message = "Value must be set when `create_boundary_public_dns_record` is `true`."
  }
}

variable "cis_domain_id" {
  type        = string
  description = "ID of the Cloud Internet Services domain to create `boundary_fqdn` in. Required if `create_boundary_public_dns_record` is `true`."
  default     = null

  validation {
    condition     = var.create_boundary_public_dns_record ? var.cis_domain_id != null : true
    error_message = "Value must be set when `create_boundary_public_dns_record` is `true`."
  }
}

variable "boundary_public_dns_record_proxied" {
  type        = bool
  description = "Boolean to proxy the public record through Cloud Internet Services. Boundary then records the edge's address as the client's, the nodes need a publicly trusted certificate unless the domain's TLS mode is relaxed, and `api_lb_is_internal` must be `false`."
  default     = false

  validation {
    condition     = var.boundary_public_dns_record_proxied ? !var.api_lb_is_internal : true
    error_message = "`api_lb_is_internal` must be `false` when `boundary_public_dns_record_proxied` is `true`."
  }
}

#------------------------------------------------------------------------------
# Compute
#------------------------------------------------------------------------------
variable "instance_count" {
  type        = number
  description = "Number of Boundary controller instances, spread evenly over `controller_subnet_ids`."
  default     = 3

  validation {
    condition     = var.instance_count > 0 && try(var.instance_count % length(var.controller_subnet_ids) == 0, false)
    error_message = "Value must be a multiple of the number of controller subnets."
  }
}

variable "vm_os_distro" {
  type        = string
  description = "Distribution of the IBM stock image to look up for the controllers when `vm_image_id` is `null`. The newest image of the newest release is used."
  default     = "ubuntu"

  validation {
    condition     = contains(["ubuntu", "rhel"], var.vm_os_distro)
    error_message = "Value must be `ubuntu` or `rhel`."
  }
}

variable "vm_image_id" {
  type        = string
  description = "Image ID for the controllers, in place of the stock image looked up for `vm_os_distro`. Ubuntu and Red Hat Enterprise Linux on amd64 are supported."
  default     = null
}

variable "vm_profile" {
  type        = string
  description = "Instance profile for the controllers."
  default     = "bx2-8x32"
}

variable "vm_boot_disk_configuration" {
  description = "The boot volume configuration to use for the controllers"
  type = object(
    {
      volume_profile = string
      volume_size    = number
    }
  )
  default = {
    volume_profile = "general-purpose"
    volume_size    = 100
  }

  validation {
    condition     = var.vm_boot_disk_configuration.volume_size >= 100 && var.vm_boot_disk_configuration.volume_size <= 250
    error_message = "A boot volume is between 100 and 250 GB."
  }
}

variable "vm_ssh_key_ids" {
  type        = list(string)
  description = "List of SSH key IDs to use for the controllers."
  default     = []
}

variable "vm_volume_encryption_key_crn" {
  type        = string
  description = "CRN of the Key Protect root key to encrypt the boot volumes with. Leave null to use provider-managed encryption."
  default     = null
}

variable "custom_install_template" {
  type        = string
  description = "Filename of a custom install script template to use in place of the built-in startup script. The file must exist within a directory named `./templates` in your current working directory."
  default     = null

  validation {
    condition     = var.custom_install_template != null ? fileexists("${path.cwd}/templates/${var.custom_install_template}") : true
    error_message = "File not found. Ensure the file exists within a directory named `./templates` relative to your current working directory."
  }
}

#------------------------------------------------------------------------------
# Databases for PostgreSQL
#------------------------------------------------------------------------------
variable "boundary_database_version" {
  type        = string
  description = "PostgreSQL major version of the Databases for PostgreSQL deployment."
  default     = "17"
}

variable "boundary_database_user" {
  type        = string
  description = "Name of the database user the controllers connect as. The `admin` user is used only to initialize and migrate the database."
  default     = "boundary"

  validation {
    condition     = var.boundary_database_user != "admin"
    error_message = "The controllers must not connect as `admin`."
  }
}

variable "database_plan" {
  type        = string
  description = "Plan of the Databases for PostgreSQL deployment."
  default     = "standard"
}

variable "database_host_flavor" {
  type        = string
  description = "Host flavor of the Databases for PostgreSQL deployment members."
  default     = "multitenant"
}

variable "database_kms_key_crn" {
  type        = string
  description = "CRN of the Key Protect root key to encrypt the database with. Databases for PostgreSQL must be authorized to use the key. Leave null to use provider-managed encryption."
  default     = null
}

#------------------------------------------------------------------------------
# Key Protect
#------------------------------------------------------------------------------
variable "key_protect_instance_guid" {
  type        = string
  description = "GUID of the Key Protect or Key Protect Dedicated instance to create the Boundary root, recovery, worker-auth and session recording keys in."
  nullable    = false
}

variable "kms_key_force_delete" {
  type        = bool
  description = "Boolean to delete the Boundary keys even when resources are still registered against them."
  default     = false
}

#------------------------------------------------------------------------------
# Logs
#------------------------------------------------------------------------------
variable "cloud_logs_instance_crn" {
  type        = string
  description = "CRN of the IBM Cloud Logs instance the controllers send their startup log, Boundary's events and Boundary's audit events to."
  nullable    = false

  validation {
    condition     = can(regex("^crn:v1:[a-z0-9-]+:[a-z0-9-]+:logs:[a-z0-9-]+:a/[0-9a-f]+:[0-9a-f-]+::$", var.cloud_logs_instance_crn))
    error_message = "Value must be the CRN of an IBM Cloud Logs instance."
  }
}

variable "cloud_logs_agent_version" {
  type        = string
  description = "Version of the IBM Cloud Logs agent to install on the controllers."
  default     = "1.9.2"
}
