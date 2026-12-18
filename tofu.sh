#!/usr/bin/env bash
set -euo pipefail

# Keep "VAR=$(cmd)" and "export VAR" on separate lines. In "export VAR=$(cmd)" the
# exit status is export's (always 0), so set -e misses a failed cmd (e.g. op not
# signed in) and VAR is silently exported empty. ShellCheck: SC2155.

cd "$(dirname "$0")"
source ./lab-env.sh

# Generated files go to $LAB_STATE, never the git tree.
export TF_DATA_DIR="$LAB_STATE/.terraform"
export TF_CLI_ARGS_init="-backend-config=path=$LAB_STATE/terraform.tfstate"
export TF_CLI_ARGS_plan="-out=$LAB_STATE/tfplan"   # then: ./tofu.sh apply ~/.local/state/proxmox-k8s-lab/tfplan
export TF_VAR_inventory_path="$LAB_STATE/inventory.ini"

# Read by the bpg provider directly. Deliberately NOT a TF_VAR_: OpenTofu writes
# every input variable (sensitive or not) into saved plan files.
PROXMOX_VE_API_TOKEN="$(op read 'op://Homelab/terraform/token')"
export PROXMOX_VE_API_TOKEN

TF_VAR_ci_ssh_public_key="$(cat ~/.ssh/id_ed25519.pub)"
export TF_VAR_ci_ssh_public_key

exec tofu "$@"
