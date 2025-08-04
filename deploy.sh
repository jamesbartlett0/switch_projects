#!/bin/bash

# Aruba Campus Network Deployment Script
# Deploys VSX core and edge switches with security hardening

set -e

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
LOG_DIR="logs/${TIMESTAMP}"

echo "Aruba Campus Network Deployment - ${TIMESTAMP}"
echo "================================================="

# Create log directory
mkdir -p "${LOG_DIR}"

# Check prerequisites
echo "Checking prerequisites..."

# Check if Ansible is installed
if ! command -v ansible-playbook &> /dev/null; then
    echo "Error: ansible-playbook not found. Please install Ansible."
    exit 1
fi

# Check if required collections are installed
echo "Installing required Ansible collections..."
ansible-galaxy collection install -r requirements.yml

# Check if vault password file exists
if [ ! -f ".vault_pass" ]; then
    echo "Warning: .vault_pass file not found. You'll be prompted for vault password."
fi

# Validate inventory
echo "Validating inventory..."
ansible-inventory --list -i campus_inventory > /dev/null
if [ $? -ne 0 ]; then
    echo "Error: Invalid inventory file"
    exit 1
fi

# Test connectivity to all switches
echo "Testing connectivity to switches..."
ansible all -i campus_inventory -m arubanetworks.aoscx.aoscx_command -a "commands=['show version']" --ask-vault-pass || {
    echo "Warning: Some switches are unreachable. Continue? (y/N)"
    read -r response
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        exit 1
    fi
}

# Run the main deployment
echo "Starting campus deployment..."
if [ -f ".vault_pass" ]; then
    ansible-playbook campus_deployment.yml --vault-password-file .vault_pass
else
    ansible-playbook campus_deployment.yml --ask-vault-pass
fi

echo "Deployment completed! Check ${LOG_DIR} for detailed logs."