# Locals for Proxmox Kubernetes setup, worker and control plane VMs in one vm to save on resources
locals {
  sshkeys = file("~/.ssh/id_rsa.pub")
  vms = {
    k8cluster1 = {
      template        = "ubuntu-24-04-cloud-init-template"
      username        = var.vm_defaults.username
      password        = var.vm_defaults.password
      memory          = 16384
      cores           = 8
      sockets         = 1
      # truenas-plugin since 2026-12-15: moved online from truenas-iscsi
      # (ansible-quasarlab docs/upgrades/truenas-plugin-swap.md, gate 5). Disks
      # are in the module's ignore_changes, so this only decides where a
      # re-create puts the disk; the old storage cannot create LUNs on TrueNAS 25.10.
      # truenas-flash from the tank-split window (ansible-quasarlab
      # docs/upgrades/tank-split.md): the flash NVMe pool. Merge with the window's
      # flag flip, not before: a VM created earlier would ask for a missing storage.
      storage_pool    = "truenas-flash"
      storage_size    = "150G"
      network_bridge  = var.vm_defaults.network_bridge
      skip_ipv6       = true
      onboot          = true
      full_clone      = true
      hotplug         = "network,disk,usb,memory,cpu"
      ipconfig0       = "ip=192.168.1.90/24,gw=192.168.1.1"
      tags            = "k8s,linux"
      target_node     = "pve"
      nameserver      = "192.168.1.1"
      searchdomain    = "home.arpa"
    }
    k8cluster2 = {
      template        = "ubuntu-24-04-cloud-init-template"
      username        = var.vm_defaults.username
      password        = var.vm_defaults.password
      memory          = 16384
      cores           = 8
      sockets         = 1
      # truenas-plugin since 2026-12-15: moved online from truenas-iscsi
      # (ansible-quasarlab docs/upgrades/truenas-plugin-swap.md, gate 5). Disks
      # are in the module's ignore_changes, so this only decides where a
      # re-create puts the disk; the old storage cannot create LUNs on TrueNAS 25.10.
      # truenas-flash from the tank-split window (ansible-quasarlab
      # docs/upgrades/tank-split.md): the flash NVMe pool. Merge with the window's
      # flag flip, not before: a VM created earlier would ask for a missing storage.
      storage_pool    = "truenas-flash"
      storage_size    = "150G"
      network_bridge  = var.vm_defaults.network_bridge
      skip_ipv6       = true
      onboot          = true
      full_clone      = true
      hotplug         = "network,disk,usb,memory,cpu"
      ipconfig0       = "ip=192.168.1.89/24,gw=192.168.1.1"
      tags            = "k8s,linux"
      target_node     = "pve2"
      nameserver      = "192.168.1.1"
      searchdomain    = "home.arpa"
    }
    k8cluster3 = {
      template        = "ubuntu-24-04-cloud-init-template"
      username        = var.vm_defaults.username
      password        = var.vm_defaults.password
      memory          = 16384
      cores           = 8
      sockets         = 1
      # truenas-plugin since 2026-12-15: moved online from truenas-iscsi
      # (ansible-quasarlab docs/upgrades/truenas-plugin-swap.md, gate 5). Disks
      # are in the module's ignore_changes, so this only decides where a
      # re-create puts the disk; the old storage cannot create LUNs on TrueNAS 25.10.
      # truenas-flash from the tank-split window (ansible-quasarlab
      # docs/upgrades/tank-split.md): the flash NVMe pool. Merge with the window's
      # flag flip, not before: a VM created earlier would ask for a missing storage.
      storage_pool    = "truenas-flash"
      storage_size    = "150G"
      network_bridge  = var.vm_defaults.network_bridge
      skip_ipv6       = true
      onboot          = true
      full_clone      = true
      hotplug         = "network,disk,usb,memory,cpu"
      ipconfig0       = "ip=192.168.1.91/24,gw=192.168.1.1"
      tags            = "k8s,linux"
      target_node     = "pve2"
      nameserver      = "192.168.1.1"
      searchdomain    = "home.arpa"
    }
  }
}
