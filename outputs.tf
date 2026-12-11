output "org_policies" {
  description = "Organisation policy constraints set, by Cyber Essentials control."
  value       = var.enable_org_policies ? local.boolean_constraints : {}
}

output "firewall_policy" {
  description = "Hierarchical firewall policy name, if created."
  value       = try(google_compute_firewall_policy.ce[0].name, null)
}

output "patch_deployments" {
  description = "Weekly patch deployment per project."
  value       = { for p, d in google_os_config_patch_deployment.weekly : p => d.name }
}

output "manual_steps" {
  description = "What Terraform cannot do for Cyber Essentials; see docs/control-map.md."
  value = [
    "Cloud Identity or Google Workspace: enforce 2-Step Verification for every user (Admin console, Security, 2-Step Verification).",
    "Separate admin and everyday accounts for people with admin rights; super admins used only for super-admin tasks.",
    "Document every firewall rule open to the internet, with its business need and who approved it.",
    "Malware: Microsoft Defender on Windows VMs; application allow listing on Linux VMs.",
    "Remove or isolate operating systems and software that are out of vendor support.",
    "A joiner/leaver process that removes accounts the day someone leaves.",
  ]
}
