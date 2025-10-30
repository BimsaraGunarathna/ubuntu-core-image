# Quick Start Guide

This is a streamlined guide to get you up and running quickly.

## Step 1: Build the Proxmox Template (One Time)

```bash
# Initialize Packer
packer init ubuntu-template.pkr.hcl

# Create variables file
cp variables.pkrvars.hcl.example variables.pkrvars.hcl
nano variables.pkrvars.hcl  # Edit with your Proxmox details

# Build the template (takes 15-30 minutes)
packer build -only='proxmox-iso.ubuntu-22-04' -var-file="variables.pkrvars.hcl" ubuntu-template.pkr.hcl
```

**What this does**: Creates a Proxmox VM template with Ubuntu 22.04, Docker 22, and SSH password authentication.

## Step 2: Get Template VM ID

```bash
# SSH to your Proxmox server and run:
qm list | grep ubuntu-22-04-template

# Note the VM ID (e.g., 9000)
```

## Step 3: Deploy VMs with Terraform

```bash
# Navigate to terraform directory
cd terraform

# Create your variables file
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars  # Edit with your details

# Important: Set these in terraform.tfvars:
# - proxmox_password = "your-password"
# - template_vm_id = 9000  (use your actual ID from step 2)
# - vm_count = 3  (number of VMs you want)
# - vm_password = "change-me"  (change from default!)
```

```bash
# Initialize Terraform
terraform init

# Preview what will be created
terraform plan

# Create the VMs
terraform apply
# Type 'yes' when prompted
```

**What this does**: Creates VMs from your template, assigns IPs (DHCP by default), and starts them.

## Step 4: Access Your VMs

```bash
# Get SSH connection commands
terraform output ssh_connection_commands

# SSH into a VM (use the IP from output)
ssh ubuntu@192.168.1.100
# Enter password when prompted

# Verify Docker is installed
docker --version
docker ps
```

## Common Commands

### Terraform Operations

```bash
cd terraform

# View all outputs
terraform output

# View just the IP addresses
terraform output vm_ip_addresses

# Add more VMs (edit vm_count in terraform.tfvars, then)
terraform apply

# Destroy all VMs (CAREFUL - this deletes everything!)
terraform destroy
```

### Using the Makefile

```bash
cd terraform

# Show available commands
make help

# Common operations
make plan          # Preview changes
make apply         # Create/update VMs
make ssh-list      # Show SSH commands
make vm-summary    # Show VM details
make destroy       # Delete all VMs
```

## Quick Troubleshooting

### Packer build fails
- Check Proxmox credentials in variables.pkrvars.hcl
- Ensure Ubuntu ISO is uploaded to Proxmox
- Verify network connectivity to Proxmox

### Can't find template VM ID
```bash
ssh your-proxmox-server
qm list
# Look for ubuntu-22-04-template
```

### Terraform can't connect to Proxmox
- Check `proxmox_url` in terraform.tfvars
- Verify `proxmox_password` is correct
- Try `ping your-proxmox-ip`

### VMs created but no IP showing
```bash
cd terraform
terraform refresh
terraform output vm_ip_addresses
```
Wait 30-60 seconds for VMs to boot and get IPs.

### Can't SSH to VM
- Wait for VM to fully boot (check Proxmox UI)
- Verify correct IP address
- Check firewall rules
- Default credentials: ubuntu / ubuntu

## Configuration Quick Reference

### Create 5 VMs with DHCP
```hcl
# terraform/terraform.tfvars
vm_count = 5
vm_name_prefix = "docker-vm"
vm_use_dhcp = true
```

### Create 3 VMs with Static IPs
```hcl
# terraform/terraform.tfvars
vm_count = 3
vm_use_dhcp = false
vm_ip_address_prefix = "192.168.1."
vm_ip_start = 100  # IPs: .100, .101, .102
vm_gateway = "192.168.1.1"
```

### Larger VMs
```hcl
# terraform/terraform.tfvars
vm_cores = 4
vm_memory = 8192  # 8GB
vm_disk_size = 100  # 100GB
```

## Complete Example

**Scenario**: Deploy 3 Docker VMs for a development cluster

```bash
# 1. Build template (one time)
packer init ubuntu-template.pkr.hcl
packer build -only='proxmox-iso.ubuntu-22-04' ubuntu-template.pkr.hcl

# 2. Get template ID
ssh pve "qm list | grep ubuntu"
# Note: VM ID is 9000

# 3. Configure Terraform
cd terraform
cp terraform.tfvars.example terraform.tfvars
cat > terraform.tfvars <<EOF
proxmox_url = "https://192.168.1.10:8006"
proxmox_password = "my-proxmox-password"
proxmox_node = "pve"
template_vm_id = 9000
vm_count = 3
vm_name_prefix = "dev-docker"
vm_password = "secure-password"
vm_use_dhcp = true
EOF

# 4. Deploy
terraform init
terraform apply -auto-approve

# 5. Get connection info
terraform output ssh_connection_commands

# 6. Connect and verify
ssh ubuntu@<first-vm-ip>
docker --version
```

## Next Steps

- Change default passwords in production
- Set up Docker Swarm or Kubernetes cluster
- Configure backups in Proxmox
- Set up monitoring (Prometheus, Grafana)
- Configure firewall rules

## Full Documentation

- [Main README](README.md) - Complete Packer documentation
- [Terraform README](terraform/README.md) - Complete Terraform documentation

## Getting Help

If you run into issues:
1. Check the error message carefully
2. Review the relevant README (Packer or Terraform)
3. Verify all configuration values
4. Check Proxmox logs: `journalctl -u pveproxy -f`
