variable "proxmox_endpoint" {
  type    = string
  default = "https://192.168.1.97:8006/"
}

variable "inventory_path" {
  type        = string # set by tofu.sh to $LAB_STATE/inventory.ini
  description = "Where to render the Ansible inventory (outside the git tree)."
}

variable "gateway" {
  type    = string
  default = "192.168.3.1"
}

variable "ci_user" {
  type    = string
  default = "debian"
}

variable "ci_ssh_public_key" {
  type = string # ~majelix/.ssh/id_ed25519.pub
}
