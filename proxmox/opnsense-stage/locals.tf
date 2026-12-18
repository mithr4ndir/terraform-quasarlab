locals {
  # The VM mirrors the Protectli FW4B boot path: UEFI (OVMF, Secure Boot keys
  # NOT enrolled, as the FreeBSD loader is not Microsoft-signed), one 16 GB disk.
  # Every NIC is on vmbr0 (no spare physical NIC, vmbr0 not VLAN aware), so the
  # addresses must never collide with pfSense and the DHCP server must stay off.
  vms = {
    # Staging VM for the role converge (runbook section 4). vtnet0 LAN
    # 192.168.1.254/24, vtnet1 WAN DHCP client, vtnet2 opt1 (XFINITY on the
    # box) assigned and disabled, link always down.
    opnsense-stage = {
      vmid = 254
      nics = [
        { role = "lan", always_down = false },
        { role = "wan", always_down = false },
        { role = "opt1", always_down = true },
      ]
      description = "OPNsense staging, LAN 192.168.1.254 (vtnet0), WAN DHCP (vtnet1), opt1 XFINITY (vtnet2, link always down, so the role's XFINITY gateway has its interface). DHCP server must stay OFF. Runbook: ansible-quasarlab docs/upgrades/opnsense-migration.md section 4."
    }
  }
}
