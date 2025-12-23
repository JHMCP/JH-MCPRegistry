# Repository Information

## Source Code Repository

**Repository URL**: https://github.com/JHMCP/JH-MCPRegistry

This is the forked repository in the JHMCP organization, based on the original [modelcontextprotocol/registry](https://github.com/modelcontextprotocol/registry).

## Container Images

The deployment manifests use the official container images from GitHub Container Registry:

- **Image**: `ghcr.io/modelcontextprotocol/registry:latest`
- **Source**: Published by the original modelcontextprotocol/registry project

### Using Custom Images (Optional)

If you want to build and use custom container images from the JHMCP repository:

1. **Set up CI/CD** to build images from `JHMCP/JH-MCPRegistry`
2. **Push to a container registry** accessible by your Kubernetes cluster:
   - GitHub Container Registry (ghcr.io)
   - Docker Hub
   - Private registry
3. **Update the image reference** in `deploy/rancher/registry-deployment.yaml`:
   ```yaml
   image: ghcr.io/jhmcp/jh-mcpregistry:latest
   # or your custom registry
   ```

### Building Images Locally

To build a custom image from the JHMCP repository:

```bash
# Clone the repository
git clone https://github.com/JHMCP/JH-MCPRegistry.git
cd JH-MCPRegistry

# Build using ko (as per the original project)
make publisher  # Builds the registry binary
# Or use Docker directly if Dockerfile exists

# Tag and push to your registry
docker tag <local-image> ghcr.io/jhmcp/jh-mcpregistry:latest
docker push ghcr.io/jhmcp/jh-mcpregistry:latest
```

## Current Configuration

The deployment is configured to use:
- **Source code**: JHMCP/JH-MCPRegistry (for customization and deployment configs)
- **Container image**: Official modelcontextprotocol/registry image (for runtime)

This is the recommended approach unless you need custom modifications to the registry application itself.

