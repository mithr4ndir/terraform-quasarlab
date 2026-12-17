locals {
  sshkeys = var.ssh_public_key

  # Local LLM host: llama.cpp server, CPU only, on pve.
  #
  # This VM was born on pve2 as a burn-in for the RTX 2080 Ti. The burn-in
  # failed: the card dies with Xid 62 at the onset of any compute load, under
  # Linux in the guest, bare metal on the pve2 host, and Windows (2026-10-15 to
  # 2026-10-16, ansible-quasarlab memory 2026-10-15_rtx2080ti_gpu_failure). On
  # 2026-11-29 the guest was found hung for 42 days with the card attached.
  #
  # So it moved to pve and lost the passthrough. pve is the better CPU
  # inference box: two E5-2678 v3 sockets with four DDR4 channels each, where
  # pve2's 5950X has two. Decode speed on a CPU is memory bandwidth divided by
  # the active weights per token, so eight channels beat sixteen faster cores.
  # Both disks stayed on shared NAS storage, which is what made the move an
  # offline migration rather than a rebuild.
  vms = {
    llm1 = {
      template = "ubuntu-24-04-cloud-init-template"
      # Two templates share that name (9000 and 9002). 9002 is the one built on
      # 2026-09-21 with a real serial0, so pin it by id.
      template_id = 9002
      username    = var.ci_username
      password    = var.ci_password
      # 48 GiB: pve has 128 GiB with 62 GiB committed to other guests, and the
      # host needs headroom for iSCSI and QEMU. gpt-oss-120b is 63 GB on disk,
      # so part of it streams from the model disk through mmap on every token.
      # That is the experiment this VM exists for; measure before growing it.
      memory = 49152
      # One guest NUMA node per host socket (the module sets numa = true), so
      # llama.cpp's --numa distribute has two real nodes to spread over.
      cores   = 12
      sockets = 2
      # NAS storage, like the rest of the fleet: truenas-plugin since 2026-12-15
      # (both disks moved online from truenas-iscsi, ansible-quasarlab
      # docs/upgrades/truenas-plugin-swap.md gate 5). Disks are in the module's
      # ignore_changes, so this only decides where a re-create puts them; the
      # old storage cannot create LUNs on TrueNAS 25.10. Not pve2's local SATA pools:
      # ssd_1 and ssd_2 are single Samsung 860s that each hold a k8s etcd disk
      # (k8cluster2 on ssd_1, k8cluster3 on ssd_2). On 2026-10-15 a sustained
      # ~80 MiB/s PBS seed on ssd_2 pushed pve2 io PSI to 86% and k8cluster3
      # NotReady for 14 minutes, and a 14 GB model download is the same load.
      # llm1 was first created on ssd_1 and recreated here before anything
      # heavy was written. Trade-off accepted: llm1 now goes down with the NAS.
      # truenas-flash from the tank-split window (ansible-quasarlab
      # docs/upgrades/tank-split.md): the flash NVMe pool. Merge with the window's
      # flag flip, not before: a VM created earlier would ask for a missing storage.
      storage_pool = "truenas-flash"
      storage_size = "64G"
      # Model weights. Re-downloadable, so kept out of vzdump; the OS disk
      # stays in.
      # Drift, not changed here: the live data disk (scsi1) is on pve's SSD2
      # (local lvmthin), not on NAS storage. ignore_changes hides it.
      data_disk_pool   = "truenas-iscsi"
      data_disk_size   = "250G"
      data_disk_backup = false
      network_bridge   = var.vm_defaults.network_bridge
      skip_ipv6        = true
      # Nothing unproven attached any more, so it comes back with the node.
      onboot     = true
      full_clone = true
      # No memory hotplug, still: with it the guest boots at 1 GiB static and
      # caps kernel.threads-max (see the module comment). A RAM change here is
      # therefore a cold boot, which is fine for a box that serves one model.
      hotplug = "network,disk,usb,cpu"
      # Kept from the passthrough era so the move does not also change the
      # machine type under an installed guest. Harmless without PCI devices.
      machine = "q35"
      # No passthrough. The 2080 Ti stays bound to vfio-pci on pve2, attached
      # to nothing, until someone with hands pulls it.
      pci_devices = []
      # The emulated display stays: the guest was installed with it, and
      # serial0 is what the console actually uses.
      vga_type      = "std"
      serial_socket = true
      target_node   = "pve"
      # Confirmed outside the pfSense DHCP pool by the owner on 2026-10-15.
      ipconfig0 = "ip=192.168.1.180/24,gw=192.168.1.1"
      # No `gpu` tag: the dynamic inventory turns tags into groups, and this
      # host must not land in anything that assumes a GPU.
      tags = "linux,llm"
    }
  }
}
