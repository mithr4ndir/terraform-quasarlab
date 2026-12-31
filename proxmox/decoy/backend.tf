terraform {
  backend "local" {
    path = "/mnt/terraform-state/state/decoy/terraform.tfstate"
  }
}
