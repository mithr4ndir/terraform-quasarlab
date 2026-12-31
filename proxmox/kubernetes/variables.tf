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
    # truenas-plugin since 2026-12-15: moved online from truenas-iscsi
    # (ansible-quasarlab docs/upgrades/truenas-plugin-swap.md, gate 5). Disks
    # are in the module's ignore_changes, so this only decides where a
    # re-create puts the disk; the old storage cannot create LUNs on TrueNAS 25.10.
    # truenas-flash from the tank-split window (ansible-quasarlab
    # docs/upgrades/tank-split.md): the flash NVMe pool. Merge with the window's
    # flag flip, not before: a VM created earlier would ask for a missing storage.
    storage_pool   = "truenas-flash"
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
