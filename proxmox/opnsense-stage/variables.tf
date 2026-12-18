variable "pm_node" {
  type    = string
  default = "pve"
}

# Credentials below are supplied as TF_VAR_* environment variables by
# scripts/tf-cached-secrets.sh from the ansible-quasarlab 1Password file
# cache. Never put them in a committed file.
variable "pm_user" {
  type      = string
  sensitive = true
}

variable "pm_password" {
  type      = string
  sensitive = true
}

# The wrapper exports these for every module; this one has no cloud-init.
variable "ci_username" {
  type      = string
  sensitive = true
  default   = ""
}

variable "ci_password" {
  type      = string
  sensitive = true
  default   = ""
}

variable "ssh_public_key" {
  type      = string
  sensitive = true
  default   = ""
}

# Per-VM switches for the bring-up sequence (see README.md in this directory):
# links stay down until the serial console shows the pre-seeded LAN address and
# DHCP server off, and the VM stays stopped until its disk has been written.
# opnsense-stage is off with its links down since 2026-12-17: the physical FW4B
# spare now answers on 192.168.1.254, and two hosts on that address would
# break the cutover. Leave both false until the spare has left .254.
variable "links_up" {
  type = map(bool)
  default = {
    opnsense-stage = false
  }
}

variable "running" {
  type = map(bool)
  default = {
    opnsense-stage = false
  }
}
