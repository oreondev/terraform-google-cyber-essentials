# Cyber Essentials v3.3 for Google Cloud: organisation policies and a hierarchical firewall policy on an
# organisation or folder, plus weekly OS patching (VM Manager) in the projects you list.

locals {
  parent_type = split("/", var.parent)[0]
  is_hier     = contains(["organizations", "folders"], local.parent_type)

  boolean_constraints = merge(
    {
      # Firewalls: the default network ships with SSH and RDP open to 0.0.0.0/0.
      "compute.skipDefaultNetworkCreation" = "Firewalls"
      # Secure configuration and user access control
      "compute.requireOsLogin"                          = "User access control"
      "compute.disableSerialPortAccess"                 = "Secure configuration"
      "iam.disableServiceAccountKeyCreation"            = "User access control"
      "iam.automaticIamGrantsForDefaultServiceAccounts" = "User access control"
      "storage.publicAccessPrevention"                  = "Secure configuration"
      "storage.uniformBucketLevelAccess"                = "Secure configuration"
    },
    var.require_shielded_vm ? { "compute.requireShieldedVm" = "Malware protection" } : {},
  )
}

resource "google_org_policy_policy" "boolean" {
  for_each = var.enable_org_policies ? local.boolean_constraints : {}
  name     = "${var.parent}/policies/${each.key}"
  parent   = var.parent

  spec {
    rules {
      enforce = "TRUE"
    }
  }
}

resource "google_org_policy_policy" "no_external_ip" {
  count  = var.enable_org_policies && var.deny_vm_external_ips ? 1 : 0
  name   = "${var.parent}/policies/compute.vmExternalIpAccess"
  parent = var.parent

  spec {
    rules {
      deny_all = "TRUE"
    }
  }
}

resource "google_org_policy_policy" "allowed_domains" {
  count  = var.enable_org_policies && length(var.allowed_customer_ids) > 0 ? 1 : 0
  name   = "${var.parent}/policies/iam.allowedPolicyMemberDomains"
  parent = var.parent

  spec {
    rules {
      values {
        allowed_values = var.allowed_customer_ids
      }
    }
  }
}

# =============================================================== Firewalls: hierarchical policy
# Admin and database ports are closed to the internet for every VPC under the parent. SSH and RDP stay reachable
# through Identity-Aware Proxy (35.235.240.0/20), which requires a signed-in Google identity (and so MFA).

resource "google_compute_firewall_policy" "ce" {
  count       = var.enable_firewall_policy && local.is_hier ? 1 : 0
  parent      = var.parent
  short_name  = var.firewall_policy_name
  description = "Cyber Essentials: no admin or database ports open to the internet; SSH and RDP through IAP only"
}

resource "google_compute_firewall_policy_rule" "iap" {
  count           = length(google_compute_firewall_policy.ce)
  firewall_policy = google_compute_firewall_policy.ce[0].name
  priority        = 1000
  direction       = "INGRESS"
  action          = "goto_next" # defer to the VPC's own rules, which still have to allow it
  description     = "SSH and RDP from Identity-Aware Proxy"
  enable_logging  = false
  match {
    src_ip_ranges = ["35.235.240.0/20"]
    layer4_configs {
      ip_protocol = "tcp"
      ports       = ["22", "3389"]
    }
  }
}

resource "google_compute_firewall_policy_rule" "deny_admin_ports" {
  count           = length(google_compute_firewall_policy.ce)
  firewall_policy = google_compute_firewall_policy.ce[0].name
  priority        = 1100
  direction       = "INGRESS"
  action          = "deny"
  description     = "Admin and database ports from the internet"
  enable_logging  = var.firewall_logging
  match {
    src_ip_ranges = ["0.0.0.0/0"]
    layer4_configs {
      ip_protocol = "tcp"
      ports       = [for p in var.blocked_ports : tostring(p)]
    }
  }
}

resource "google_compute_firewall_policy_association" "ce" {
  count             = length(google_compute_firewall_policy.ce)
  name              = "${var.firewall_policy_name}-association"
  firewall_policy   = google_compute_firewall_policy.ce[0].name
  attachment_target = var.parent
}

# =============================================================== Security update management
# VM Manager patches every VM in the listed projects weekly. Cyber Essentials asks for critical and high-risk
# updates within 14 days of release; a weekly run without an approval delay stays inside that.

resource "google_project_service" "osconfig" {
  for_each           = toset(var.patch_project_ids)
  project            = each.value
  service            = "osconfig.googleapis.com"
  disable_on_destroy = false
}

resource "google_compute_project_metadata_item" "osconfig" {
  for_each = toset(var.patch_project_ids)
  project  = each.value
  key      = "enable-osconfig"
  value    = "TRUE"
}

resource "google_os_config_patch_deployment" "weekly" {
  for_each            = toset(var.patch_project_ids)
  project             = each.value
  patch_deployment_id = "${var.firewall_policy_name}-weekly-patch"
  description         = "Cyber Essentials: weekly OS updates"

  instance_filter {
    all = true
  }

  patch_config {
    reboot_config = "DEFAULT"
    apt {
      type = "DIST"
    }
    yum {
      security = false
    }
    zypper {
      severities = ["critical", "important"]
    }
    windows_update {
      classifications = ["CRITICAL", "SECURITY", "DEFINITION"]
    }
  }

  recurring_schedule {
    time_zone {
      id = var.patch_time_zone
    }
    time_of_day {
      hours   = var.patch_hour
      minutes = 0
    }
    weekly {
      day_of_week = var.patch_day
    }
  }

  rollout {
    mode = "ZONE_BY_ZONE"
    disruption_budget {
      percentage = 25
    }
  }

  depends_on = [google_project_service.osconfig, google_compute_project_metadata_item.osconfig]
}
