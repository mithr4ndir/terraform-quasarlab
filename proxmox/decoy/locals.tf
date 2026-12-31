# Machine with fake services, set up by ansible-quasarlab roles/decoy.
#
# SECURITY: this repository is public, and a decoy only works while nobody can
# look up which machine it is. Its name and address are in a private file next
# to the state. Do not write them here, in a commit message or a pull request.
locals {
  sshkeys = var.ssh_public_key
  private = yamldecode(file(var.private_file))

  vms = {
    (local.private.name) = {
      template = "ubuntu-24-04-cloud-init-template"
      # By id: pve has two templates with this name (9000 and 9002).
      template_id = 9002
      username    = var.ci_username
      # SECURITY: no password, only the SSH key. Every other VM gets the same
      # cloud-init password, and its hash must not be on a machine that is
      # meant to be attacked.
      password       = null
      memory         = 2048
      cores          = 1
      sockets        = 1
      storage_pool   = "truenas-flash"
      storage_size   = "32G" # the size of the template, it cannot be smaller
      network_bridge = "vmbr0"
      skip_ipv6      = true
      onboot         = true
      full_clone     = true
      hotplug        = "network,disk,usb"
      target_node    = "pve"
      ipconfig0      = "ip=${local.private.address}/24,gw=192.168.1.1"
      nameserver     = "192.168.1.1"
      searchdomain   = "home.arpa"
      tags           = "decoy,linux"
      vga_type       = "std"
      serial_socket  = true
    }
  }
}
