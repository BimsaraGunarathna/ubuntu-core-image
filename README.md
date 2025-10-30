# Ubuntu 22.04 Packer Template with Docker 22

This Packer template creates Ubuntu 22.04 images with Docker 22 pre-installed and SSH password authentication enabled (no SSH keys required).

## Features

1. **SSH Password Authentication**: Creates VMs that can be accessed via SSH using username/password (no SSH keys required)
2. **Docker 22**: Automatically installs Docker 22.x out of the box
3. **Multi-Platform**: Supports both Proxmox and AWS AMI creation
4. **Modular Structure**: Separated core configuration from cloud provider-specific settings

## Prerequisites

- Packer installed (v1.9.0 or later recommended)
- For Proxmox: Access to a Proxmox server with Ubuntu 22.04 ISO uploaded
- For AWS: AWS credentials configured (via environment variables or AWS CLI)

## Project Structure

This project offers two ways to build images:

1. **Modular Structure** (Recommended) - [packer/](packer/) directory
   - Separated provider configurations
   - Easier to maintain and extend
   - Build only what you need

2. **Legacy Monolithic Template** - [ubuntu-template.pkr.hcl](ubuntu-template.pkr.hcl)
   - Single file configuration
   - Still fully functional
   - Good for simple use cases

See [packer/README.md](packer/README.md) for detailed documentation on the modular structure.

## Quick Start

### Option 1: Modular Structure (Recommended)

**Build for Proxmox**:
```bash
cd packer
packer init providers/proxmox.pkr.hcl
cp providers/proxmox.pkrvars.hcl.example providers/proxmox.pkrvars.hcl
nano providers/proxmox.pkrvars.hcl  # Edit with your values
packer build -var-file="providers/proxmox.pkrvars.hcl" providers/proxmox.pkr.hcl
```

**Build for AWS**:
```bash
cd packer
packer init providers/aws.pkr.hcl
cp providers/aws.pkrvars.hcl.example providers/aws.pkrvars.hcl
nano providers/aws.pkrvars.hcl  # Edit with your values
packer build -var-file="providers/aws.pkrvars.hcl" providers/aws.pkr.hcl
```

### Option 2: Legacy Monolithic Template

**Build for Proxmox**:
```bash
packer init ubuntu-template.pkr.hcl
packer build -only='proxmox-iso.ubuntu-22-04' \
  -var 'proxmox_url=https://your-proxmox:8006/api2/json' \
  -var 'proxmox_username=root@pam' \
  -var 'proxmox_password=your-password' \
  -var 'proxmox_node=pve' \
  ubuntu-template.pkr.hcl
```

**Build for AWS**:
```bash
packer build -only='amazon-ebs.ubuntu-22-04' \
  -var 'aws_region=us-east-1' \
  ubuntu-template.pkr.hcl
```

## Configuration Variables

### Proxmox Variables

- `proxmox_url`: Proxmox API URL (default: `https://your-proxmox-ip:8006/api2/json`)
- `proxmox_username`: Proxmox username (default: `root@pam`)
- `proxmox_password`: Proxmox password
- `proxmox_node`: Proxmox node name (default: `pve`)

### AWS Variables

- `aws_region`: AWS region (default: `us-east-1`)
- `aws_instance_type`: Instance type for building (default: `t2.micro`)
- `aws_source_ami`: Source Ubuntu 22.04 AMI ID (default: `ami-0c7217cdde317cfec` for us-east-1)

### VM Configuration

- `vm_username`: SSH username for the VM (default: `ubuntu`)
- `vm_password`: SSH password for the VM (default: `ubuntu`)

**Note**: Change the default password in production!

## SSH Access

After the image is created, you can SSH into VMs using:

```bash
ssh ubuntu@<vm-ip>
# Enter password: ubuntu (or your custom password)
```

No SSH keys are required!

## What Gets Installed

1. **Base System**: Ubuntu 22.04 LTS
2. **QEMU Guest Agent**: For better VM management (Proxmox)
3. **Cloud-init**: For cloud infrastructure automation
4. **Docker 22.x**: Latest Docker 22 version including:
   - Docker Engine
   - Docker CLI
   - Containerd
   - Docker Buildx Plugin
   - Docker Compose Plugin
5. **SSH Server**: Configured for password authentication

## Using Variables Files

Create a `variables.pkrvars.hcl` file:

```hcl
proxmox_url      = "https://192.168.1.100:8006/api2/json"
proxmox_username = "root@pam"
proxmox_password = "your-secure-password"
proxmox_node     = "pve"
vm_username      = "admin"
vm_password      = "your-vm-password"
aws_region       = "us-west-2"
```

