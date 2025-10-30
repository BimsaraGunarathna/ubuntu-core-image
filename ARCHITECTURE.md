# Project Architecture

## Overview Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                     Packer Project Root                          │
└─────────────────────────────────────────────────────────────────┘
                              │
                              │
        ┌─────────────────────┴──────────────────────┐
        │                                            │
        ▼                                            ▼
┌───────────────────┐                    ┌──────────────────────┐
│  Legacy Structure │                    │  Modular Structure   │
│  (Still Works)    │                    │  (Recommended)       │
└───────────────────┘                    └──────────────────────┘
        │                                            │
        │                                            │
        ▼                                            ▼
┌───────────────────┐                    ┌──────────────────────┐
│ ubuntu-template   │                    │   packer/            │
│   .pkr.hcl        │                    │                      │
│                   │                    │   ├── common/        │
│ • Both providers  │                    │   │   └── variables  │
│ • All config      │                    │   │                  │
│ • 181 lines       │                    │   └── providers/     │
│                   │                    │       ├── proxmox    │
└───────────────────┘                    │       └── aws        │
                                         └──────────────────────┘
```

## Modular Architecture Detail

```
┌─────────────────────────────────────────────────────────────────┐
│                         packer/                                  │
│                                                                  │
│  ┌────────────────────────────────────────────────────────┐    │
│  │ common/                                                 │    │
│  │                                                         │    │
│  │  ├── variables.pkr.hcl     (Shared Variables)          │    │
│  │  │   • vm_username                                     │    │
│  │  │   • vm_password                                     │    │
│  │  │   • vm_cores, vm_memory                             │    │
│  │  │   • vm_disk_size                                    │    │
│  │  │                                                      │    │
│  │  └── provisioners.pkr.hcl  (Reserved for future use)   │    │
│  └────────────────────────────────────────────────────────┘    │
│                                                                  │
│  ┌────────────────────────────────────────────────────────┐    │
│  │ providers/                                              │    │
│  │                                                         │    │
│  │  ┌──────────────────────────────────────────────┐     │    │
│  │  │ proxmox.pkr.hcl                              │     │    │
│  │  │                                              │     │    │
│  │  │  • Proxmox plugin config                    │     │    │
│  │  │  • Proxmox variables                        │     │    │
│  │  │    - proxmox_url                            │     │    │
│  │  │    - proxmox_username                       │     │    │
│  │  │    - proxmox_node                           │     │    │
│  │  │    - storage, network, etc.                 │     │    │
│  │  │  • Source definition                        │     │    │
│  │  │  • Build block with provisioners            │     │    │
│  │  │                                              │     │    │
│  │  │  Companion: proxmox.pkrvars.hcl.example     │     │    │
│  │  └──────────────────────────────────────────────┘     │    │
│  │                                                         │    │
│  │  ┌──────────────────────────────────────────────┐     │    │
│  │  │ aws.pkr.hcl                                  │     │    │
│  │  │                                              │     │    │
│  │  │  • AWS plugin config                        │     │    │
│  │  │  • AWS variables                            │     │    │
│  │  │    - aws_region                             │     │    │
│  │  │    - aws_instance_type                      │     │    │
│  │  │    - aws_source_ami                         │     │    │
│  │  │  • Source definition                        │     │    │
│  │  │  • Build block with provisioners            │     │    │
│  │  │                                              │     │    │
│  │  │  Companion: aws.pkrvars.hcl.example         │     │    │
│  │  └──────────────────────────────────────────────┘     │    │
│  │                                                         │    │
│  │  ┌──────────────────────────────────────────────┐     │    │
│  │  │ Future: azure.pkr.hcl                        │     │    │
│  │  │ Future: gcp.pkr.hcl                          │     │    │
│  │  │ Future: digitalocean.pkr.hcl                 │     │    │
│  │  └──────────────────────────────────────────────┘     │    │
│  └────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────┘
```

## Build Flow

### Proxmox Build Flow
```
User Command:
packer build -var-file="providers/proxmox.pkrvars.hcl" providers/proxmox.pkr.hcl

                    ↓

1. Load proxmox.pkr.hcl
   ├── Load Proxmox plugin
   ├── Load Proxmox variables (with defaults)
   └── Load common variables (vm_username, etc.)

                    ↓

2. Load proxmox.pkrvars.hcl
   └── Override variables with user values

                    ↓

3. Initialize Proxmox Source
   ├── Connect to Proxmox API
   ├── Create VM from ISO
   └── Configure VM hardware

                    ↓

4. Run Build Provisioners
   ├── Wait for cloud-init
   ├── Update & upgrade system
   ├── Configure SSH (password auth)
   ├── Install Docker 22
   └── Cleanup

                    ↓

5. Convert to Template
   └── VM Template created in Proxmox

                    ↓

                Success! ✓
