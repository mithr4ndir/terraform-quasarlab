provider "proxmox" {
  pm_api_url      = var.proxmox_api_url
  pm_user         = var.proxmox_user
  pm_password     = var.proxmox_password
  pm_parallel     = 5
  pm_tls_insecure = true
}

resource "proxmox_vm_qemu" "this" {
  for_each = var.vms

  name            = each.key
  # Per-VM, falling back to the module-wide node. Only decides where a NEW VM is
  # created: see target_node under ignore_changes below.
  target_node     = coalesce(each.value.target_node, var.pm_node)
  agent           = 1
  # Never let the provider reboot a guest as a side effect of an apply. Three of
  # these VMs are the Kubernetes control plane and are applied from one stack,
  # and the provider walks resources in parallel: on 2026-12-12 the control
  # plane lost quorum twice from reboots that happened together. When a change
  # really needs a reboot, the provider skips it and says so; the operator then
  # reboots guests one at a time with the ansible-quasarlab rolling playbook.
  automatic_reboot = false
  clone           = each.value.template_id == null ? each.value.template : null
  clone_id        = each.value.template_id
  full_clone      = each.value.full_clone
  machine         = each.value.machine
  onboot          = each.value.onboot
  memory          = each.value.memory
  # `memory` stays IN the hotplug string: resizing a VM without a reboot is
  # wanted here. The cost is that PVE then boots the guest with 1 GiB of static
  # RAM and hot-adds the rest, and Linux sizes kernel.threads-max once, during
  # early boot, from what it saw then. A 16 GiB VM therefore starts life with
  # the thread ceilings of a 1 GiB one, which is what killed herdr.service on
  # command-center1 on 2026-09-21.
  #
  # That is repaired in code rather than by giving up hotplug, in three places
  # because the kernel derives three different things from that one number:
  #
  #   kernel.threads-max      ansible-quasarlab vm_baseline, sysctl, fleet-wide
  #   DefaultTasksMax, slice  ansible-quasarlab cmd_center, absolute drop-ins
  #   RLIMIT_NPROC            /etc/security/limits.d, because pam_limits resets
  #                           it after systemd applies the unit's LimitNPROC
  #
  # Verified across a real reboot on 2026-10-02, with memory hotplug enabled:
  # threads-max 130032, DefaultTasksMax 8192, user slice 8192. Only RLIMIT_NPROC
  # came back wrong (3423), which is what the limits.d entry addresses.
  #
  # If a guest ever needs the kernel to size its own ceilings correctly at boot,
  # drop `memory` from its hotplug string and cold boot it. That is a per-VM
  # decision, not the default.
  hotplug         = each.value.hotplug
  skip_ipv6       = each.value.skip_ipv6
  scsihw          = "virtio-scsi-single"
  ciuser          = each.value.username
  cipassword      = each.value.password
  # Off: cloud-init runs the upgrade once per instance-id, and Proxmox issues a
  # new one whenever the generated cloud-init config changes. On 2026-12-12 that
  # ran a full package upgrade on command-center1 and k8cluster2 while they were
  # coming back from a pve2 reboot. unattended_upgrades in ansible-quasarlab
  # owns patching.
  ciupgrade       = false
  sshkeys         = var.sshkeys
  ipconfig0       = each.value.ipconfig0
  nameserver      = each.value.nameserver
  searchdomain    = each.value.searchdomain
  hagroup         = each.value.hagroup
  hastate         = each.value.hastate
  tags            = each.value.tags
  bootdisk        = "scsi0"

  disks {
    scsi {
      scsi0 {
        disk {
          storage    = each.value.storage_pool
          size       = each.value.storage_size
          asyncio    = "io_uring"
          cache      = "writeback"
          discard    = true
          iothread   = true
          # Must stay true: with backup=false the disk is excluded from vzdump,
          # so a backup job still runs green and writes an archive containing
          # no disks. Every VM had this set, which is why the cluster had no
          # usable backups (ansible-quasarlab#173).
          backup     = var.disk_backup
          emulatessd = true
        }
      }
      dynamic "scsi1" {
        for_each = each.value.data_disk_size != null ? [1] : []
        content {
          disk {
            storage    = each.value.data_disk_pool
            size       = each.value.data_disk_size
            asyncio    = "io_uring"
            cache      = "writeback"
            discard    = true
            iothread   = true
            backup     = var.disk_backup && each.value.data_disk_backup
            emulatessd = true
          }
        }
      }
    }
    ide {
      ide2 {
        ignore = true
      }
    }
  }

  cpu { 
    cores          = each.value.cores
    sockets        = each.value.sockets
    numa           = true
    # Per VM, default x86-64-v3. A guest that the maintenance window live-migrates
    # between pve (Intel Xeon E5-2678 v3) and pve2 (AMD Ryzen 9 5950X) needs a
    # model both CPUs provide, or QEMU stops it when flags vanish: see
    # ansible-quasarlab docs/maintenance-windows.md. With automatic_reboot =
    # false above, a change here is written as a PENDING change and the running
    # guest keeps its CPU until the operator cold boots it (qm shutdown + qm
    # start, or qm reboot; a reboot from inside the guest does not apply it).
    type           = each.value.cpu_type
  }

  dynamic "pci" {
    for_each = { for i, d in each.value.pci_devices : i => d }
    content {
      id     = pci.key
      raw_id = pci.value.raw_id
      pcie   = pci.value.pcie
      rombar = pci.value.rombar
    }
  }

  dynamic "vga" {
    for_each = each.value.vga_type == null ? [] : [each.value.vga_type]
    content {
      type = vga.value
    }
  }

  dynamic "serial" {
    for_each = each.value.serial_socket ? [0] : []
    content {
      id   = serial.value
      type = "socket"
    }
  }

  network {
    id = 0
    model  = "virtio"
    bridge = each.value.network_bridge
  }

  # Attributes a running VM cannot report, so an imported resource always
  # differs from config on them, and all three force REPLACEMENT.
  #
  # `clone` and `full_clone` describe how the VM was created. The Proxmox API
  # has no field for either, so import leaves them empty and false, and the
  # declared template name and full_clone = true then read as a change that can
  # only be satisfied by destroying and recreating the VM. On command-center1,
  # which runs the agent fleet and the Ansible control node, a plan said
  # "1 to add, 1 to destroy" immediately after a clean import.
  #
  # `ciuser` and `cipassword` are cloud-init values that only ever apply on
  # first boot (changing them needs a VM recreate anyway), and the API does not
  # return the password at all.
  #
  # `define_connection_info` is a provider-side toggle, not VM state.
  #
  # ignore_changes affects existing resources only, so a VM that Terraform
  # genuinely creates still gets the declared template and full clone.
  lifecycle {
    ignore_changes = [
      # Where a VM runs is decided by the maintenance windows and by HA, which
      # move VMs between hosts. Without this, every move turned into a plan that
      # moves the VM back: three stacks said so on 2026-12-30.
      target_node,
      # The provider only knows on and off. The Kubernetes nodes have
      # "enabled=1,freeze-fs=0", which it reads as off, so an apply would write
      # a plain "1" and drop the freeze-fs setting.
      agent,
      clone,
      # Same reason as clone, and the provider marks it ForceNew: an imported
      # VM has no clone_id in state, so setting template_id on it would plan
      # a destroy and recreate. Found in review of #34.
      clone_id,
      full_clone,
      ciuser,
      cipassword,
      define_connection_info,
      # PVE 8 replaced the legacy bootdisk key with boot: order=..., and does
      # not keep bootdisk on VMs it creates. The provider then reads it back
      # empty and plans "+ bootdisk = scsi0" forever. On llm1 on 2026-10-15
      # applying that diff (alongside vga) rebooted the guest via
      # automatic_reboot. Imported VMs still carry the legacy line, so this is
      # inert for them.
      bootdisk,
      # Disks, until the module can describe the ones these VMs actually have.
      # This block declares exactly one scsi0 disk, and the imported VMs do not
      # match it. Read from a JSON plan on 2026-10-03, because the text plan
      # masks all of it as "(sensitive value)": vm_defaults is sensitive, so a
      # disk shrink is invisible in the human-readable output.
      #
      #   command-center1  250G on nvme_1tb      -> 54784M on truenas-iscsi (truenas-plugin since 2026-12-15, nvme_1tb after tank-split, truenas-flash since 2026-12-29)
      #   k8cluster1       150G + scsi1 20G SSD1 -> 54784M, scsi1 GONE
      #   k8cluster2       150G + scsi1 20G ssd_1 -> 54784M, scsi1 GONE
      #   k8cluster3       150G + scsi1 20G ssd_2 -> 54784M, scsi1 GONE
      #
      # Terraform called all of that an in-place "update", so "0 to destroy"
      # said nothing about it. The provider cannot shrink a disk, and those
      # scsi1 disks are the node-local etcd volumes on all three control-plane
      # members. storage_pool and storage_size are now declared per VM to match
      # reality, so this can be narrowed or removed once the module grows
      # support for additional disks. Tracked separately.
      disks,
    ]
  }
}
