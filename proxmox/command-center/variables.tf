variable "pm_user" {
  type = string
}

variable "pm_password" {
  type      = string
  sensitive = true
}

variable "pm_api_url" {
  type    = string
  default = "https://192.168.1.10:8006/api2/json"
}

variable "pm_node" {
  type    = string
  default = "pve"
}

variable "vm_defaults" {
  description = "Default values for VM deployment"
  sensitive   = true
  type = object({
    username       = string
    storage_pool   = string
    storage_size   = string
    network_bridge = string
  })

  default = {
    username = "ubuntu"
    # truenas-plugin since 2026-12-15 (ansible-quasarlab
    # docs/upgrades/truenas-plugin-swap.md): truenas-iscsi is retired at gate 8.
    # Only the cloud-init drive was on it (moved at gate 7); the root disk is on
    # nvme_1tb, and disks are in the module's ignore_changes.
    # nvme_1tb from the tank-split window (2026-12-17, ansible-quasarlab
    # docs/upgrades/tank-split.md section 5): command-center1 runs the lab's
    # orchestration, so its root disk and its cloud-init drive went back to local
    # nvme_1tb on pve2 instead of the flash pool. It no longer depends on the NAS.
    storage_pool   = "nvme_1tb"
    storage_size   = "54784M"
    network_bridge = "vmbr0"
  }
}

# Cloud-init password for VMs this stack CREATES. No default on purpose: it
# used to be a placeholder committed in vm_defaults, in a public repository
# (terraform-quasarlab#28), so a missing value now fails at plan time instead of
# provisioning a known credential. scripts/tf-cached-secrets.sh exports it as
# TF_VAR_ci_password from op://Infrastructure/Proxmox API, the same field the
# wazuh, authentik and llm stacks already use. The module ignores cipassword on
# existing VMs, so changing it never touches a running guest.
variable "ci_password" {
  type      = string
  sensitive = true
}
