# Terraform Configuration for Proxmox VMs

This Terraform configuration allows you to spin up VMs from the Packer-created Proxmox template. It uses the `bpg/proxmox` provider.

## Prerequisites

1. **Packer Template**: First create the Proxmox template using the Packer configuration in the parent directory
2. **Terraform**: Install Terraform v1.0 or later
3. **Proxmox Access**: Access to your Proxmox server with appropriate permissions
4. **Template VM ID**: Note the VM ID of the template created by Packer

## Quick Start

### 1. Find Your Template VM ID

After creating the template with Packer, find its VM ID in Proxmox:

```bash
# SSH into your Proxmox server and run:
qm list | grep ubuntu-22-04-template

# Or check the Proxmox web UI
```

The VM ID will be something like `9000` or `100`.

### 2. Configure Variables

Copy the example variables file and edit it:

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars
```

Update the following required values:
- `proxmox_url`: Your Proxmox server URL
- `proxmox_password`: Your Proxmox password
- `template_vm_id`: The VM ID from step 1
- `vm_password`: Change from default "ubuntu"

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Plan the Deployment

```bash
terraform plan
```

Review the planned changes to ensure everything looks correct.

### 5. Deploy VMs

```bash
terraform apply
```

Type `yes` when prompted to confirm.

### 6. Get VM Information

After deployment, Terraform will output:
- VM IDs
- VM names
- IP addresses
- SSH connection commands

You can view outputs anytime:

```bash
terraform output
```

## Configuration Options

### Creating Multiple VMs

Edit `terraform.tfvars`:

```hcl
vm_count = 5  # Creates 5 VMs
vm_name_prefix = "docker-vm"  # Names will be docker-vm-1, docker-vm-2, etc.
```

### DHCP Configuration (Recommended)

```hcl
vm_use_dhcp = true
```

This is the simplest option - VMs will get IP addresses automatically from your DHCP server.

### Static IP Configuration

```hcl
vm_use_dhcp          = false
vm_ip_address_prefix = "192.168.1."
vm_ip_start          = 100
vm_ip_netmask        = 24
vm_gateway           = "192.168.1.1"
```

This will assign:
- First VM: 192.168.1.100
- Second VM: 192.168.1.101
- Third VM: 192.168.1.102
- etc.

### Customizing VM Resources

```hcl
vm_cores  = 4      # CPU cores
vm_memory = 4096   # RAM in MB
vm_disk_size = 50  # Disk size in GB
```

### Adding SSH Keys (Optional - NOT Required)

**Password authentication is enabled by default. SSH keys are NOT required.**

However, you can optionally add SSH keys for additional security:

```hcl
vm_ssh_keys = [
  "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQC... user@host",
  "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA... user2@host2"
]
```

Even if you add keys, password authentication remains enabled, so you can always SSH with just a password.

### Adding Custom Tags

```hcl
vm_tags = ["production", "docker", "web-server"]
```

## Common Operations

### SSH into a VM

After deployment, use the SSH commands from the output:

```bash
# Get the SSH commands
terraform output ssh_connection_commands

