# terraform-google-cyber-essentials

Cyber Essentials v3.3 for Google Cloud, as Terraform: organisation policies and a hierarchical firewall policy on a folder or organisation, and weekly OS patching with VM Manager.

Cyber Essentials is the UK government-backed certification UK suppliers are most often asked for. Since April 2026 cloud services cannot be excluded from scope, and missing MFA on a cloud service or a critical update older than 14 days is an automatic fail. On Compute Engine the five controls are mostly yours; this module does the parts Terraform can do and lists the rest.

> Guidance, not a certificate. The [control map](docs/control-map.md) explains every choice; your Certification Body has the final word.

## What it sets up

| Control | Resources |
|---|---|
| Firewalls | No default network in new projects; a hierarchical firewall policy that denies SSH, RDP and database ports from the internet for every VPC under the parent, with SSH and RDP allowed through Identity-Aware Proxy. Optional: no external IPs on VMs |
| Secure configuration | No serial port access, no public buckets, uniform bucket-level access |
| Security update management | VM Manager on in the listed projects; a weekly patch deployment for every VM, zone by zone |
| User access control | OS Login required, no service account key creation, no automatic Editor grants to default service accounts. Optional: only your Cloud Identity customer IDs in IAM policies |
| Malware protection | Shielded VM required (Secure Boot, integrity monitoring) |

What Terraform cannot do (2-Step Verification in Cloud Identity or Workspace, separate admin accounts, anti-malware on Windows, allow listing on Linux, documenting firewall rules) is in the `manual_steps` output and the control map.

## Registries

- Terraform Registry: [oreondev/cyber-essentials/google](https://registry.terraform.io/modules/oreondev/cyber-essentials/google)
- OpenTofu Registry: [oreondev/cyber-essentials/google](https://search.opentofu.org/module/oreondev/cyber-essentials/google)

## Usage

```hcl
module "cyber_essentials" {
  source  = "oreondev/cyber-essentials/google"
  version = "~> 0.1"

  parent               = "folders/123456789012" # or organizations/ID
  allowed_customer_ids = ["C01234567"]          # your Cloud Identity customer ID
  patch_project_ids    = ["my-prod-project"]
}
```

The caller needs Organization Policy Administrator and Compute Organization Firewall Policy Admin on the parent, and Project IAM rights plus `roles/osconfig.patchDeploymentAdmin` in the patched projects.

Before applying to an existing folder:
- `iam.disableServiceAccountKeyCreation` stops new keys. CI that downloads keys must move to Workload Identity Federation first.
- The firewall policy denies the listed ports from 0.0.0.0/0 everywhere under the parent. A database or SSH port that is open to the internet on purpose will close.
- The weekly patch run reboots VMs when updates need it. Managed instance groups and VMs you never want rebooted belong in a project you do not list.
- Organisation policies apply to new resources and new changes; they do not fix what already exists. The control map lists the clean-up.

## Tests

`terraform test` runs offline with a mocked Google provider: the constraints set per option, the firewall rules, the patch schedule per project, and parent handling.

## Related

- [terraform-aws-cyber-essentials](https://github.com/oreondev/terraform-aws-cyber-essentials): the same for AWS, with AWS Config evidence.
- [terraform-google-uk-data-residency](https://github.com/oreondev/terraform-google-uk-data-residency) and [terraform-google-project-baseline](https://github.com/oreondev/terraform-google-project-baseline).
- Built by [Oreon IT](https://www.oreonit.com), a Google Cloud partner in London. If you would like your Google Cloud estate reviewed against these controls, see our [Google Cloud audit and support](https://www.oreonit.com/audit-and-support-for-google-cloud-and-firebase/).

## Licence

MIT. See [LICENSE](LICENSE).
