provider "proxmox" {
  pm_api_url      = "https://192.168.1.10:8006/api2/json"
  pm_user         = var.pm_user
  pm_password     = var.pm_password
  pm_parallel     = 2
  pm_tls_insecure = true
}

resource "proxmox_vm_qemu" "opnsense" {
  for_each = local.vms

  name        = each.key
  vmid        = each.value.vmid
  target_node = var.pm_node
  description = each.value.description
  # Never let an apply reboot the guest: a change that needs a restart stays
  # pending until the operator reboots it, as in modules/proxmox/vm. Unset, the
  # provider defaults to true, and the #59 apply rebooted 250 and 254
  # (2026-12-16 16:47Z) although its plan showed only the cpu type change.
  automatic_reboot = false
  tags             = "opnsense;staging"

  bios     = "ovmf"
  machine  = "q35"
  qemu_os  = "other"
  agent    = 0
  onboot   = false
  memory   = 2048
  balloon  = 0
  boot     = "order=virtio0"
  vm_state = var.running[each.key] ? "running" : "stopped"

  # No cloud-init: the appliance is configured by its pre-seeded config.xml.
  define_connection_info = false

  efidisk {
    efitype           = "4m"
    storage           = "SSD1"
    pre_enrolled_keys = false
  }

  cpu {
    cores   = 2
    sockets = 1
    # x86-64-v3 like every VM here (modules/proxmox/vm cpu_type): portable
    # between pve (Intel) and pve2 (AMD).
    type = "x86-64-v3"
  }

  disks {
    virtio {
      virtio0 {
        disk {
          storage = "SSD1"
          size    = "16G"
          format  = "raw"
          discard = true
          backup  = false
        }
      }
    }
  }

  dynamic "network" {
    for_each = each.value.nics
    content {
      id        = network.key
      model     = "virtio"
      bridge    = "vmbr0"
      firewall  = false
      link_down = network.value.always_down || !var.links_up[each.key]
    }
  }

  # Console on serial0 for `qm terminal`, as on the FW4B's COM port.
  serial {
    id   = 0
    type = "socket"
  }

  vga {
    type = "serial0"
  }
}
