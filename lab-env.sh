# shellcheck shell=bash
# Sourced by tofu.sh and ansible/ansible.sh.
# Everything the tooling generates (state, plans, provider cache, inventory,
# kubeconfig) lives in $LAB_STATE on the opsbox, never in the git tree.
# Back this directory up: it holds the only copy of the OpenTofu state.
LAB_STATE="${LAB_STATE:-$HOME/.local/state/proxmox-k8s-lab}"
export LAB_STATE
mkdir -p "$LAB_STATE"
chmod 700 "$LAB_STATE"
