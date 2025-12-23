# Setting Up Rancher Desktop for MCP Registry

This guide covers installing and configuring Rancher Desktop for local development of the MCP Registry.

## What is Rancher Desktop?

Rancher Desktop is a desktop application that provides:
- Local Kubernetes cluster
- Container runtime (containerd or Docker)
- kubectl and other Kubernetes tools
- Easy cluster management via GUI

## Installation

### Windows

1. Download installer from https://rancherdesktop.io/
2. Run the installer
3. Follow the installation wizard
4. Launch Rancher Desktop from Start Menu

### macOS

1. Download from https://rancherdesktop.io/ or use Homebrew:
   ```bash
   brew install --cask rancher
   ```
2. Open Rancher Desktop from Applications

### Linux

1. Download AppImage or use package manager:
   ```bash
   # For Debian/Ubuntu
   wget https://github.com/rancher-sandbox/rancher-desktop/releases/download/v1.x.x/Rancher.Desktop-x.x.x-x86_64.AppImage
   chmod +x Rancher.Desktop-*.AppImage
   ./Rancher.Desktop-*.AppImage
   ```

## Initial Configuration

### 1. Start Rancher Desktop

- Launch the application
- Wait for Kubernetes to start (check system tray/status bar)
- Initial startup may take 2-5 minutes

### 2. Configure Kubernetes Settings

1. Open Rancher Desktop settings
2. Go to "Kubernetes Settings"
3. Recommended settings:
   - **Kubernetes Version**: Latest stable (1.24+)
   - **Container Runtime**: containerd (default) or Docker
   - **Memory**: At least 4GB (8GB recommended)
   - **CPU**: At least 2 cores

### 3. Verify Installation

Open a terminal and run:

```bash
# Check kubectl is available
kubectl version --client

# Check cluster is running
kubectl get nodes

# Check cluster info
kubectl cluster-info
```

Expected output:
```
NAME                 STATUS   ROLES           AGE   VERSION
rancher-desktop      Ready    control-plane   5m    v1.24.x
```

## Install Required Components

### Install NGINX Ingress Controller

The MCP Registry requires an ingress controller for external access:

```bash
# Install NGINX Ingress Controller
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/cloud/deploy.yaml

# Wait for ingress controller to be ready
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=90s

# Verify installation
kubectl get pods -n ingress-nginx
```

### Verify Ingress Controller

```bash
# Check ingress controller service
kubectl get svc -n ingress-nginx

# Test ingress (should return 404, which is expected)
curl http://localhost
```

## Configure kubectl Context

Rancher Desktop automatically configures kubectl. Verify:

```bash
# Check current context
kubectl config current-context

# Should show: rancher-desktop

# List all contexts
kubectl config get-contexts

# Switch context if needed
kubectl config use-context rancher-desktop
```

## Optional: Install Additional Tools

### Helm (Package Manager)

```bash
# Install Helm
# Windows (using Chocolatey)
choco install kubernetes-helm

# macOS (using Homebrew)
brew install helm

# Linux
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
```

### kubectx and kubens (Context/Namespace Switching)

```bash
# macOS
brew install kubectx

# Linux
sudo apt-get install kubectx

# Windows (using Chocolatey)
choco install kubectx
```

## Troubleshooting

### Kubernetes Not Starting

1. **Check system resources**:
   - Ensure sufficient RAM (4GB+)
   - Close other resource-intensive applications

2. **Restart Rancher Desktop**:
   - Quit the application completely
   - Restart and wait for full initialization

3. **Reset Kubernetes**:
   - Settings → Kubernetes Settings → Reset Kubernetes
   - This will delete all workloads

### kubectl Command Not Found

1. **Check PATH**:
   ```bash
   # Windows PowerShell
   $env:PATH -split ';' | Select-String rancher
   
   # macOS/Linux
   echo $PATH | grep rancher
   ```

2. **Manual PATH addition**:
   - Windows: `C:\Users\<user>\AppData\Local\rancher-desktop\bin`
   - macOS: `~/.rd/bin`
   - Linux: `~/.rd/bin`

### Port Conflicts

If port 80 or 443 are already in use:

1. **Find process using port**:
   ```bash
   # Windows
   netstat -ano | findstr :80
   
   # macOS/Linux
   lsof -i :80
   ```

2. **Stop conflicting service** or change Rancher Desktop port settings

### Ingress Controller Not Working

1. **Check ingress controller pods**:
   ```bash
   kubectl get pods -n ingress-nginx
   ```

2. **Check ingress controller logs**:
   ```bash
   kubectl logs -n ingress-nginx deployment/ingress-nginx-controller
   ```

3. **Reinstall if needed**:
   ```bash
   kubectl delete -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/cloud/deploy.yaml
   kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/cloud/deploy.yaml
   ```

## Next Steps

Once Rancher Desktop is configured:

1. ✅ Verify kubectl works: `kubectl get nodes`
2. ✅ Verify ingress controller: `kubectl get pods -n ingress-nginx`
3. ✅ Proceed to [QUICKSTART.md](QUICKSTART.md) for MCP Registry deployment

## Additional Resources

- [Rancher Desktop Documentation](https://docs.rancherdesktop.io/)
- [Rancher Desktop GitHub](https://github.com/rancher-sandbox/rancher-desktop)
- [Kubernetes Documentation](https://kubernetes.io/docs/)