# Example SSH command:
ssh ubuntu@192.168.1.100
# Password: ubuntu (or your custom password)
```

### Verify Docker Installation

```bash
ssh ubuntu@<vm-ip>
docker --version
docker ps
```

### Scale Up (Add More VMs)

1. Edit `terraform.tfvars` and increase `vm_count`
2. Run `terraform apply`
3. Terraform will create only the new VMs

### Scale Down (Remove VMs)

1. Edit `terraform.tfvars` and decrease `vm_count`
2. Run `terraform apply`
3. Terraform will destroy the excess VMs (starting from the highest number)

**WARNING**: This will delete VMs and their data!

### Destroy All VMs

```bash
terraform destroy
```

Type `yes` when prompted. This will delete all VMs managed by this Terraform configuration.

## Advanced Usage

### Using Different Storage

```hcl
vm_disk_datastore = "nvme-storage"  # Use different datastore
```

### Using Different Network Bridge

```hcl
vm_network_bridge = "vmbr1"  # Use different network
```

### Preventing Auto-Start

```hcl
vm_start_on_create = false  # VMs will be created but not started
```

You can start them manually later in Proxmox.

## Environment Variables

Instead of storing credentials in `terraform.tfvars`, you can use environment variables:

```bash
export TF_VAR_proxmox_password="your-password"
export TF_VAR_vm_password="your-vm-password"
terraform apply
```

## Troubleshooting

### "Template VM not found"

**Solution**: Verify the `template_vm_id` is correct. Check Proxmox UI or run `qm list` on Proxmox server.

### "IP address is pending"

**Solution**: Wait a few moments for the VM to boot and obtain an IP. Check the Proxmox UI for the IP address, or run:

```bash
terraform refresh
terraform output vm_ip_addresses
```

### "Authentication failed"

**Solution**:
- Verify `proxmox_username` and `proxmox_password` are correct
- Ensure the user has appropriate permissions in Proxmox
- Check that the Proxmox URL is accessible

### "Cannot clone template"

**Solution**:
- Ensure the template VM exists and is actually a template
- In Proxmox UI, right-click the VM and select "Convert to template"
- Or use CLI: `qm template <vm-id>`

### SSH Connection Refused

**Solution**:
- Wait for VM to fully boot (30-60 seconds)
- Verify firewall rules allow SSH (port 22)
- Check VM is running in Proxmox UI
- Verify IP address is correct

### Docker Not Working

**Solution**:
- Verify the Packer build completed successfully
- SSH into VM and check: `sudo systemctl status docker`
- Check Docker version: `docker --version`
- If docker daemon isn't running: `sudo systemctl start docker`

## File Structure

```
terraform/
├── main.tf                      # Main Terraform configuration
├── variables.tf                 # Variable definitions
├── outputs.tf                   # Output definitions
├── terraform.tfvars.example     # Example variables file
├── terraform.tfvars             # Your actual variables (gitignored)
└── README.md                    # This file
```

## Security Best Practices

1. **Change Default Passwords**: Never use default passwords in production
2. **SSH Keys (Optional)**: While password authentication is enabled, you can optionally add SSH keys for additional security
3. **Restrict Access**: Use firewall rules to limit SSH access
4. **Secure tfvars**: Never commit `terraform.tfvars` to version control
5. **Use Secrets Management**: Consider using HashiCorp Vault or similar for credentials

## Example Workflows

### Development Environment (3 VMs with DHCP)

```hcl
vm_count = 3
vm_name_prefix = "dev"
vm_cores = 2
vm_memory = 2048
vm_use_dhcp = true
```

### Production Cluster (5 VMs with Static IPs)

```hcl
vm_count = 5
vm_name_prefix = "prod-node"
vm_cores = 4
vm_memory = 8192
vm_disk_size = 100
vm_use_dhcp = false
vm_ip_address_prefix = "10.0.1."
vm_ip_start = 10
```

## Integration with Docker Swarm/Kubernetes

After creating VMs, you can use them as nodes for:

**Docker Swarm**:
```bash
# On first VM (manager)
docker swarm init

# Get join token
docker swarm join-token worker

# On other VMs (workers)
docker swarm join --token <token> <manager-ip>:2377
```

**Kubernetes (k3s)**:
```bash
# On first VM
curl -sfL https://get.k3s.io | sh -

# Get token
sudo cat /var/lib/rancher/k3s/server/node-token

# On other VMs
curl -sfL https://get.k3s.io | K3S_URL=https://<first-vm-ip>:6443 K3S_TOKEN=<token> sh -
```

## Support

For issues related to:
- **Terraform configuration**: Check this README and Terraform documentation
- **Proxmox provider**: Visit https://github.com/bpg/terraform-provider-proxmox
- **Packer template**: See the parent directory's README

## Additional Resources

- [bpg/proxmox Provider Documentation](https://registry.terraform.io/providers/bpg/proxmox/latest/docs)
- [Terraform Documentation](https://www.terraform.io/docs)
- [Proxmox VE Documentation](https://pve.proxmox.com/pve-docs/)
