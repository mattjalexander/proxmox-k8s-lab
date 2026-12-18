resource "local_file" "ansible_inventory" {
  content = templatefile("${path.module}/templates/inventory.ini.tftpl", {
    vms = local.nodes
  })
  filename = var.inventory_path
}
