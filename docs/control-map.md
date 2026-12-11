# Cyber Essentials v3.3 on Google Cloud: what this module does, and what it cannot

Source: NCSC, *Cyber Essentials: Requirements for IT Infrastructure v3.3*, effective 27 April 2026. On IaaS (Compute Engine is the document's own example) "the applicant organisation is always responsible for ensuring all controls are implemented", and cloud services "cannot be excluded from scope". This is guidance for preparing an assessment; your Certification Body has the final word.

## Firewalls

| Requirement | Module | You |
|---|---|---|
| "block unauthenticated inbound connections by default" | `compute.skipDefaultNetworkCreation`: new projects no longer get the default network, whose rules open SSH and RDP to 0.0.0.0/0. A hierarchical firewall policy denies admin and database ports from the internet for every VPC under the folder or organisation | Delete the default network in existing projects |
| Admin interfaces not reachable from the internet unless protected by MFA or an IP allow list | SSH and RDP only through Identity-Aware Proxy (35.235.240.0/20), which needs a signed-in Google identity | Grant `roles/iap.tunnelResourceAccessor` only to people who need it |
| Inbound rules approved and documented with the business need | – | Keep firewall rules in Git; the reviewed pull request is the record |
| Optional | `deny_vm_external_ips`: no VM gets a public IP | Put internet-facing services behind a load balancer |

## Secure configuration

| Requirement | Module | You |
|---|---|---|
| Remove unnecessary accounts and default credentials | `iam.disableServiceAccountKeyCreation` (no downloadable keys; use Workload Identity Federation), `iam.automaticIamGrantsForDefaultServiceAccounts` (default service accounts no longer get Editor) | Remove existing service account keys and the Editor grant on default service accounts in old projects |
| Users authenticated before access to data | `storage.publicAccessPrevention`, `storage.uniformBucketLevelAccess` | Serve public files through a load balancer or a separate, documented project |
| Remove unnecessary services | `compute.disableSerialPortAccess` | Minimal images (Container-Optimized OS, Debian, Windows Server Core) |

## Security update management

| Requirement | Module | You |
|---|---|---|
| Critical and high-risk updates (or CVSS v3 7+, or unrated) within 14 days of release; automatic updates where possible | VM Manager turned on in the listed projects and a weekly patch deployment for every VM (apt dist-upgrade, all yum updates, critical and important zypper updates, Windows critical, security and definition updates), rolled out zone by zone | GKE: use a release channel with auto-upgrade; container images: rebuild at least every 14 days. Managed services (Cloud SQL, GKE control plane) are patched by Google |
| Unsupported software removed | – | Replace end-of-life images; VM Manager's OS inventory shows what runs where |

## User access control

| Requirement | Module | You |
|---|---|---|
| "authentication to cloud services must always use MFA" (automatic fail since April 2026) | IAP for SSH/RDP; `compute.requireOsLogin` ties VM logins to Google identities | Enforce 2-Step Verification for every user in Cloud Identity or Google Workspace (Admin console). Terraform cannot set this |
| Accounts only from your organisation | Optional `iam.allowedPolicyMemberDomains` with your customer IDs | – |
| Separate admin accounts; remove accounts no longer needed | – | Separate admin identities; a joiner/leaver checklist; IAM Recommender to remove unused roles |

## Malware protection

| Requirement | Module | You |
|---|---|---|
| Anti-malware (Windows and macOS only) or application allow listing (all devices) | `compute.requireShieldedVm` (Secure Boot and integrity monitoring) helps against boot-level malware but is not one of the two options | Windows VMs: Microsoft Defender Antivirus on, real-time protection. Linux VMs: application allow listing, or containers with read-only root filesystems from images you build. Confirm with your Certification Body |

## Evidence

`terraform output org_policies` lists the constraints by control; the Organization Policies page in the console shows them enforced; VM Manager's patch jobs and OS inventory show updates; the Admin console's 2-Step Verification report shows MFA.
