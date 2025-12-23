# MCP Registry - Quick Start Guide

This guide will help you quickly deploy the MCP Registry to Rancher.

## Prerequisites Checklist

- [ ] Access to the JHMCP/JH-MCPRegistry repository
- [ ] Rancher Desktop installed OR access to Rancher Server
- [ ] `kubectl` configured and working
- [ ] Ingress controller installed in cluster
- [ ] Storage class available for PostgreSQL

## Step 1: Clone Repository

1. Clone the JHMCP repository:
   ```bash
   git clone https://github.com/JHMCP/JH-MCPRegistry.git
   cd JH-MCPRegistry
   ```

## Step 2: Set Up Rancher Desktop (Local Development)

### Install Rancher Desktop

1. Download from https://rancherdesktop.io/
2. Install and start Rancher Desktop
3. Wait for Kubernetes to start (check system tray icon)
4. Verify kubectl:
   ```bash
   kubectl get nodes
   ```

### Install Ingress Controller

```bash
# Install NGINX Ingress Controller
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/cloud/deploy.yaml

# Wait for ingress controller to be ready
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=90s
```

## Step 3: Deploy MCP Registry

### Update Secrets

**IMPORTANT**: Change the default password!

```bash
# Generate secure password
openssl rand -base64 32

# Update postgresql-secret.yaml with your password
# Or create secret directly:
kubectl create secret generic postgresql-secret \
  --from-literal=username=mcp_registry \
  --from-literal=password=YOUR_SECURE_PASSWORD \
  --namespace=mcp-registry \
  --dry-run=client -o yaml > deploy/rancher/postgresql-secret.yaml
```

### Deploy All Resources

```bash
# Navigate to the repository root
cd /path/to/registry

# Apply all manifests
kubectl apply -k deploy/rancher/
```

### Verify Deployment

```bash
# Check pods are running
kubectl get pods -n mcp-registry

# Wait for all pods to be ready
kubectl wait --for=condition=ready pod \
  --all -n mcp-registry --timeout=300s

# Check services
kubectl get services -n mcp-registry

# Check ingress
kubectl get ingress -n mcp-registry
```

## Step 4: Access the Registry

### Option A: Using Ingress (Production)

1. Update `registry-ingress.yaml` with your domain
2. Configure DNS to point to your ingress controller
3. Access via: `https://your-domain.com/v0.1/servers`

### Option B: Using Port-Forward (Development)

```bash
# Forward port 8080 to the registry service
kubectl port-forward service/mcp-registry 8080:80 -n mcp-registry

# In another terminal, test:
curl http://localhost:8080/v0.1/servers
```

## Step 5: Test Endpoints

### Using the Test Script

**Bash (Linux/Mac):**
```bash
chmod +x deploy/rancher/test-endpoints.sh
./deploy/rancher/test-endpoints.sh
```

**PowerShell (Windows):**
```powershell
.\deploy\rancher\test-endpoints.ps1
```

### Manual Testing

```bash
# List all servers
curl https://your-registry-url/v0.1/servers

# Test CORS headers
curl -v -H "Origin: https://github.com" \
  -H "Access-Control-Request-Method: GET" \
  -X OPTIONS \
  https://your-registry-url/v0.1/servers
```

## Step 6: Configure GitHub Copilot

1. Go to GitHub Copilot settings (Organization/Enterprise level)
2. Navigate to MCP settings
3. Add your registry URL: `https://your-registry-url`
4. Configure MCP policies as needed

## Troubleshooting

### Pods Not Starting

```bash
# Check pod status
kubectl describe pod <pod-name> -n mcp-registry

# Check logs
kubectl logs <pod-name> -n mcp-registry
```

### Database Connection Issues

```bash
# Test PostgreSQL
kubectl exec -it deployment/postgresql -n mcp-registry -- \
  psql -U mcp_registry -d mcp_registry -c "SELECT 1;"
```

### CORS Not Working

1. Verify ingress annotations in `registry-ingress.yaml`
2. Check ingress controller logs
3. Test with browser developer tools

## Next Steps

- [ ] Configure custom MCP servers
- [ ] Set up monitoring and alerting
- [ ] Configure backup for PostgreSQL
- [ ] Review security settings
- [ ] Set up CI/CD for updates

## Additional Resources

- Full deployment guide: [deploy/rancher/README.md](deploy/rancher/README.md)
- MCP Registry docs: https://github.com/JHMCP/JH-MCPRegistry
- GitHub Copilot MCP docs: https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-mcp-usage/configure-mcp-registry

