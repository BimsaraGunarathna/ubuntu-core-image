terraform {
  required_version = ">= 1.0"
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.50"
    }
  }
}

provider "proxmox" {
  endpoint = var.proxmox_url
  username = var.proxmox_username
  password = var.proxmox_password
  insecure = var.proxmox_insecure

  ssh {
    agent = true
  }
}

# Clone VMs from the Packer-created template
resource "proxmox_virtual_environment_vm" "vm" {
  count = var.vm_count

  name        = "${var.vm_name_prefix}-${count.index + 1}"
  description = "VM created from Packer template - ${var.vm_description}"
  node_name   = var.proxmox_node

  # Clone from template
  clone {
    vm_id = var.template_vm_id
    full  = true
  }

  # VM Resources
  cpu {
    cores   = var.vm_cores
    sockets = 1
    type    = "host"
  }

  memory {
    dedicated = var.vm_memory
  }

  # Network configuration
  network_device {
    bridge = var.vm_network_bridge
    model  = "virtio"
  }

  # Disk configuration
  disk {
    datastore_id = var.vm_disk_datastore
    interface    = "scsi0"
    size         = var.vm_disk_size
    file_format  = "raw"
  }

  # Cloud-init configuration
  initialization {
    ip_config {
      ipv4 {
        address = var.vm_use_dhcp ? "dhcp" : "${var.vm_ip_address_prefix}${count.index + var.vm_ip_start}/${var.vm_ip_netmask}"
        gateway = var.vm_use_dhcp ? null : var.vm_gateway
      }
    }

    user_account {
      username = var.vm_username
      password = var.vm_password
      keys     = var.vm_ssh_keys
    }

    user_data_file_id = var.cloud_init_user_data_file_id != "" ? var.cloud_init_user_data_file_id : null
  }

  # Start VM after creation
  started = var.vm_start_on_create

  # VM Agent
  agent {
    enabled = true
    timeout = "30m"
  }

  # Operating system
  operating_system {
    type = "l26"  # Linux 2.6+ kernel
  }

  # Tags for organization
  tags = concat(
    ["terraform", "docker", "ubuntu-22.04"],
    var.vm_tags
  )

  lifecycle {
    ignore_changes = [
      # Ignore changes to tags that might be added manually
      tags,
    ]
  }
}

# Optional: Create a load balancer pool if you're running multiple VMs
locals {
  vm_ips = [
    for vm in proxmox_virtual_environment_vm.vm :
    try(vm.ipv4_addresses[1][0], "pending")
  ]
}
