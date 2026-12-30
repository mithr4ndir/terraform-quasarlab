#!/usr/bin/env python3
"""Read a saved terraform plan as JSON and refuse the changes that hurt here.

Usage, from a root module directory:

    ../../scripts/tf-cached-secrets.sh plan -out=/tmp/p.tfplan ...
    terraform show -json /tmp/p.tfplan > /tmp/p.json
    ../../scripts/check-plan.py /tmp/p.json        # exit 1 if anything is risky

Why this exists rather than reading the plan. `var.vm_defaults` is marked
sensitive, so a human-readable plan renders the interesting parts as
"(sensitive value)":

    ~ disk {
        ~ size    = (sensitive value)
        ~ storage = (sensitive value)
      }

On 2026-10-03 that hid a plan to shrink command-center1's root disk from 250G to
54784M and to DELETE the 20G node-local etcd disk from all three Kubernetes
control-plane members. Terraform classed every bit of it as an in-place
"update", so "Plan: 0 to add, 0 to destroy" was literally true and told nobody
anything. A second pass on 2026-10-07 found the same shape again: six VMs about
to be switched from static addressing to ip=dhcp, because the module defaults
ipconfig0 to DHCP and three modules did not declare it.

Both were declaration drift, not import damage, and both were invisible in the
output a person actually reads. So: parse the JSON, and fail on

  - any delete or replace, and any new VM
  - any change to the disk set (size, storage, or a disk disappearing)
  - any change to an attribute in RISK, which is the list of things that change
    a running VM's identity, addressing or capacity

A value that appears where the state had none counts as a change. target_node
used to be excused from that, and an apply with it moves the VM.

A plan that only adds provider defaults (agent_timeout, clone_wait and friends)
passes, because those are terraform catching up to its own schema.

Exit status is the point: 0 means the plan is boring, 1 means read it properly.
"""

import json, sys
RISK = ("ipconfig0", "nameserver", "searchdomain", "memory", "cores", "sockets",
        "name", "vmid", "target_node", "onboot", "agent", "cpu", "pci", "network",
        "hotplug", "machine", "bios", "scsihw", "hastate", "hagroup", "vm_state")
def blank(v):
    return v in (None, "", [], {})
def tagset(v):
    # Proxmox stores "a;b", stacks may write "a,b"; the provider compares the
    # sorted set, so this does too.
    return sorted({t for t in (v or "").replace(",", ";").split(";") if t})
def disks(o):
    out = []
    for blk in (o.get("disks") or []):
        for ctrl in ("scsi", "virtio", "sata", "ide"):
            for e in (blk.get(ctrl) or []):
                for slot, v in e.items():
                    for item in (v or []):
                        for x in (item.get("disk") or []):
                            out.append((slot, x.get("size"), x.get("storage")))
    return sorted(out)
d = json.load(open(sys.argv[1])); bad = 0
for rc in d.get("resource_changes", []):
    ch = rc["change"]; acts = ch["actions"]
    b, a = ch.get("before") or {}, ch.get("after") or {}
    name = rc["address"].split('"')[1] if '"' in rc["address"] else rc["address"]
    problems = []
    if "delete" in acts: problems.append("DELETE")
    if "create" in acts: problems.append("REPLACE" if b else "CREATE")
    if disks(b) != disks(a): problems.append(f"DISKS {disks(b)} -> {disks(a)}")
    unknown = ch.get("after_unknown") or {}
    for k in RISK if b and a else ():
        # Unknown until apply is the provider filling in a computed value.
        if b.get(k) != a.get(k) and not (blank(b.get(k)) and blank(a.get(k))) and unknown.get(k) is not True:
            problems.append(f"{k}: {b.get(k)} -> {a.get(k)}")
    # Provider 3.0.2-rc04 dropped Computed from tags, so a stack that leaves
    # them out plans "tags -> null" and an apply strips the inventory groups.
    if b and tagset(b.get("tags")) != tagset(a.get("tags")):
        problems.append(f"tags: {b.get('tags')!r} -> {a.get('tags')!r}")
    bad += bool(problems)
    print(f"  {name:16} {','.join(acts):8} {'OK' if not problems else ' | '.join(problems)}")
sys.exit(1 if bad else 0)