```

### AWS Build Flow
```
User Command:
packer build -var-file="providers/aws.pkrvars.hcl" providers/aws.pkr.hcl

                    ↓

1. Load aws.pkr.hcl
   ├── Load AWS plugin
   ├── Load AWS variables (with defaults)
   └── Load common variables (vm_username, etc.)

                    ↓

2. Load aws.pkrvars.hcl
   └── Override variables with user values

                    ↓

3. Initialize AWS Source
   ├── Connect to AWS
   ├── Launch EC2 instance from source AMI
   └── Wait for instance to be ready

                    ↓

4. Run Build Provisioners
   ├── Wait for cloud-init
   ├── Update & upgrade system
   ├── Configure SSH (password auth)
   ├── Install Docker 22
   └── Cleanup

                    ↓

5. Create AMI
   ├── Stop instance
   ├── Create AMI snapshot
   └── Terminate build instance

                    ↓

                Success! ✓
```

## Variable Resolution

```
┌──────────────────────────────────────────────────────────┐
│ Variable Priority (Low to High)                          │
│                                                          │
│  1. Default in common/variables.pkr.hcl                  │
│     variable "vm_cores" { default = 2 }                  │
│                    ↓                                      │
│  2. Default in provider .pkr.hcl                         │
│     (if variable redefined)                              │
│                    ↓                                      │
│  3. Value in .pkrvars.hcl                                │
│     vm_cores = 4     ← THIS WINS!                        │
└──────────────────────────────────────────────────────────┘
```

## Provisioning Pipeline

Both providers use the same provisioning steps:

```
┌─────────────────────────────────────────────────────────┐
│             Provisioning Pipeline                        │
│           (Same for all providers)                       │
│                                                          │
│  1. ⏳ Wait for Cloud-Init                               │
│     └── Ensure system is fully booted                   │
│                                                          │
│  2. 📦 Update System                                     │
│     ├── apt-get update                                  │
│     ├── apt-get upgrade                                 │
│     └── Install base packages                           │
│                                                          │
│  3. 🔐 Configure SSH                                     │
│     ├── Enable PasswordAuthentication                   │
│     ├── Disable root login                              │
│     └── Restart SSH service                             │
│                                                          │
│  4. 🐳 Install Docker 22                                 │
│     ├── Add Docker GPG key                              │
│     ├── Add Docker repository                           │
│     ├── Install Docker 22.x                             │
│     ├── Enable Docker service                           │
│     └── Add user to docker group                        │
│                                                          │
│  5. 🧹 Cleanup                                            │
│     ├── Clean apt cache                                 │
│     ├── Clean cloud-init                                │
│     └── Remove temporary files                          │
└─────────────────────────────────────────────────────────┘
```

## Integration with Terraform

```
                    Packer
                      ↓
        ┌─────────────────────────────┐
        │  Create Template/AMI        │
        └─────────────────────────────┘
                      ↓
                  Template ID
                      ↓
                   Terraform
                      ↓
        ┌─────────────────────────────┐
        │  Provision VMs from Template│
        └─────────────────────────────┘
                      ↓
        ┌─────────────────────────────┐
        │  VMs with Docker Ready      │
        │  • SSH password auth        │
        │  • Docker 22 installed      │
        │  • Ready to use             │
        └─────────────────────────────┘
```

## File Dependencies

### Proxmox Build
```
providers/proxmox.pkr.hcl
    ├── Uses: common/variables.pkr.hcl (implicit via variable definitions)
    ├── Requires: providers/proxmox.pkrvars.hcl (user config)
    ├── Requires: http/user-data (cloud-init config)
    └── Requires: http/meta-data (cloud-init config)
```

### AWS Build
```
providers/aws.pkr.hcl
    ├── Uses: common/variables.pkr.hcl (implicit via variable definitions)
    └── Requires: providers/aws.pkrvars.hcl (user config)
```

## Key Design Principles

### 1. Independence
- Each provider file is self-contained
- Can build one without configuring others
- No shared state between providers

### 2. Reusability
- Common variables defined once
- Provisioning scripts duplicated intentionally for independence
- Easy to override any value

### 3. Extensibility
- Adding new provider = copy existing + modify
- No changes needed to existing providers
- Clear template for new additions

### 4. Clarity
- One provider per file
- Clear variable naming
- Obvious file organization

### 5. Maintainability
- Update one provider without affecting others
- Easy to test changes
- Clear documentation per provider

## Summary

This modular architecture provides:

✓ **Clear separation** between providers
✓ **Independent builds** for each cloud
✓ **Easy to extend** with new providers
✓ **Simple to understand** file organization
✓ **Flexible configuration** via variables
✓ **Consistent output** across all providers

The architecture supports both simple single-provider use cases and complex multi-cloud deployments.
