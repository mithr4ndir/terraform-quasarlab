variable "private_file" {
  description = "YAML file with the name and address of the VM"
  type        = string
  default     = "/mnt/terraform-state/state/decoy/vm.yml"
}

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

variable "ci_username" {
  type      = string
  sensitive = true
}

variable "ssh_public_key" {
  type      = string
  sensitive = true
}
