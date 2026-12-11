variable "parent" {
  description = "organizations/ID or folders/ID (projects/ID applies the organisation policies only)."
  type        = string
  validation {
    condition     = can(regex("^(organizations|folders|projects)/[a-z0-9-]+$", var.parent))
    error_message = "parent must be organizations/ID, folders/ID or projects/ID."
  }
}

variable "enable_org_policies" {
  description = "Set the organisation policies (default network off, OS Login, no serial port, no service account keys, no public buckets, uniform bucket access)."
  type        = bool
  default     = true
}

variable "deny_vm_external_ips" {
  description = "Deny external IP addresses on VMs (compute.vmExternalIpAccess). Strong, but check load balancers and NAT cover every VM first."
  type        = bool
  default     = false
}

variable "require_shielded_vm" {
  description = "Require Shielded VM images (compute.requireShieldedVm)."
  type        = bool
  default     = true
}

variable "allowed_customer_ids" {
  description = "Cloud Identity / Workspace customer IDs (C0xxxxxxx) allowed in IAM policies (iam.allowedPolicyMemberDomains). Empty leaves it unset."
  type        = list(string)
  default     = []
}

variable "enable_firewall_policy" {
  description = "Create and associate the hierarchical firewall policy (organisation or folder parent only)."
  type        = bool
  default     = true
}

variable "firewall_policy_name" {
  description = "Short name of the firewall policy, also used as a prefix for the patch deployments."
  type        = string
  default     = "cyber-essentials"
}

variable "blocked_ports" {
  description = "TCP ports denied from 0.0.0.0/0 for every VPC under the parent."
  type        = list(number)
  default     = [22, 3389, 3306, 5432, 1433, 6379, 9200, 27017]
}

variable "firewall_logging" {
  description = "Log denied connections (Cloud Logging charges apply)."
  type        = bool
  default     = false
}

variable "patch_project_ids" {
  description = "Projects whose VMs are patched weekly by VM Manager."
  type        = list(string)
  default     = []
}

variable "patch_day" {
  description = "Day of the weekly patch run."
  type        = string
  default     = "SUNDAY"
}

variable "patch_hour" {
  description = "Hour of the weekly patch run, in patch_time_zone."
  type        = number
  default     = 3
}

variable "patch_time_zone" {
  description = "IANA time zone for the patch schedule."
  type        = string
  default     = "Europe/London"
}
