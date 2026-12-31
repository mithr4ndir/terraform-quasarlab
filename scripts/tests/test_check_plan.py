"""Tests for scripts/check-plan.py: python3 -m unittest discover -s scripts/tests"""

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "check-plan.py"
VM = {
    "name": "vm1", "target_node": "pve", "memory": 4096, "tags": "a;b", "agent": 1, "hastate": "",
    "cpu": [{"cores": 2, "type": "x86-64-v3"}],
    "disks": [{"scsi": [{"scsi0": [{"disk": [{"size": "50G", "storage": "flash"}]}]}]}],
}


def check(actions, before, after, unknown=None):
    change = {"actions": actions, "before": before, "after": after, "after_unknown": unknown or {}}
    plan = {"resource_changes": [{"address": 'module.vms.proxmox_vm_qemu.this["vm1"]', "change": change}]}
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / "plan.json"
        path.write_text(json.dumps(plan))
        done = subprocess.run([sys.executable, str(SCRIPT), str(path)], capture_output=True, text=True, check=False)
    return done.returncode, done.stdout


class CheckPlan(unittest.TestCase):
    def risky(self, word, *args):
        code, out = check(*args)
        self.assertEqual(code, 1, out)
        self.assertIn(word, out)

    def fine(self, *args):
        code, out = check(*args)
        self.assertEqual((code, "OK" in out), (0, True), out)

    def test_no_change(self):
        self.fine(["no-op"], VM, VM)

    def test_provider_defaults_and_tag_order(self):
        self.fine(["update"], VM, {**VM, "agent_timeout": 90, "tags": "b,a", "hastate": None})

    def test_value_known_after_apply(self):
        self.fine(["update"], {**VM, "bios": "seabios"}, {**VM, "bios": None}, {"bios": True})

    def test_delete_replace_and_create(self):
        self.risky("DELETE", ["delete"], VM, None)
        self.risky("REPLACE", ["delete", "create"], VM, VM)
        self.risky("CREATE", ["create"], None, VM)

    def test_move_even_when_the_state_has_no_host(self):
        self.risky("target_node", ["update"], VM, {**VM, "target_node": "pve2"})
        self.risky("target_node", ["update"], {**VM, "target_node": None}, VM)

    def test_removed_setting(self):
        self.risky("hastate", ["update"], {**VM, "hastate": "started"}, {**VM, "hastate": None})
        self.risky("tags", ["update"], VM, {**VM, "tags": None})

    def test_capacity_and_disks(self):
        self.risky("memory", ["update"], VM, {**VM, "memory": 2048})
        self.risky("cpu", ["update"], VM, {**VM, "cpu": [{"cores": 4, "type": "x86-64-v3"}]})
        self.risky("DISKS", ["update"], VM, {**VM, "disks": []})


if __name__ == "__main__":
    unittest.main()
