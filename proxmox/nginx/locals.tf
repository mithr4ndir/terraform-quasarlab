locals {
  sshkeys = file("~/.ssh/id_rsa.pub")
  vms = {
    nginx1 = {
      template        = "ubuntu-24-04-cloud-init-template"
      username        = var.vm_defaults.username
      password        = var.vm_defaults.password
      memory          = 4096
      cores           = 2
      sockets         = 1
      # truenas-plugin since 2026-12-15: moved online from truenas-iscsi
      # (ansible-quasarlab docs/upgrades/truenas-plugin-swap.md, gate 5). Disks
      # are in the module's ignore_changes, so this only decides where a
      # re-create puts the disk; the old storage cannot create LUNs on TrueNAS 25.10.
      # truenas-flash from the tank-split window (ansible-quasarlab
      # docs/upgrades/tank-split.md): the flash NVMe pool. Merge with the window's
      # flag flip, not before: a VM created earlier would ask for a missing storage.
      storage_pool    = "truenas-flash"
      storage_size    = "54784M"
      network_bridge  = var.vm_defaults.network_bridge
      skip_ipv6       = true
      onboot          = true
      full_clone      = true
      hotplug         = "network,disk,usb,memory,cpu"
      ipconfig0       = "ip=192.168.1.92/24,gw=192.168.1.1"
      tags            = "lb,linux"
      target_node     = "pve"
      nameserver      = "192.168.1.1"
      searchdomain    = "home.arpa"
    }
    nginx2 = {
      template        = "ubuntu-24-04-cloud-init-template"
      username        = var.vm_defaults.username
      password        = var.vm_defaults.password
      memory          = 4096
      cores           = 2
      sockets         = 1
      # truenas-plugin since 2026-12-15: moved online from truenas-iscsi
      # (ansible-quasarlab docs/upgrades/truenas-plugin-swap.md, gate 5). Disks
      # are in the module's ignore_changes, so this only decides where a
      # re-create puts the disk; the old storage cannot create LUNs on TrueNAS 25.10.
      # truenas-flash from the tank-split window (ansible-quasarlab
      # docs/upgrades/tank-split.md): the flash NVMe pool. Merge with the window's
      # flag flip, not before: a VM created earlier would ask for a missing storage.
      storage_pool    = "truenas-flash"
      storage_size    = "54784M"
      network_bridge  = var.vm_defaults.network_bridge
      skip_ipv6       = true
      onboot          = true
      full_clone      = true
      hotplug         = "network,disk,usb,memory,cpu"
      ipconfig0       = "ip=192.168.1.93/24,gw=192.168.1.1"
      tags            = "lb,linux"
      # nginx2 was moved to pve2 on 2026-12-12 so the two HAProxy nodes behind
      # 192.168.1.20 no longer share a host. On an imported VM, target_node is
      # added to state on the next apply, and a value that disagrees with where
      # the VM runs is a migration request, not a label (see the module).
      target_node     = "pve2"
      nameserver      = "192.168.1.1"
      searchdomain    = "home.arpa"
    }
  }
}
