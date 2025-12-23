# MCP Registry - Rancher Deployment Guide

This directory contains Kubernetes manifests for deploying the MCP Registry to a Rancher-managed Kubernetes cluster.

## Prerequisites

1. **Rancher Setup**
   - Rancher Desktop installed (for local development), OR
   - Rancher Server running and connected to a Kubernetes cluster
   - `kubectl` configured to access your cluster
   - `kustomize` (optional, for applying all resources at once)

2. **GitHub Repository**
   - Repository: https://github.com/JHMCP/JH-MCPRegistry
   - Access to the repository

3. **Cluster Requirements**
   - Kubernetes 1.24 or higher
   - Ingress controller (NGINX or Traefik) installed
   - Storage class for persistent volumes (PostgreSQL)
   - Minimum 2 CPU cores and 4GB RAM available

## Architecture

The deployment consists of:

- **PostgreSQL Database**: Persistent storage for MCP server metadata
- **MCP Registry API**: Go application serving v0.1 API endpoints
- **Ingress**: HTTPS endpoint with CORS headers for GitHub Copilot access

## Required Endpoints

The registry must expose these endpoints (as per [GitHub Copilot MCP documentation](https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-mcp-usage/configure-mcp-registry)):

- `GET /v0.1/servers` - List all MCP servers
- `GET /v0.1/servers/{serverName}/versions/latest` - Latest version of a server
- `GET /v0.1/servers/{serverName}/versions/{version}` - Specific version details

## CORS Configuration

CORS headers are configured in two places:

1. **Ingress Annotations** (`registry-ingress.yaml`): NGINX/Traefik-level CORS
2. **ConfigMap** (`configmap.yaml`): Application-level CORS settings

Required headers:
```
Access-Control-Allow-Origin: *
Access-Control-Allow-Methods: GET, OPTIONS
Access-Control-Allow-Headers: Authorization, Content-Type
```

## Deployment Steps

### Step 1: Clone Repository

1. Clone the JHMCP repository:
   ```bash
   git clone https://github.com/JHMCP/JH-MCPRegistry.git
   cd JH-MCPRegistry
   ```

### Step 2: Configure Secrets

**IMPORTANT**: Update the PostgreSQL password in production!

```bash
# Generate a secure password
openssl rand -base64 32

# Update postgresql-secret.yaml with the generated password
# Or create the secret directly:
kubectl create secret generic postgresql-secret \
  --from-literal=username=mcp_registry \
  --from-literal=password=YOUR_SECURE_PASSWORD \
  --namespace=mcp-registry \
  --dry-run=client -o yaml | kubectl apply -f -
```

### Step 3: Configure Ingress

Edit `registry-ingress.yaml`:

1. Update the `host` field with your domain:
   ```yaml
   - host: mcp-registry.yourdomain.com
   ```

2. For production, configure TLS:
   ```yaml
   tls:
   - hosts:
     - mcp-registry.yourdomain.com
     secretName: mcp-registry-tls
   ```

3. Create TLS secret (if using cert-manager, it will auto-generate):
   ```bash
   kubectl create secret tls mcp-registry-tls \
     --cert=path/to/cert.pem \
     --key=path/to/key.pem \
     --namespace=mcp-registry
   ```

### Step 4: Deploy to Rancher

#### Option A: Using kubectl (Recommended)

```bash
# Apply all resources
kubectl apply -k deploy/rancher/

# Or apply individually:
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

#### Option B: Using Rancher UI

1. Log in to Rancher UI
2. Navigate to your cluster
3. Go to "Workloads" → "Import YAML"
4. Copy and paste the contents of each YAML file
5. Apply in the order listed above

### Step 5: Verify Deployment

```bash
# Check namespace
kubectl get namespace mcp-registry

# Check pods
kubectl get pods -n mcp-registry

# Check services
kubectl get services -n mcp-registry

# Check ingress
kubectl get ingress -n mcp-registry

# View registry logs
kubectl logs -f deployment/mcp-registry -n mcp-registry

