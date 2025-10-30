# Proxmox Connection Variables
variable "proxmox_url" {
  description = "Proxmox API endpoint"
  type        = string
  default     = "https://your-proxmox:8006"
}

variable "proxmox_username" {
  description = "Proxmox username"
  type        = string
  default     = "root@pam"
}

variable "proxmox_password" {
  description = "Proxmox password"
  type        = string
  sensitive   = true
}

variable "proxmox_node" {
  description = "Proxmox node name where VMs will be created"
  type        = string
  default     = "pve"
}

variable "proxmox_insecure" {
  description = "Skip TLS verification"
  type        = bool
  default     = true
}

# Template Configuration
variable "template_vm_id" {
  description = "VM ID of the Packer-created template to clone from"
  type        = number
}

# VM Configuration
variable "vm_count" {
  description = "Number of VMs to create"
  type        = number
  default     = 1
}

variable "vm_name_prefix" {
  description = "Prefix for VM names (will be suffixed with -1, -2, etc.)"
  type        = string
  default     = "docker-vm"
}

variable "vm_description" {
  description = "Description for the VMs"
  type        = string
  default     = "Docker VM created from Packer template"
}

variable "vm_cores" {
  description = "Number of CPU cores per VM"
  type        = number
  default     = 2
}

variable "vm_memory" {
  description = "Memory in MB per VM"
  type        = number
  default     = 2048
}

variable "vm_disk_size" {
  description = "Disk size for VM (e.g., 20, 30, 50)"
  type        = number
  default     = 20
}

variable "vm_disk_datastore" {
  description = "Datastore for VM disk"
  type        = string
  default     = "local-lvm"
}

variable "vm_network_bridge" {
  description = "Network bridge to use"
  type        = string
  default     = "vmbr0"
}

# Network Configuration
variable "vm_use_dhcp" {
  description = "Use DHCP for IP assignment (true) or static IP (false)"
  type        = bool
  default     = true
}

variable "vm_ip_address_prefix" {
  description = "IP address prefix (e.g., 192.168.1.) - only used if vm_use_dhcp is false"
  type        = string
  default     = "192.168.1."
}

variable "vm_ip_start" {
  description = "Starting number for IP addresses - only used if vm_use_dhcp is false"
  type        = number
  default     = 100
}

variable "vm_ip_netmask" {
  description = "Network mask bits (e.g., 24 for /24) - only used if vm_use_dhcp is false"
  type        = number
  default     = 24
}

variable "vm_gateway" {
  description = "Default gateway - only used if vm_use_dhcp is false"
  type        = string
  default     = "192.168.1.1"
}

# VM Access Configuration
variable "vm_username" {
  description = "Username for SSH access (should match the template)"
  type        = string
  default     = "ubuntu"
}

variable "vm_password" {
  description = "Password for SSH access"
  type        = string
  sensitive   = true
  default     = "ubuntu"
}

variable "vm_ssh_keys" {
  description = "List of SSH public keys to add (optional, NOT required - password auth is enabled by default)"
  type        = list(string)
  default     = []
}

# Cloud-init Configuration
variable "cloud_init_user_data_file_id" {
  description = "Optional cloud-init user data file ID from Proxmox storage"
  type        = string
  default     = ""
}

# VM Behavior
variable "vm_start_on_create" {
  description = "Start VM automatically after creation"
  type        = bool
  default     = true
}

variable "vm_tags" {
  description = "Additional tags for VMs"
  type        = list(string)
  default     = []
}
