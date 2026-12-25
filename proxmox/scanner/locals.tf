# Vulnerability scanner (Nuclei, later Nmap and OpenVAS).
#
# SECURITY: its own VM and not command-center1. A scanner downloads community
# checks and parses whatever its targets answer, and command-center1 holds the
# keys to every host. This VM must never get credentials for another one.
locals {
  sshkeys = var.ssh_public_key

  vms = {
    scanner1 = {
      template = "ubuntu-24-04-cloud-init-template"
      # By id: pve has two templates with this name (9000 and 9002).
      template_id    = 9002
      username       = var.ci_username
      password       = var.ci_password
      memory         = 8192
      cores          = 4
      sockets        = 1
      storage_pool   = var.vm_defaults.storage_pool
      storage_size   = "60G"
      network_bridge = var.vm_defaults.network_bridge
      skip_ipv6      = true
      onboot         = true
      full_clone     = true
      hotplug        = "network,disk,usb,memory,cpu"
      target_node    = "pve"
      # Below the DHCP pool, which starts at .50.
      ipconfig0     = "ip=192.168.1.45/24,gw=192.168.1.1"
      nameserver    = "192.168.1.1"
      searchdomain  = "home.arpa"
      tags          = "scanner,linux"
      vga_type      = "std"
      serial_socket = true
    }
  }
}
