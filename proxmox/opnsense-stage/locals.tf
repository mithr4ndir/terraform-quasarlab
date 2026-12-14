locals {
  # Both VMs mirror the Protectli FW4B boot path: UEFI (OVMF, Secure Boot keys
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
    # Throwaway VM for the pre-seeded image rehearsal (runbook section 7).
    # Same NIC order as the FW4B: vtnet0 WAN, vtnet1 LAN 192.168.1.250,
    # vtnet2 XFINITY and vtnet3 OPT2 (assigned, disabled, link always down).
    opnsense-ddtest = {
      vmid = 250
      nics = [
        { role = "wan", always_down = false },
        { role = "lan", always_down = false },
        { role = "opt1", always_down = true },
        { role = "opt2", always_down = true },
      ]
      description = "OPNsense pre-seeded image rehearsal, throwaway. LAN 192.168.1.250 (vtnet1), WAN DHCP (vtnet0). DHCP server must stay OFF. Runbook section 7."
    }
  }
}