# View PostgreSQL logs
kubectl logs -f deployment/postgresql -n mcp-registry
```

### Step 6: Test Endpoints

See `test-endpoints.sh` script for automated testing, or test manually:

```bash
# Get the ingress URL
INGRESS_URL=$(kubectl get ingress mcp-registry-ingress -n mcp-registry -o jsonpath='{.spec.rules[0].host}')

# Test list servers endpoint
curl -v https://$INGRESS_URL/v0.1/servers

# Test CORS headers
curl -v -H "Origin: https://github.com" \
  -H "Access-Control-Request-Method: GET" \
  -X OPTIONS \
  https://$INGRESS_URL/v0.1/servers
```

## Configuration

### Environment Variables

Key environment variables (configured in `configmap.yaml`):

- `MCP_REGISTRY_DATABASE_HOST`: PostgreSQL hostname (default: `postgresql`)
- `MCP_REGISTRY_DATABASE_PORT`: PostgreSQL port (default: `5432`)
- `MCP_REGISTRY_DATABASE_NAME`: Database name (default: `mcp_registry`)
- `MCP_REGISTRY_CORS_ALLOWED_ORIGINS`: CORS allowed origins (default: `*`)
- `MCP_REGISTRY_SEED_FROM`: Initial seed data source (default: production registry)

### Scaling

To scale the registry deployment:

```bash
kubectl scale deployment mcp-registry --replicas=3 -n mcp-registry
```

### Resource Limits

Default resource requests/limits:
- Registry: 256Mi-512Mi memory, 250m-500m CPU
- PostgreSQL: 256Mi-512Mi memory, 250m-500m CPU

Adjust in the deployment YAML files as needed.

## Troubleshooting

### Pods Not Starting

```bash
# Check pod status
kubectl describe pod <pod-name> -n mcp-registry

# Check events
kubectl get events -n mcp-registry --sort-by='.lastTimestamp'
```

### Database Connection Issues

```bash
# Test PostgreSQL connectivity
kubectl exec -it deployment/postgresql -n mcp-registry -- psql -U mcp_registry -d mcp_registry

# Check database logs
kubectl logs deployment/postgresql -n mcp-registry
```

### CORS Issues

1. Verify ingress annotations are correct
2. Check that the registry application is receiving CORS headers
3. Test with browser developer tools or curl

### Ingress Not Working

1. Verify ingress controller is installed:
   ```bash
   kubectl get pods -n ingress-nginx
   ```

2. Check ingress status:
   ```bash
   kubectl describe ingress mcp-registry-ingress -n mcp-registry
   ```

3. Verify DNS points to the ingress controller's external IP

## Updating the Deployment

### Update Registry Image

```bash
kubectl set image deployment/mcp-registry \
  registry=ghcr.io/modelcontextprotocol/registry:latest \
  -n mcp-registry
```

### Update Configuration

1. Edit `configmap.yaml`
2. Apply changes:
   ```bash
   kubectl apply -f deploy/rancher/configmap.yaml
   kubectl rollout restart deployment/mcp-registry -n mcp-registry
   ```

## Backup and Restore

### Backup PostgreSQL

```bash
# Create backup
kubectl exec -it deployment/postgresql -n mcp-registry -- \
  pg_dump -U mcp_registry mcp_registry > backup.sql

# Restore from backup
kubectl exec -i deployment/postgresql -n mcp-registry -- \
  psql -U mcp_registry mcp_registry < backup.sql
```

## Next Steps

After successful deployment:

1. **Configure GitHub Copilot**:
   - Add registry URL in GitHub Copilot settings
   - Configure MCP policies for your organization/enterprise

2. **Monitor**:
   - Set up monitoring and alerting
   - Monitor registry usage and performance

3. **Customize**:
   - Add custom MCP servers to the registry
   - Configure additional authentication if needed

## References

- [MCP Registry Repository](https://github.com/JHMCP/JH-MCPRegistry)
- [GitHub Copilot MCP Documentation](https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-mcp-usage/configure-mcp-registry)
- [Rancher Documentation](https://ranchermanager.docs.rancher.com/)

