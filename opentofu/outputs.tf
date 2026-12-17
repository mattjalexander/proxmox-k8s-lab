output "all_nodes" {
  value = { for k, v in local.all_nodes : k => "${v.ip}  (${v.role}, vmid ${v.vmid} on ${v.node})" }
}
