#!/bin/bash
# Helper script to find the Packer-created template VM ID in Proxmox
# Usage: ./get-template-id.sh [proxmox-host] [proxmox-user]

set -e

PROXMOX_HOST="${1:-pve}"
PROXMOX_USER="${2:-root@pam}"
TEMPLATE_NAME="ubuntu-22-04-template"

echo "================================================"
echo "Finding Packer Template VM ID"
echo "================================================"
echo ""
echo "Proxmox Host: ${PROXMOX_HOST}"
echo "Template Name: ${TEMPLATE_NAME}"
echo ""
echo "Run this command on your Proxmox server:"
echo ""
echo "  ssh ${PROXMOX_HOST} 'qm list | grep ${TEMPLATE_NAME}'"
echo ""
echo "Or check the Proxmox web UI at:"
echo "  https://${PROXMOX_HOST}:8006"
echo ""
echo "Once you have the VM ID, update terraform.tfvars:"
echo "  template_vm_id = YOUR_VM_ID"
echo ""
echo "================================================"
