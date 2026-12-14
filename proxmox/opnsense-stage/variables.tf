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
variable "links_up" {
  type = map(bool)
  default = {
    opnsense-stage  = false
    opnsense-ddtest = true
  }
}

variable "running" {
  type = map(bool)
  default = {
    opnsense-stage  = false
    opnsense-ddtest = true
  }
}
