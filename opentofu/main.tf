locals {
  # One place to size/place every node. Edit here, re-apply -- RAM/cores change in place,
  # disk grows only (never shrink). memory is MiB. Templates: 9000 on alpharius, 9001 on omegon.
  k8s_nodes = {
    "k8s-cp-1" = { vmid = 110, node = "alpharius", template = 9000, role = "control-plane", cores = 4, memory = 8192, disk = 40, ip = "192.168.3.110" }
    "k8s-w-1"  = { vmid = 111, node = "alpharius", template = 9000, role = "worker", cores = 4, memory = 12288, disk = 60, ip = "192.168.3.111" }
    "k8s-w-2"  = { vmid = 112, node = "omegon", template = 9001, role = "worker", cores = 4, memory = 12288, disk = 60, ip = "192.168.3.112" }
  }

  buns_nodes = {
    "buns-2" = { vmid = 331, node = "alpharius", template = 9000, role = "buns", cores = 2, memory = 2048, disk = 16, ip = "192.168.3.31" }
    "buns-3" = { vmid = 332, node = "omegon", template = 9001, role = "buns", cores = 2, memory = 2048, disk = 16, ip = "192.168.3.32", protect = true }
    "buns-4" = { vmid = 333, node = "alpharius", template = 9000, role = "buns", cores = 2, memory = 2048, disk = 16, ip = "192.168.3.33" }
  }

  shalaxi_nodes = {
    "shalaxi" = { vmid = 322, node = "alpharius", template = 9000, role = "shalaxi", cores = 2, memory = 2048, disk = 16, ip = "192.168.3.22" }
  }
  
  opsboxen_nodes = {
     "opsboxi-1" = { vmid = 101, node = "alpharius", template = 9000, role = "opsboxen", cores = 4, memory = 4096, disk = 32, ip = "192.168.3.11"}
  }

  unprotected_nodes = merge(local.k8s_nodes)

  # shalaxi is protected bc it's the keeper of the CA that validates new hosts are authentic & a trust boundary,
  #    as as being the future home to tf runs.
  # buns are protected bc a restart needs a manual unsealing anyways. you need to know you're buying into that
  #    extra step when you destroy them.
  # opsboxen are protected bc of vibes, i'm not comfortable yet it being blown away, mostly bc of the state and tf runner status.
  protected_nodes = merge(local.shalaxi_nodes, local.buns_nodes, local.opsboxen_nodes)
  all_nodes = merge(local.shalaxi_nodes, local.buns_nodes, local.opsboxen_nodes, local.k8s_nodes)
}


resource "proxmox_virtual_environment_vm" "unprotected_nodes" {
  for_each = local.unprotected_nodes

  #
  # What's different? unprotected nodes are allowed to be destroyed
  #
  protection = false                    # proxmox api
  lifecycle { prevent_destroy = false } # tf plan
  
  tags      = ["cattle", each.value.role, "tofu"]

  #
  # everything else below here is the same.
  #
  name      = each.key
  node_name = each.value.node
  vm_id     = each.value.vmid
  on_boot   = true

  clone {
    vm_id = each.value.template # template must live on the same node
    full  = true
  }

  cpu {
    cores = each.value.cores
    type  = "host"
  }
  memory { dedicated = each.value.memory }

  disk {
    datastore_id = "local-lvm"
    interface    = "scsi0" # matches the template's disk
    size         = each.value.disk
  }

  network_device { 
	bridge = "vmbr2"
	vlan_id = 3
  } # LAN bridge -- NOT vmbr0

  # qemu-guest-agent is NOT in the Debian cloud image, so leave the agent OFF for now,
  # or `tofu apply` hangs waiting for the guest to report an IP. Static IPs below
  # mean we don't need it. (Enable later once baked into the template.)
  agent { enabled = false }

  initialization {
    dns {
	servers = ["192.168.3.1"]
    }
    ip_config {
      ipv4 {
        address = "${each.value.ip}/24"
        gateway = var.gateway
      }
    
    }
    user_account {
      username = var.ci_user
      keys     = [trimspace(var.ci_ssh_public_key)]
    }
  }
}

resource "proxmox_virtual_environment_vm" "protected_nodes" {
  for_each = local.protected_nodes

  #
  # What's different? protected nodes are  not allowed to be destroyed, and get the flux ci user in initialization.
  #
  protection =  true                    # proxmox api
  lifecycle { prevent_destroy = true }  # tf plan
  tags      = ["pets", each.value.role, "tofu"]

  #
  # everything else below here is the same.
  #
  name      = each.key
  node_name = each.value.node
  vm_id     = each.value.vmid
  on_boot   = true

  clone {
    vm_id = each.value.template # template must live on the same node
    full  = true
  }

  cpu {
    cores = each.value.cores
    type  = "host"
  }
  memory { dedicated = each.value.memory }

  disk {
    datastore_id = "local-lvm"
    interface    = "scsi0" # matches the template's disk
    size         = each.value.disk
  }

  network_device { 
	bridge = "vmbr2"
	vlan_id = 3
  } # LAN bridge -- NOT vmbr0

  # qemu-guest-agent is NOT in the Debian cloud image, so leave the agent OFF for now,
  # or `tofu apply` hangs waiting for the guest to report an IP. Static IPs below
  # mean we don't need it. (Enable later once baked into the template.)
  agent { enabled = false }

  initialization {
    dns {
	servers = ["192.168.3.1"]
    }
    ip_config {
      ipv4 {
        address = "${each.value.ip}/24"
        gateway = var.gateway
      }
    
    }
    user_account {
      username = var.ci_user # TODO: think more deeply on if shalaxi is okay with the same ci_user as everyone else.
      keys     = [trimspace(var.ci_ssh_public_key)]
    }
  }
}

# TODO: remove these after the first real run. of this refactor. mostly so we can prove this refactor is harmless
moved {
  from = proxmox_virtual_environment_vm.k8s["k8s-cp-1"]
  to = proxmox_virtual_environment_vm.unprotected_nodes["k8s-cp-1"] 
}
moved {
  from = proxmox_virtual_environment_vm.k8s["k8s-w-1"]
  to = proxmox_virtual_environment_vm.unprotected_nodes["k8s-w-1"]
}
moved {
  from = proxmox_virtual_environment_vm.k8s["k8s-w-2"]
  to = proxmox_virtual_environment_vm.unprotected_nodes["k8s-w-2"]
}
