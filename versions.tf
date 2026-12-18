terraform {
  required_version = ">= 1.6"

  # State lives outside the git tree; tofu.sh supplies the path via
  # TF_CLI_ARGS_init="-backend-config=path=$LAB_STATE/terraform.tfstate".
  backend "local" {}

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = ">= 0.66" # exact version pinned by .terraform.lock.hcl - commit that file
    }
  }
}
