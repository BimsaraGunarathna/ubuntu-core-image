# Proxmox Provider Configuration

packer {
  required_plugins {
    proxmox = {
      version = ">= 1.1.8"
      source  = "github.com/hashicorp/proxmox"
    }
  }
}

# Proxmox-specific Variables
variable "proxmox_url" {
  type        = string
  default     = "https://your-proxmox-ip:8006/api2/json"
  description = "Proxmox API URL"
}

variable "proxmox_username" {
  type        = string
  default     = "root@pam"
  description = "Proxmox username"
}

variable "proxmox_password" {
  type        = string
  sensitive   = true
  default     = "your-password"
  description = "Proxmox password"
}

variable "proxmox_node" {
  type        = string
  default     = "pve"
  description = "Proxmox node name"
}

variable "proxmox_iso_file" {
  type        = string
  default     = "local:iso/ubuntu-22.04.3-live-server-amd64.iso"
  description = "ISO file path in Proxmox"
}

variable "proxmox_iso_storage_pool" {
  type        = string
  default     = "local"
  description = "Storage pool for ISO"
}

variable "proxmox_vm_storage_pool" {
  type        = string
  default     = "local-lvm"
  description = "Storage pool for VM disk"
}

variable "proxmox_network_bridge" {
  type        = string
  default     = "vmbr0"
  description = "Network bridge"
}

variable "proxmox_insecure_skip_tls" {
  type        = bool
  default     = true
  description = "Skip TLS verification"
}

# Proxmox Source
source "proxmox-iso" "ubuntu" {
  # Proxmox connection
  proxmox_url              = var.proxmox_url
  username                 = var.proxmox_username
  password                 = var.proxmox_password
  node                     = var.proxmox_node
  insecure_skip_tls_verify = var.proxmox_insecure_skip_tls

  # VM settings
  vm_name              = "${var.vm_name}-template"
  template_description = var.vm_description

  # ISO
  iso_file         = var.proxmox_iso_file
  iso_storage_pool = var.proxmox_iso_storage_pool
  unmount_iso      = true

  # VM Hardware
  cores  = var.vm_cores
  memory = var.vm_memory

  scsi_controller = "virtio-scsi-pci"

  disks {
    type         = "scsi"
    disk_size    = var.vm_disk_size
    storage_pool = var.proxmox_vm_storage_pool
    format       = "raw"
  }

  network_adapters {
    model  = "virtio"
    bridge = var.proxmox_network_bridge
  }

  # Cloud-init
  cloud_init              = true
  cloud_init_storage_pool = var.proxmox_vm_storage_pool

  # Boot commands for Ubuntu autoinstall
  boot_command = [
    "<esc><wait>",
    "e<wait>",
    "<down><down><down><end>",
    "<bs><bs><bs><bs><wait>",
    "autoinstall ds=nocloud-net\\;s=http://{{ .HTTPIP }}:{{ .HTTPPort }}/ ---<wait>",
    "<f10><wait>"
  ]
  boot_wait = "5s"

  # HTTP server for autoinstall config
  http_directory = "http"

  # SSH settings
  ssh_username = var.vm_username
  ssh_password = var.vm_password
  ssh_timeout  = var.ssh_timeout
}

# Proxmox Build
build {
  name    = "proxmox"
  sources = ["source.proxmox-iso.ubuntu"]

  # Wait for cloud-init to finish
  provisioner "shell" {
    inline = [
      "while [ ! -f /var/lib/cloud/instance/boot-finished ]; do echo 'Waiting for cloud-init...'; sleep 1; done"
    ]
  }

  # Update and upgrade
  provisioner "shell" {
    inline = [
      "sudo apt-get update",
      "sudo apt-get upgrade -y",
      "sudo apt-get install -y qemu-guest-agent cloud-init ca-certificates curl gnupg",
      "sudo systemctl enable qemu-guest-agent"
    ]
  }

  # Configure SSH for password authentication only (no keys required)
  provisioner "shell" {
    inline = [
      "sudo sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config",
      "sudo sed -i 's/^#*PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config",
      "sudo sed -i 's/^#*ChallengeResponseAuthentication.*/ChallengeResponseAuthentication no/' /etc/ssh/sshd_config",
      "sudo sed -i 's/^#*UsePAM.*/UsePAM yes/' /etc/ssh/sshd_config",
      "sudo systemctl restart sshd",
      "echo 'SSH configured for password authentication'"
    ]
  }

  # Install Docker 22.x
  provisioner "shell" {
    inline = [
      "sudo install -m 0755 -d /etc/apt/keyrings",
      "curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg",
      "sudo chmod a+r /etc/apt/keyrings/docker.gpg",
      "echo \"deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo $VERSION_CODENAME) stable\" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null",
      "sudo apt-get update",
      "sudo apt-cache madison docker-ce | grep '5:22'",
      "sudo apt-get install -y docker-ce=5:22.0.* docker-ce-cli=5:22.0.* containerd.io docker-buildx-plugin docker-compose-plugin",
      "sudo systemctl enable docker",
      "sudo systemctl start docker",
      "sudo usermod -aG docker ${var.vm_username}",
      "sudo docker --version"
    ]
  }

  # Cleanup
  provisioner "shell" {
    inline = [
      "sudo apt-get clean",
      "sudo cloud-init clean",
      "sudo rm -rf /tmp/*",
      "sudo rm -rf /var/tmp/*",
      "sudo sync"
    ]
  }
}
