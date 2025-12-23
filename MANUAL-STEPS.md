# Manual Steps Required

This document lists the manual steps that must be completed before or during deployment.

## 1. Clone Repository

**Status**: ✅ Repository already exists

### Steps:

1. Clone the JHMCP repository:
   ```bash
   git clone https://github.com/JHMCP/JH-MCPRegistry.git
   cd JH-MCPRegistry
   ```

### Verification:

- [ ] Repository exists at `https://github.com/JHMCP/JH-MCPRegistry`
- [ ] You have write access to the repository
- [ ] Repository is cloned locally

## 2. Install Rancher Desktop (Local Development)

**Status**: ⚠️ Manual action required (if using local development)

### Steps:

1. Download Rancher Desktop:
   - Visit https://rancherdesktop.io/
   - Download for your operating system
   - Install the application

2. Start Rancher Desktop and wait for Kubernetes to initialize

3. Verify installation:
   ```bash
   kubectl get nodes
   ```

4. Install Ingress Controller:
   ```bash
   kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/cloud/deploy.yaml
   ```

### Verification:

- [ ] Rancher Desktop is installed and running
- [ ] `kubectl get nodes` shows a running node
- [ ] Ingress controller pods are running: `kubectl get pods -n ingress-nginx`

**Note**: If using an existing Rancher Server, skip this step and ensure you have cluster access.

## 3. Update PostgreSQL Password

**Status**: ⚠️ Required before deployment

### Steps:

1. Generate a secure password:
   ```bash
   # Linux/Mac
   openssl rand -base64 32
   
   # Windows PowerShell
   -join ((65..90) + (97..122) + (48..57) | Get-Random -Count 32 | % {[char]$_})
   ```

2. Update `deploy/rancher/postgresql-secret.yaml`:
   - Replace `change-me-in-production` with your generated password
   - Or create the secret directly (see deployment guide)

### Verification:

- [ ] Password is updated in `postgresql-secret.yaml`
- [ ] Password is at least 32 characters long
- [ ] Password is stored securely (not committed to git if sensitive)

## 4. Configure Ingress Domain

**Status**: ⚠️ Required for production deployment

### Steps:

1. Edit `deploy/rancher/registry-ingress.yaml`
2. Update the host field:
   ```yaml
   rules:
   - host: mcp-registry.yourdomain.com  # Change this
   ```
3. Configure DNS to point to your ingress controller's external IP
4. Set up TLS certificate (cert-manager or manual)

### Verification:

- [ ] Domain is configured in ingress YAML
- [ ] DNS records are configured
- [ ] TLS certificate is configured (for production)

## 5. Deploy to Cluster

**Status**: ✅ Can be automated with kubectl

### Steps:

```bash
# Apply all resources
kubectl apply -k deploy/rancher/

# Or apply individually
kubectl apply -f deploy/rancher/namespace.yaml
kubectl apply -f deploy/rancher/postgresql-secret.yaml
kubectl apply -f deploy/rancher/postgresql-pvc.yaml
kubectl apply -f deploy/rancher/postgresql-deployment.yaml
kubectl apply -f deploy/rancher/postgresql-service.yaml
kubectl apply -f deploy/rancher/configmap.yaml
kubectl apply -f deploy/rancher/registry-deployment.yaml
kubectl apply -f deploy/rancher/registry-service.yaml
kubectl apply -f deploy/rancher/registry-ingress.yaml
```

### Verification:

- [ ] All pods are running: `kubectl get pods -n mcp-registry`
- [ ] Services are created: `kubectl get services -n mcp-registry`
- [ ] Ingress is configured: `kubectl get ingress -n mcp-registry`

## 6. Configure GitHub Copilot

**Status**: ⚠️ Manual action required after deployment

### Steps:

1. Log in to GitHub as an organization/enterprise owner
2. Navigate to Copilot settings:
   - Organization: Settings → Copilot → MCP
   - Enterprise: Settings → Copilot → MCP
3. Add your registry URL:
   - Enter: `https://your-registry-url`
4. Configure MCP policies:
   - Set which MCP servers are allowed
   - Configure access controls

### Verification:

- [ ] Registry URL is added in GitHub Copilot settings
- [ ] MCP policies are configured
- [ ] Registry is accessible from GitHub Copilot

## Checklist Summary

Before deployment:
- [ ] Repository cloned from JHMCP/JH-MCPRegistry
- [ ] Rancher Desktop installed (if local) OR cluster access verified
- [ ] PostgreSQL password updated
- [ ] Ingress domain configured (for production)

After deployment:
- [ ] All pods running
- [ ] Endpoints tested and working
- [ ] CORS headers verified
- [ ] GitHub Copilot configured

## Getting Help

If you encounter issues with any manual step:

1. Check the relevant documentation:
   - [QUICKSTART.md](QUICKSTART.md) for deployment steps
   - [SETUP-RANCHER-DESKTOP.md](SETUP-RANCHER-DESKTOP.md) for Rancher setup
   - [deploy/rancher/README.md](deploy/rancher/README.md) for detailed troubleshooting

2. Review the MCP Registry documentation:
   - https://github.com/JHMCP/JH-MCPRegistry

3. Check GitHub Copilot MCP documentation:
   - https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-mcp-usage/configure-mcp-registry

