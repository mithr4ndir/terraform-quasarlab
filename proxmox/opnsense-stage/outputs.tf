output "vmids" {
  value = { for k, vm in proxmox_vm_qemu.opnsense : k => vm.vmid }
}
