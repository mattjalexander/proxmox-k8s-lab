provider "proxmox" {
  endpoint = var.proxmox_endpoint
  # api_token comes from PROXMOX_VE_API_TOKEN (set by tofu.sh), never an OpenTofu
  # variable, so it cannot end up in plan or state files.
  insecure = true # Proxmox ships a self-signed cert
}