Then build with:

```bash
packer build -var-file="variables.pkrvars.hcl" ubuntu-template.pkr.hcl
```

## Security Notes

1. **Change Default Password**: The default password is `ubuntu`. Always change this in production!
2. **Password Authentication**: This template enables SSH password authentication. No SSH keys are required or configured by default. You can optionally add SSH keys later if desired.
3. **Firewall**: Ensure appropriate firewall rules are in place to protect SSH access.

## Customization

### Change Docker Version

To install a different Docker version, modify line 163 in the template:

```bash
sudo apt-get install -y docker-ce=5:23.0.* docker-ce-cli=5:23.0.* ...
```

### Add Additional Software

Add a new provisioner block in the build section:

```hcl
provisioner "shell" {
  inline = [
    "sudo apt-get install -y your-package"
  ]
}
```

## Troubleshooting

### Proxmox Build Issues

- Ensure the Ubuntu 22.04 ISO is uploaded to your Proxmox server
- Check that the ISO path matches: `local:iso/ubuntu-22.04.3-live-server-amd64.iso`
- Verify network connectivity from Packer to Proxmox

### AWS Build Issues

- Ensure AWS credentials are properly configured
- Verify the source AMI ID is correct for your region
- Check IAM permissions for EC2 operations

### SSH Connection Timeout

- Increase `ssh_timeout` value in the source configuration
- Check network connectivity
- Verify the VM is booting properly

## Deploying VMs with Terraform

After creating the Proxmox template with Packer, you can easily spin up VMs using Terraform. See the [terraform/](terraform/) directory for complete Terraform configuration.

### Quick Terraform Setup

1. **Get your template VM ID** from Proxmox:
   ```bash
   qm list | grep ubuntu-22-04-template
   ```

2. **Configure Terraform**:
   ```bash
   cd terraform
   cp terraform.tfvars.example terraform.tfvars
   nano terraform.tfvars  # Edit with your values
   ```

3. **Deploy VMs**:
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

For detailed Terraform instructions, see [terraform/README.md](terraform/README.md).

## Files Structure

```
.
├── packer/                     # Modular Packer configuration (recommended)
│   ├── common/
│   │   ├── variables.pkr.hcl  # Shared variables
│   │   └── provisioners.pkr.hcl # Shared provisioners
│   ├── providers/
│   │   ├── proxmox.pkr.hcl    # Proxmox-specific config
│   │   ├── proxmox.pkrvars.hcl.example
│   │   ├── aws.pkr.hcl        # AWS-specific config
│   │   └── aws.pkrvars.hcl.example
│   └── README.md              # Modular structure documentation
├── ubuntu-template.pkr.hcl    # Legacy monolithic template
├── variables.pkrvars.hcl.example  # Legacy example variables
├── http/
│   ├── user-data              # Cloud-init autoinstall configuration
│   └── meta-data              # Cloud-init metadata
├── terraform/                 # Terraform configuration for VM deployment
│   ├── main.tf                # Main Terraform config
│   ├── variables.tf           # Terraform variables
│   ├── outputs.tf             # Terraform outputs
│   ├── terraform.tfvars.example  # Example Terraform variables
│   ├── Makefile               # Helper commands
│   └── README.md              # Terraform documentation
├── QUICKSTART.md              # Quick start guide
├── SSH_AUTH_VERIFICATION.md   # SSH authentication verification
└── README.md                   # This file
```

## Complete Workflow

### Using Modular Structure (Recommended)

1. **Create Template** (one time):
   ```bash
   cd packer
   packer init providers/proxmox.pkr.hcl
   cp providers/proxmox.pkrvars.hcl.example providers/proxmox.pkrvars.hcl
   nano providers/proxmox.pkrvars.hcl  # Configure your values
   packer build -var-file="providers/proxmox.pkrvars.hcl" providers/proxmox.pkr.hcl
   ```

2. **Deploy VMs** (repeatable):
   ```bash
   cd terraform
   terraform init
   terraform apply
   ```

3. **Access VMs**:
   ```bash
   ssh ubuntu@<vm-ip>  # Password: ubuntu
   docker --version    # Verify Docker is ready
   ```

### Using Legacy Template

1. **Create Template** (one time):
   ```bash
   packer init ubuntu-template.pkr.hcl
   packer build -only='proxmox-iso.ubuntu-22-04' ubuntu-template.pkr.hcl
   ```

2. Follow steps 2-3 above for deployment and access.

## License

This template is provided as-is for use in your infrastructure.
