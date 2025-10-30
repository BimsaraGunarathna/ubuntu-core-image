# Modular Packer Configuration

This directory contains a refactored, modular Packer configuration that separates core provisioning logic from cloud provider-specific configurations.

## Directory Structure

```
packer/
├── common/
│   ├── variables.pkr.hcl       # Shared variables across all providers
│   └── provisioners.pkr.hcl    # Shared provisioning scripts (not used in current setup)
├── providers/
│   ├── proxmox.pkr.hcl         # Proxmox-specific configuration
│   ├── proxmox.pkrvars.hcl.example
│   ├── aws.pkr.hcl             # AWS-specific configuration
│   └── aws.pkrvars.hcl.example
└── README.md                    # This file
```

## Architecture

### Core Components (common/)

**Variables** (`common/variables.pkr.hcl`):
- Shared VM configuration (username, password, cores, memory, disk)
- Used by all provider-specific configurations
- Provides sensible defaults that can be overridden

**Provisioners** (`common/provisioners.pkr.hcl`):
- Currently not used directly (provisioners are in provider files)
- Available for future refactoring if needed

### Provider Components (providers/)

Each provider has its own isolated configuration:

**Proxmox** (`providers/proxmox.pkr.hcl`):
- Proxmox plugin configuration
- Proxmox-specific variables (connection, storage, network)
- Source definition for Proxmox ISO builder
- Build block with all provisioners
- Independent of AWS configuration

**AWS** (`providers/aws.pkr.hcl`):
- AWS plugin configuration
- AWS-specific variables (region, instance type, AMI)
- Source definition for Amazon EBS builder
- Build block with all provisioners
- Independent of Proxmox configuration

## Usage

### Building for Proxmox Only

```bash
# From the packer directory
cd /Users/bimsara/Developer/Proj/Packer/packer

# Initialize Packer plugins
packer init providers/proxmox.pkr.hcl

# Create your variables file
cp providers/proxmox.pkrvars.hcl.example providers/proxmox.pkrvars.hcl
nano providers/proxmox.pkrvars.hcl  # Edit with your values

# Build
packer build -var-file="providers/proxmox.pkrvars.hcl" providers/proxmox.pkr.hcl
```

### Building for AWS Only

```bash
# From the packer directory
cd /Users/bimsara/Developer/Proj/Packer/packer

# Initialize Packer plugins
packer init providers/aws.pkr.hcl

# Create your variables file
cp providers/aws.pkrvars.hcl.example providers/aws.pkrvars.hcl
nano providers/aws.pkrvars.hcl  # Edit with your values

# Build
packer build -var-file="providers/aws.pkrvars.hcl" providers/aws.pkr.hcl
```

### Building for Both Providers

```bash
# Initialize both
packer init providers/proxmox.pkr.hcl
packer init providers/aws.pkr.hcl

# Build both (requires both variable files configured)
packer build -var-file="providers/proxmox.pkrvars.hcl" providers/proxmox.pkr.hcl
packer build -var-file="providers/aws.pkrvars.hcl" providers/aws.pkr.hcl
```

## Benefits of This Structure

### 1. Separation of Concerns
- Core provisioning logic is isolated from provider details
- Each provider can be modified independently
- Easy to understand what's provider-specific vs shared

### 2. Easy to Add New Providers
To add a new provider (e.g., Azure, GCP):
1. Create `providers/azure.pkr.hcl`
2. Define Azure-specific variables and source
3. Copy the provisioner blocks from existing providers
4. Create `providers/azure.pkrvars.hcl.example`

### 3. Independent Builds
- Build only the provider you need
- No need to have all provider credentials configured
- Faster iteration during development

### 4. Clear Configuration
- Provider-specific variables are in provider files
- Common variables are in common files
- No mixing of concerns

### 5. Version Control Friendly
- `.gitignore` provider-specific `*.pkrvars.hcl` files
- Share example files as templates
- Each team member can have different provider configs

## Variable Precedence

Variables can be set at multiple levels:

