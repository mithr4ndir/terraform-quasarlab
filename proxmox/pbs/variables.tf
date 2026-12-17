variable "pm_user" {
  type = string
}

variable "pm_password" {
  type      = string
  sensitive = true
}

variable "pm_api_url" {
  type = string
}

variable "pm_node" {
  type = string
}

variable "vm_defaults" {
  description = "Default values for VM deployment"
  sensitive   = true
  type = object({
    username       = string
    password       = string
    storage_pool   = string
    storage_size   = string
    network_bridge = string
  })

  default = {
    username       = "ubuntu"
    password       = "changeme"
    # truenas-plugin since 2026-12-15 (ansible-quasarlab
    # docs/upgrades/truenas-plugin-swap.md): truenas-iscsi is retired at gate 8.
    # Only the cloud-init drive was on it (moved at gate 7); disks are in the
    # module's ignore_changes, so this only decides where a re-create puts them.
    # truenas-flash from the tank-split window (ansible-quasarlab
    # docs/upgrades/tank-split.md): the flash NVMe pool. Merge with the window's
    # flag flip, not before: a VM created earlier would ask for a missing storage.
    storage_pool   = "truenas-flash"
    storage_size   = "54784M"
    network_bridge = "vmbr0"
  }
}
