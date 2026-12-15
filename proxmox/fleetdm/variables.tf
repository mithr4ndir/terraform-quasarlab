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
    # truenas-plugin since 2026-12-15 (ansible-quasarlab
    # docs/upgrades/truenas-plugin-swap.md): truenas-iscsi is retired at gate 8
    # and cannot create LUNs on TrueNAS 25.10. No fleetdm VM exists today.
    storage_pool    = "truenas-plugin"
    network_bridge  = "vmbr0"
  }
}