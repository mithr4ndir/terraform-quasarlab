locals {
  sshkeys = file("~/.ssh/id_rsa.pub")
  vms = {
    command-center1 = {
      template        = "ubuntu-24-04-cloud-init-template"
      username        = var.vm_defaults.username
      password        = var.vm_defaults.password
      memory          = 16384
      cores           = 8
      sockets         = 1
      storage_pool    = "nvme_1tb"
      storage_size    = "250G"
      network_bridge  = var.vm_defaults.network_bridge
      skip_ipv6       = true
      onboot          = true
      full_clone      = true
      hotplug         = "network,disk,usb,memory,cpu"
      ipconfig0       = "ip=192.168.1.88/24,gw=192.168.1.1"
      tags            = "cmd_center,linux"
      # Portable, so the pve/pve2 maintenance windows can live-migrate it
      # across CPU vendors (ansible-quasarlab #309). Takes effect at the next
      # cold boot only: automatic_reboot is false in the module.
      cpu_type        = "x86-64-v3"
      target_node     = "pve2"
      nameserver      = "192.168.1.1"
      searchdomain    = "home.arpa"
    }
  }
}
