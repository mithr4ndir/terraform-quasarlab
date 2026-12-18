# proxmox/opnsense-stage

A throwaway OPNsense VM on pve for the pfSense to OPNsense migration
(ansible-quasarlab `docs/upgrades/opnsense-migration.md`).

| VM | VMID | NICs (all vmbr0) | Purpose |
|---|---|---|---|
| opnsense-stage | 254 | vtnet0 LAN 192.168.1.254/24, vtnet1 WAN DHCP, vtnet2 opt1 always link-down | role converge, config export (section 4) |

It mirrors the Protectli FW4B boot path: OVMF (UEFI) with Secure Boot keys
not enrolled, q35, one 16 GB raw disk, console on serial0 (`qm terminal`).
There is no cloud-init and no installer run by Terraform: the disk is written
from a pre-seeded OPNsense image (see the runbook), which Terraform cannot do.

## Bring-up sequence

Every NIC sits on the production LAN bridge, and a factory-default OPNsense
answers on 192.168.1.1 with a DHCP server. So:

1. Apply with `links_up` and `running` false for the VM (the defaults for a
   new VM). It is created stopped, every NIC `link_down=1`.
2. Write the pre-seeded image to its disk on pve
   (`dd of=$(pvesm path SSD1:vm-<id>-disk-1) conv=sparse`) and compare
   sha256 of the device with the image.
3. `qm start <id>` with links still down; read the serial console and confirm
   the LAN address and that the DHCP server is off.
4. Set `links_up` (and `running`) true for that VM and apply.

Never enable a DHCP server on these VMs.

## Usage

```bash
cd proxmox
../scripts/tf-cached-secrets.sh -chdir=opnsense-stage plan
../scripts/tf-cached-secrets.sh -chdir=opnsense-stage apply
```

opnsense-stage is stopped with its links down (`running` and `links_up` false)
while the physical FW4B spare holds 192.168.1.254. Keep it until the cutover
has held for 7 days, then destroy it: `... -chdir=opnsense-stage destroy`.

opnsense-ddtest (VMID 250, the pre-seeded image rehearsal) was destroyed on
2026-12-18 after the rehearsal was proven on the real FW4B.
