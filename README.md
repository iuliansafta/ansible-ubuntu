# Secure Container Infrastructure with Kata + Nomad

This Ansible repository automates the deployment of a secure, lightweight container orchestration stack using **Kata Containers** and **HashiCorp Nomad** on Ubuntu servers.

## Description

This deployment creates a complete container infrastructure that runs each container in its own lightweight virtual machine for enhanced security isolation:

- **Cloud Hypervisor**: KVM-based hypervisor for running lightweight VMs
- **containerd**: Container runtime with CNI network integration
- **Kata Containers**: Secure container runtime that creates VMs for each container
- **HashiCorp Nomad**: Container orchestration platform configured for Kata runtime

## What Gets Installed

The playbook installs and configures the following components on your server:

1. **Cloud Hypervisor** (`/usr/local/bin/cloud-hypervisor`)
   - Lightweight KVM-based hypervisor
   - Systemd service for VM management

2. **containerd** with custom configuration
   - Container runtime service
   - CNI network configuration at `/opt/cni/config`
   - Integration with Kata runtime

3. **Kata Containers runtime**
   - VM-based container isolation
   - Integration with containerd
   - Cloud Hypervisor as the underlying hypervisor

4. **Nomad cluster** (single-node)
   - Server + client configuration
   - Kata container driver enabled
   - Web UI accessible on port 4646
   - Data persistence at `/opt/nomad/data`

## Prerequisites

- Ubuntu 24.04+ server with KVM support
- SSH access with sudo privileges
- Python 3 installed on target server
- Ansible installed locally

## Configuration

1. **Set up environment variables** (using direnv):
   ```bash
   brew install direnv
   eval "$(direnv hook zsh)"
   
   direnv allow
   ```

2. **Configure your server details** in `.envrc`:
   ```bash
   export EUPARIS01_HOST="your.server.ip"
   export ANSIBLE_USER="ubuntu"
   export ANSIBLE_SSH_KEY="~/.ssh/your-key"
   ```

## How to Run

### Full Stack Deployment
```bash
ansible-playbook -i inventory.yaml playbook/site.yml
```

### Individual Components
```bash
ansible-playbook -i inventory.yaml playbook/site.yml --tags nomad
```

### Test Connectivity
```bash
ansible all -i inventory.yaml -m ping
```

## Testing the Deployment

### Deploy a Test Container
```bash
# Copy the example traefik app
scp -i ~/.ssh/key ./example/traefik-app.hcl ubuntu@37.59.30.51:~/

# Connect to the server
ssh -i ~/.ssh/key ubuntu@your.server.ip

# Deploy the job
sudo nomad job run traefik-app.hcl
```

### Cleanup Test Jobs
```bash
sudo nomad job stop kata-nginx
sudo nomad job purge kata-nginx
```
