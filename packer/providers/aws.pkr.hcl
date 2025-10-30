# AWS Provider Configuration

packer {
  required_plugins {
    amazon = {
      version = ">= 1.2.8"
      source  = "github.com/hashicorp/amazon"
    }
  }
}

# AWS-specific Variables
variable "aws_region" {
  type        = string
  default     = "us-east-1"
  description = "AWS region for AMI creation"
}

variable "aws_instance_type" {
  type        = string
  default     = "t2.micro"
  description = "AWS instance type for building AMI"
}

variable "aws_source_ami" {
  type        = string
  default     = "ami-0c7217cdde317cfec"
  description = "Source AMI for AWS (Ubuntu 22.04 in us-east-1)"
}

variable "aws_ami_name_prefix" {
  type        = string
  default     = "ubuntu-22-04-docker"
  description = "Prefix for AMI name"
}

variable "aws_ami_description" {
  type        = string
  default     = "Ubuntu 22.04 with Docker 22 and SSH password auth"
  description = "AMI description"
}

# AWS Source
source "amazon-ebs" "ubuntu" {
  # AWS settings
  region        = var.aws_region
  instance_type = var.aws_instance_type
  source_ami    = var.aws_source_ami

  # AMI configuration
  ami_name        = "${var.aws_ami_name_prefix}-{{timestamp}}"
  ami_description = var.aws_ami_description

  # SSH settings for AWS
  ssh_username = var.vm_username
  ssh_password = var.vm_password
  communicator = "ssh"

  # Tags
  tags = {
    Name      = var.vm_name
    OS        = "Ubuntu 22.04"
    Docker    = "22.x"
    Created   = "{{timestamp}}"
    BuildTool = "Packer"
  }
}

# AWS Build
build {
  name    = "aws"
  sources = ["source.amazon-ebs.ubuntu"]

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
      "sudo apt-get install -y cloud-init ca-certificates curl gnupg",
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
