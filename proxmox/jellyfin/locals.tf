locals {
  sshkeys = file("~/.ssh/id_rsa.pub")
  vms = {
    jellyfin = {
      template        = "ubuntu-24-04-cloud-init-template"
      username        = var.vm_defaults.username
      password        = var.vm_defaults.password
      memory          = 12288
      cores           = 12
      sockets         = 1
      storage_pool    = var.vm_defaults.storage_pool
      storage_size    = var.vm_defaults.storage_size
      network_bridge  = var.vm_defaults.network_bridge
      skip_ipv6       = true
      onboot          = true
      full_clone      = true
      hotplug         = "network,disk,usb,memory,cpu"
      target_node     = "pve2"
      # HA placement is a PVE 9 node-affinity rule (ha-group-gpu-vms), managed
      # by ansible-quasarlab roles/pve/ha; HA groups no longer exist, so no
      # hagroup here. The provider has no rule resource.
      hastate         = "started"
      ipconfig0       = "ip=192.168.1.170/24,gw=192.168.1.1"
      tags            = "linux,media"
    }
  }
}
