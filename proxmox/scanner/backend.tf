terraform {
  backend "local" {
    path = "/mnt/terraform-state/state/scanner/terraform.tfstate"
  }
}
