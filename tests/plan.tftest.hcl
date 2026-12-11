mock_provider "google" {}

run "folder_defaults" {
  command = plan
  variables {
    parent            = "folders/123456789012"
    patch_project_ids = ["prod-1", "prod-2"]
  }
  assert {
    condition     = length(google_org_policy_policy.boolean) == 8
    error_message = "Expected 8 boolean constraints, got ${length(google_org_policy_policy.boolean)}"
  }
  assert {
    condition     = length(google_compute_firewall_policy.ce) == 1 && google_compute_firewall_policy_rule.deny_admin_ports[0].action == "deny"
    error_message = "Folder parent gets the hierarchical firewall policy with a deny rule"
  }
  assert {
    condition     = contains(google_compute_firewall_policy_rule.deny_admin_ports[0].match[0].layer4_configs[0].ports, "3389")
    error_message = "RDP must be blocked from the internet"
  }
  assert {
    condition     = length(google_os_config_patch_deployment.weekly) == 2 && google_os_config_patch_deployment.weekly["prod-1"].recurring_schedule[0].weekly[0].day_of_week == "SUNDAY"
    error_message = "One weekly patch deployment per project"
  }
  assert {
    condition     = length(google_org_policy_policy.allowed_domains) == 0 && length(google_org_policy_policy.no_external_ip) == 0
    error_message = "Domain restriction and external IP denial are opt-in"
  }
}

run "project_parent_has_no_firewall_policy" {
  command = plan
  variables { parent = "projects/my-project" }
  assert {
    condition     = length(google_compute_firewall_policy.ce) == 0
    error_message = "Hierarchical firewall policies need an organisation or folder"
  }
}

run "options_on" {
  command = plan
  variables {
    parent               = "organizations/123456789012"
    deny_vm_external_ips = true
    allowed_customer_ids = ["C01234567"]
    require_shielded_vm  = false
  }
  assert {
    condition     = length(google_org_policy_policy.no_external_ip) == 1 && length(google_org_policy_policy.allowed_domains) == 1 && length(google_org_policy_policy.boolean) == 7
    error_message = "Options should switch their policies on and off"
  }
}
