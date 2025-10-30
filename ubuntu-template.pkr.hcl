packer {
  required_plugins {
    proxmox = {
      version = ">= 1.1.8"
      source  = "github.com/hashicorp/proxmox"
    }
    amazon = {
      version = ">= 1.2.8"
      source  = "github.com/hashicorp/amazon"
    }
  }
}

# Variables for easy customization
variable "proxmox_url" {
  type    = string
  default = "https://your-proxmox-ip:8006/api2/json"
}

variable "proxmox_username" {
  type    = string
  default = "root@pam"
}

variable "proxmox_password" {
  type      = string
  sensitive = true
  default   = "your-password"
}

variable "proxmox_node" {
  type    = string
  default = "pve"
}

variable "vm_username" {
  type    = string
  default = "ubuntu"
  description = "Username for SSH access to the VM"
}

variable "vm_password" {
  type      = string
  sensitive = true
  default   = "ubuntu"
  description = "Password for SSH access to the VM"
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
  description = "AWS region for AMI creation"
}

variable "aws_instance_type" {
  type    = string
  default = "t2.micro"
  description = "AWS instance type for building AMI"
}

variable "aws_source_ami" {
  type    = string
  default = "ami-0c7217cdde317cfec"
  description = "Source AMI for AWS (Ubuntu 22.04 in us-east-1)"
}

source "proxmox-iso" "ubuntu-22-04" {
  # Proxmox connection
  proxmox_url              = var.proxmox_url
  username                 = var.proxmox_username
  password                 = var.proxmox_password
  node                     = var.proxmox_node
  insecure_skip_tls_verify = true

  # VM settings
  vm_name              = "ubuntu-22-04-template"
  template_description = "Ubuntu 22.04 Template - Built with Packer"
  
  # ISO
  iso_file         = "local:iso/ubuntu-22.04.3-live-server-amd64.iso"
  iso_storage_pool = "local"
  unmount_iso      = true

  # VM Hardware
  cores  = 2
  memory = 2048
  
  scsi_controller = "virtio-scsi-pci"

  disks {
    type              = "scsi"
    disk_size         = "20G"
    storage_pool      = "local-lvm"
    format            = "raw"
  }

  network_adapters {
    model  = "virtio"
    bridge = "vmbr0"
  }

  # Cloud-init
  cloud_init              = true
  cloud_init_storage_pool = "local-lvm"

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
  ssh_username = "ubuntu"
  ssh_password = "ubuntu"
  ssh_timeout  = "20m"
}

source "amazon-ebs" "ubuntu-22-04" {
  # AWS settings
  region        = var.aws_region
  instance_type = var.aws_instance_type
  source_ami    = var.aws_source_ami

  # AMI configuration
  ami_name        = "ubuntu-22-04-docker-{{timestamp}}"
  ami_description = "Ubuntu 22.04 with Docker 22 and SSH password auth"

  # SSH settings for AWS
  ssh_username = "ubuntu"
  ssh_password = var.vm_password

  # Temporarily allow password authentication during build
  communicator = "ssh"

  # Tags
  tags = {
    Name          = "Ubuntu 22.04 Docker Template"
    OS            = "Ubuntu 22.04"
    Docker        = "22.x"
    Created       = "{{timestamp}}"
    BuildTool     = "Packer"
  }
}

build {
  sources = [
    "source.proxmox-iso.ubuntu-22-04",
    "source.amazon-ebs.ubuntu-22-04"
  ]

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
      "sudo usermod -aG docker ubuntu",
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