1. **Defaults in common/variables.pkr.hcl** (lowest priority)
2. **Defaults in provider files** (overrides common)
3. **Values in .pkrvars.hcl files** (highest priority)

Example:
```hcl
# common/variables.pkr.hcl
variable "vm_cores" {
  default = 2
}

# providers/proxmox.pkrvars.hcl
vm_cores = 4  # This overrides the default
```

## What Gets Built

### Proxmox Build
- **Output**: VM template in Proxmox
- **Features**:
  - Ubuntu 22.04 LTS
  - Docker 22.x pre-installed
  - SSH password authentication (no keys required)
  - QEMU guest agent
  - Cloud-init ready

### AWS Build
- **Output**: AMI in specified region
- **Features**:
  - Ubuntu 22.04 LTS
  - Docker 22.x pre-installed
  - SSH password authentication (no keys required)
  - Cloud-init ready
  - EC2-optimized

## Provisioning Scripts

Both providers run the same provisioning steps:

1. **Wait for cloud-init** - Ensures system is ready
2. **Update system** - Latest packages
3. **Configure SSH** - Password authentication only
4. **Install Docker 22** - Latest Docker 22.x version
5. **Cleanup** - Remove temporary files

## Common Variables Reference

These variables are available in all provider configurations:

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| vm_username | string | ubuntu | SSH username |
| vm_password | string | ubuntu | SSH password (change in production!) |
| vm_name | string | ubuntu-22-04-docker | Base VM/image name |
| vm_description | string | ... | VM/image description |
| vm_cores | number | 2 | CPU cores |
| vm_memory | number | 2048 | Memory in MB |
| vm_disk_size | string | 20G | Disk size |
| ssh_timeout | string | 20m | SSH connection timeout |

## Provider-Specific Variables

### Proxmox Variables

| Variable | Default | Description |
|----------|---------|-------------|
| proxmox_url | https://your-proxmox-ip:8006/api2/json | Proxmox API URL |
| proxmox_username | root@pam | Proxmox username |
| proxmox_password | your-password | Proxmox password |
| proxmox_node | pve | Proxmox node name |
| proxmox_iso_file | local:iso/ubuntu-22.04.3... | ISO file path |
| proxmox_iso_storage_pool | local | ISO storage pool |
| proxmox_vm_storage_pool | local-lvm | VM storage pool |
| proxmox_network_bridge | vmbr0 | Network bridge |

### AWS Variables

| Variable | Default | Description |
|----------|---------|-------------|
| aws_region | us-east-1 | AWS region |
| aws_instance_type | t2.micro | Instance type for building |
| aws_source_ami | ami-0c7217cdde317cfec | Source Ubuntu 22.04 AMI |
| aws_ami_name_prefix | ubuntu-22-04-docker | AMI name prefix |
| aws_ami_description | ... | AMI description |

## Troubleshooting

### Build fails with "variable not defined"
- Ensure you're passing the correct `.pkrvars.hcl` file
- Check that all required variables are set in your variables file

### Can't find provider plugin
- Run `packer init <provider-file>.pkr.hcl` before building
- Check internet connectivity for plugin downloads

### SSH timeout
- Increase `ssh_timeout` in your variables file
- Check network connectivity to the build instance

### Different results between providers
- This shouldn't happen as both use the same provisioning scripts
- Check that you're using the same variable values
- Review provider-specific logs

## Migration from Old Structure

If you were using the root `ubuntu-template.pkr.hcl`, this modular structure provides the same functionality but better organized.

**Old way**:
```bash
packer build -only='proxmox-iso.ubuntu-22-04' ubuntu-template.pkr.hcl
```

**New way**:
```bash
packer build -var-file="providers/proxmox.pkrvars.hcl" providers/proxmox.pkr.hcl
```

The old template file is still available for backwards compatibility.

## Next Steps

1. Copy example variable files and configure for your environment
2. Initialize the provider(s) you want to use
3. Build your first image
4. Use Terraform to deploy VMs from the created templates

See the main project [README.md](../README.md) for complete workflow documentation.
