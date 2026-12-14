terraform {
  backend "local" {
    path = "/mnt/terraform-state/state/opnsense-stage/terraform.tfstate"
  }
}
