# terraform-quasarlab: QuasarLab Infrastructure

Terraform configurations for provisioning VMs on a 4-node Proxmox cluster. Uses a reusable VM module and 1Password for credential management.

## VMs Managed

Values as declared in each module's `locals.tf`. Host is `target_node`, the host a new VM
is created on. Maintenance windows and HA move running VMs, so a VM can be on another host.
An apply never moves it back.

| VM | Module Path | IP | Cores | RAM | Storage | Host |
|----|------------|-----|-------|-----|---------|------|
| k8cluster1 | `proxmox/kubernetes/` | 192.168.1.90 | 8 | 16 GB | truenas-flash | pve |
| k8cluster2 | `proxmox/kubernetes/` | 192.168.1.89 | 8 | 16 GB | truenas-flash | pve2 |
| k8cluster3 | `proxmox/kubernetes/` | 192.168.1.91 | 8 | 16 GB | truenas-flash | pve2 |
| nginx1 | `proxmox/nginx/` | 192.168.1.92 | 2 | 4 GB | truenas-flash | pve |
| nginx2 | `proxmox/nginx/` | 192.168.1.93 | 2 | 4 GB | truenas-flash | pve2 |
| jellyfin | `proxmox/jellyfin/` | 192.168.1.170 | 12 | 12 GB | truenas-flash | pve2 |
| wazuh | `proxmox/wazuh/` | 192.168.1.171 | 4 | 16 GB | truenas-flash | pve2 |
| authentik | `proxmox/authentik/` | 192.168.1.50 | 2 | 4 GB | truenas-flash | pve2 |
| command-center1 | `proxmox/command-center/` | 192.168.1.88 | 8 | 16 GB | truenas-flash | pve |
| scanner1 | `proxmox/scanner/` | 192.168.1.45 | 4 | 8 GB | truenas-flash | pve |
| llm1 | `proxmox/llm/` | 192.168.1.180 | 24 (2 x 12) | 48 GB | truenas-flash | pve |
| pbs1 | `proxmox/pbs/` | 192.168.1.61 | 4 | 4 GB | SSD1 (local) | pve |
| pbs2 | `proxmox/pbs/` | 192.168.1.62 | 4 | 4 GB | ssd_1 (local) | pve2 |
| (private) | `proxmox/decoy/` | (private) | 1 | 2 GB | truenas-flash | pve |
| fleetdm | `proxmox/fleetdm/` | DHCP | 4 | 8 GB | truenas-flash | not deployed |

## Directory Layout

```
terraform-quasarlab/
├── modules/proxmox/vm/       # Reusable VM module (generic Proxmox VM)
├── proxmox/
│   ├── kubernetes/           # 3-node K8s cluster
│   ├── nginx/                # HA load balancer pair
│   ├── jellyfin/             # Media server
│   ├── wazuh/                # SIEM (credentials via scripts/tf-cached-secrets.sh)
│   ├── authentik/            # Authentik IdP (credentials via scripts/tf-cached-secrets.sh)
│   ├── scanner/              # Vulnerability scanner (credentials via scripts/tf-cached-secrets.sh)
│   ├── llm/                  # CPU inference VM (credentials via scripts/tf-cached-secrets.sh)
│   ├── decoy/                # Machine with fake services (credentials via scripts/tf-cached-secrets.sh)
│   ├── pbs/                  # Two Proxmox Backup Server VMs, one per host
│   ├── command-center/       # Management VM
│   └── fleetdm/              # Fleet device management
```

## Credentials

Every stack takes Proxmox API and cloud-init credentials as `sensitive` input variables. Run them through `scripts/tf-cached-secrets.sh`, which exports `TF_VAR_*` values from the ansible-quasarlab 1Password file cache (`/var/lib/ansible-quasarlab/secrets`, 7 day TTL) and honors its rate-limit kill switch. Every Proxmox VM stack except `decoy` also takes the cloud-init password as the required `ci_password` variable from the same wrapper; there is no committed default, so a plan run without the wrapper fails instead of provisioning a known password (terraform-quasarlab#28). The module ignores `cipassword` on existing VMs, so a new value only reaches VMs created afterwards; rotate it on running guests with Ansible. A plan costs zero 1Password reads while the cache is fresh; `fmt`, `validate` and `init` never load credentials. The source item is `op://Infrastructure/Proxmox API` (override with `PVE_OP_ITEM`). Cache slugs are scoped per item as `tf_<name>.<16 hex chars of sha256 over the item reference>`, so an override never reuses another item's cached credentials; delete the matching `tf_*` files to force a refresh. Do not keep `plan -out` files: they contain variable values.

## State

Terraform state is stored on NFS at `/mnt/terraform-state/state/<module>/terraform.tfstate` (not in git).

The name and address of the `decoy` VM are not in git either. They are in `/mnt/terraform-state/state/decoy/vm.yml`, with the keys `name` and `address`. A plan fails without that file. The VM has no password, so log in with the SSH key.

## Usage

```bash
cd proxmox/wazuh
terraform init
../../scripts/tf-cached-secrets.sh plan
../../scripts/tf-cached-secrets.sh apply
```

Tests for the wrapper: `scripts/tests/test-tf-cached-secrets.sh` (stubs op and terraform, never reads a secret). Tests for the plan checker: `python3 -m unittest discover -s scripts/tests`. `scripts/validate-stacks.sh` validates every stack without credentials.

Provider checksums are in each stack's `.terraform.lock.hcl`. After changing a provider version, refresh them with
`terraform providers lock -platform=linux_amd64 -platform=windows_amd64`.

## Related Repos

| Repository | Purpose |
|------------|---------|
| [ansible-quasarlab](https://github.com/mithr4ndir/ansible-quasarlab) | Post-provisioning configuration for all VMs |
| [k8s-argocd](https://github.com/mithr4ndir/k8s-argocd) | Kubernetes workloads deployed via ArgoCD |
| [observability-quasarlab](https://github.com/mithr4ndir/observability-quasarlab) | Grafana dashboards and monitoring config |
