locals {
  sshkeys = var.ssh_public_key

  vms = {
    wazuh = {
      template       = "ubuntu-24-04-cloud-init-template"
      username       = var.ci_username
      password       = var.ci_password
      memory         = 16384
      cores          = 4
      sockets        = 1
      storage_pool   = var.vm_defaults.storage_pool
      storage_size   = var.vm_defaults.storage_size
      network_bridge = var.vm_defaults.network_bridge
      skip_ipv6      = true
      onboot         = true
      full_clone     = true
      hotplug        = "network,disk,usb,memory,cpu"
      target_node     = "pve2"
      ipconfig0      = "ip=192.168.1.171/24,gw=192.168.1.1"
      tags           = "linux,security"
    }
  }
}
