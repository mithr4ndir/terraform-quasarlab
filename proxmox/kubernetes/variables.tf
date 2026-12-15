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
  sensitive = true
  type = object({
    username        = string
    password        = string
    storage_pool    = string
    storage_size    = string
    network_bridge  = string
  })

  default = {
    username        = "ubuntu"
    password        = "changeme"
    # truenas-plugin since 2026-12-15: moved online from truenas-iscsi
    # (ansible-quasarlab docs/upgrades/truenas-plugin-swap.md, gate 5). Disks
    # are in the module's ignore_changes, so this only decides where a
    # re-create puts the disk; the old storage cannot create LUNs on TrueNAS 25.10.
    storage_pool    = "truenas-plugin"
    storage_size    = "54784M"
    network_bridge  = "vmbr0"
  }
}