output "vm_ids" {
  description = "List of VM IDs created"
  value       = proxmox_virtual_environment_vm.vm[*].id
}

output "vm_names" {
  description = "List of VM names created"
  value       = proxmox_virtual_environment_vm.vm[*].name
}

output "vm_ip_addresses" {
  description = "List of VM IP addresses"
  value = [
    for vm in proxmox_virtual_environment_vm.vm :
    try(vm.ipv4_addresses[1][0], "IP pending - check Proxmox UI")
  ]
}

output "ssh_connection_commands" {
  description = "SSH commands to connect to each VM"
  value = [
    for i, vm in proxmox_virtual_environment_vm.vm :
    "ssh ${var.vm_username}@${try(vm.ipv4_addresses[1][0], "<IP-pending>")}  # ${vm.name}"
  ]
}

output "vm_summary" {
  description = "Summary of all created VMs"
  value = [
    for vm in proxmox_virtual_environment_vm.vm : {
      name       = vm.name
      id         = vm.id
      node       = vm.node_name
      ip_address = try(vm.ipv4_addresses[1][0], "IP pending")
      cores      = var.vm_cores
      memory_mb  = var.vm_memory
      disk_gb    = var.vm_disk_size
      started    = vm.started
    }
  ]
}

output "docker_ready" {
  description = "Docker availability message"
  value       = "Docker 22.x is pre-installed and ready to use on all VMs. Run 'docker --version' after SSH to verify."
}
