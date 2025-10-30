# Common Variables
# These variables are shared across all cloud providers

variable "vm_username" {
  type        = string
  default     = "ubuntu"
  description = "Username for SSH access to the VM"
}

variable "vm_password" {
  type        = string
  sensitive   = true
  default     = "ubuntu"
  description = "Password for SSH access to the VM"
}

variable "vm_name" {
  type        = string
  default     = "ubuntu-22-04-docker"
  description = "Base name for the VM/image"
}

variable "vm_description" {
  type        = string
  default     = "Ubuntu 22.04 with Docker 22 and SSH password authentication"
  description = "Description for the VM/image"
}

variable "vm_cores" {
  type        = number
  default     = 2
  description = "Number of CPU cores"
}

variable "vm_memory" {
  type        = number
  default     = 2048
  description = "Memory in MB"
}

variable "vm_disk_size" {
  type        = string
  default     = "20G"
  description = "Disk size (e.g., 20G, 50G)"
}

variable "ssh_timeout" {
  type        = string
  default     = "20m"
  description = "SSH timeout duration"
}
