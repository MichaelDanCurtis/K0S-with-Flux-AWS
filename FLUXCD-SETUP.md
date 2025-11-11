# FluxCD GitOps CI/CD Setup Guide

Complete guide for setting up FluxCD on your k0s + Kosmotion cluster for GitOps-based continuous delivery.

## 📋 Table of Contents

- [Overview](#overview)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Detailed Setup](#detailed-setup)
- [GitOps Workflow](#gitops-workflow)
- [Managing Applications](#managing-applications)
- [Troubleshooting](#troubleshooting)

## 🎯 Overview

FluxCD provides:

- **GitOps**: Cluster state managed via Git repository
- **Automated Deployments**: Continuous delivery from Git
- **Helm Support**: Native Helm chart management
- **Kustomize Support**: Kustomization overlays
- **Multi-Tenancy**: Separate apps and infrastructure
- **Progressive Delivery**: Canary and blue/green deployments
- **Secret Management**: Sealed Secrets integration

## ✅ Prerequisites

1. **k0s cluster deployed** using CloudFormation
2. **GitHub account** (or GitLab/Bitbucket)
3. **GitHub Personal Access Token** with repo permissions
4. **kubectl** configured to access your cluster
5. **flux CLI** installed locally

### Install Flux CLI

**Windows (PowerShell):**

```powershell
choco install flux
# or
scoop install flux
```

**macOS:**

```bash
brew install fluxcd/tap/flux
```

**Linux:**

```bash
curl -s https://fluxcd.io/install.sh | sudo bash
```

Verify installation:

```bash
flux --version
```

## 🚀 Quick Start

### Step 1: Connect to Your Cluster

```powershell
# Get the kubeconfig from the controller (via VPN/bastion)
$ControllerIP = "<CONTROLLER_PRIVATE_IP>"
scp ubuntu@${ControllerIP}:/home/ubuntu/lens-kubeconfig.yaml ./kubeconfig.yaml

# Set KUBECONFIG
$env:KUBECONFIG = "$PWD\kubeconfig.yaml"

# Verify connection
kubectl get nodes
```

### Step 2: Create GitHub Repository

Create a new repository for your FluxCD configuration:

```bash
# Example: https://github.com/your-org/k0s-gitops
```

### Step 3: Bootstrap FluxCD

```bash
# Export your GitHub token
$env:GITHUB_TOKEN = "<your-github-token>"

# Bootstrap Flux
flux bootstrap github `
  --owner=your-org `
  --repository=k0s-gitops `
  --branch=main `
  --path=./flux/clusters/k0s-kosmotion `
  --personal
```

This will:

- Install FluxCD components in the cluster
- Create the repository structure
- Configure GitOps synchronization
- Commit initial configuration to Git

### Step 4: Push Local Flux Configuration

```bash
# Copy the flux/ directory from this repo to your GitOps repo
cd /path/to/k0s-gitops
cp -r /path/to/k0s-aws-deployment/flux/* ./flux/

# Commit and push
git add flux/
git commit -m "Add initial FluxCD configuration"
git push origin main
```

### Step 5: Verify Deployment

```bash
# Check Flux components
flux check

# Watch reconciliation
flux get kustomizations --watch

# Check deployed resources
kubectl get helmreleases -A
kubectl get kustomizations -A
```

## 🔧 Detailed Setup

### Directory Structure

```
flux/
├── clusters/
│   └── k0s-kosmotion/
│       └── flux-system-kustomization.yaml    # Main cluster config
├── infrastructure/
│   ├── kustomization.yaml
│   ├── sources/
│   │   └── helm-repositories.yaml            # Helm repos
│   ├── ingress-nginx/
│   │   ├── namespace.yaml
│   │   └── release.yaml                      # Ingress controller
│   └── sealed-secrets/
│       ├── namespace.yaml
│       └── release.yaml                      # Secret management
└── apps/
    ├── kustomization.yaml
    └── demo-app/
        ├── namespace.yaml
        ├── deployment.yaml
        ├── service.yaml
        └── ingress.yaml
```

### Infrastructure Components

FluxCD automatically deploys:

1. **Ingress NGINX**: HTTP/HTTPS routing (NodePort 30080/30443)
2. **Sealed Secrets**: Encrypted secret management
3. **Demo App**: Example nginx application

### Configuration Files

#### Main Kustomization (`flux-system-kustomization.yaml`)

Defines the reconciliation order:

1. Infrastructure (ingress, sealed-secrets)
2. Apps (depends on infrastructure)

#### Helm Repositories (`helm-repositories.yaml`)

Configures external Helm chart sources:

- Bitnami
- Ingress NGINX
- Sealed Secrets

#### HelmReleases

Declarative Helm chart installations with:

- Version pinning
- Custom values
- Automatic upgrades
- Health checks

## 🔄 GitOps Workflow

### How It Works

```
┌──────────────┐      ┌──────────────┐      ┌──────────────┐
│   Git Repo   │─────▶│  FluxCD      │─────▶│  Kubernetes  │
│              │      │  Controllers │      │   Cluster    │
└──────────────┘      └──────────────┘      └──────────────┘
       │                      │                     │
       │                      │                     │
       ├─ Push changes        ├─ Poll every 1m     ├─ Apply changes
       ├─ PR review           ├─ Reconcile         ├─ Monitor health
       └─ Merge              └─ Alert on failure  └─ Report status
```

### Making Changes

#### 1. Deploy New Application

```bash
# In your GitOps repo
cd flux/apps

# Create new app directory
mkdir my-app
cd my-app

# Add Kubernetes manifests
cat > deployment.yaml <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
  namespace: my-app
spec:
  replicas: 3
  selector:
    matchLabels:
      app: my-app
  template:
    metadata:
      labels:
        app: my-app
    spec:
      containers:
      - name: app
        image: nginx:1.25
        ports:
        - containerPort: 80
EOF

# Update kustomization.yaml to include new app
# Commit and push
git add .
git commit -m "Add my-app deployment"
git push origin main

# Flux will automatically deploy within 1 minute
flux reconcile kustomization apps --with-source
```

#### 2. Update Application

```bash
# Edit deployment
vim flux/apps/my-app/deployment.yaml
# Change replicas: 3 -> 5

git add .
git commit -m "Scale my-app to 5 replicas"
git push origin main

# Force immediate reconciliation (optional)
flux reconcile kustomization apps
```

#### 3. Deploy Helm Chart

```bash
cd flux/apps

# Create HelmRelease
cat > redis/release.yaml <<EOF
---
apiVersion: helm.toolkit.fluxcd.io/v2beta1
kind: HelmRelease
metadata:
  name: redis
  namespace: flux-system
spec:
  interval: 30m
  chart:
    spec:
      chart: redis
      version: "18.x"
      sourceRef:
        kind: HelmRepository
        name: bitnami
        namespace: flux-system
  targetNamespace: redis
  install:
    createNamespace: true
  values:
    auth:
      enabled: false
    master:
      persistence:
        size: 8Gi
EOF

git add .
git commit -m "Deploy Redis"
git push origin main
```

## 🔐 Managing Secrets

### Using Sealed Secrets

Sealed Secrets allows you to encrypt secrets and commit them to Git safely.

#### 1. Install kubeseal CLI

```bash
# Windows
choco install kubeseal

# macOS
brew install kubeseal

# Linux
wget https://github.com/bitnami-labs/sealed-secrets/releases/download/v0.24.0/kubeseal-0.24.0-linux-amd64.tar.gz
tar xfz kubeseal-0.24.0-linux-amd64.tar.gz
sudo install -m 755 kubeseal /usr/local/bin/kubeseal
```

#### 2. Create and Seal a Secret

```bash
# Create a regular Kubernetes secret (locally, not applied)
kubectl create secret generic my-secret \
  --from-literal=password=my-super-secret \
  --dry-run=client \
  -o yaml > my-secret.yaml

# Seal it
kubeseal --format=yaml < my-secret.yaml > my-sealed-secret.yaml

# Safe to commit
cat my-sealed-secret.yaml
# Shows encrypted data

# Add to Git
mv my-sealed-secret.yaml flux/apps/my-app/
git add flux/apps/my-app/my-sealed-secret.yaml
git commit -m "Add sealed secret"
git push origin main
```

The sealed secret will be automatically decrypted in the cluster.

## 📊 Monitoring FluxCD

### Check Status

```bash
# Overall health
flux check

# All resources
flux get all

# Kustomizations
flux get kustomizations

# Helm releases
flux get helmreleases -A

# Sources
flux get sources all
```

### View Logs

```bash
# Flux system logs
flux logs --all-namespaces --follow

# Specific controller
kubectl logs -n flux-system deploy/source-controller -f
kubectl logs -n flux-system deploy/kustomize-controller -f
kubectl logs -n flux-system deploy/helm-controller -f
```

### Suspend/Resume Reconciliation

```bash
# Suspend (for maintenance)
flux suspend kustomization apps

# Resume
flux resume kustomization apps
```

## 🛠️ Troubleshooting

### Flux Not Syncing

```bash
# Check Flux status
flux check

# Reconcile manually
flux reconcile source git flux-system
flux reconcile kustomization flux-system

# Check for errors
flux logs --level=error
```

### HelmRelease Stuck

```bash
# Get status
flux get helmrelease -A

# Check events
kubectl describe helmrelease <name> -n flux-system

# Force reconcile
flux reconcile helmrelease <name> -n flux-system
```

### Image Pull Errors

```bash
# For private registries, create image pull secret
kubectl create secret docker-registry regcred \
  --docker-server=<registry> \
  --docker-username=<username> \
  --docker-password=<password> \
  -n <namespace>

# Add to deployment
spec:
  template:
    spec:
      imagePullSecrets:
      - name: regcred
```

### Viewing Prometheus Metrics

FluxCD exports Prometheus metrics automatically:

```bash
# Port-forward Prometheus (via VPN)
kubectl port-forward -n monitoring svc/prometheus-operated 9090:9090

# Access metrics
# http://localhost:9090
# Query: gotk_reconcile_duration_seconds_bucket
```

## 🎯 Best Practices

### 1. Repository Structure

- ✅ Separate infrastructure and apps
- ✅ Use namespaces per tenant/team
- ✅ Version pin Helm charts
- ✅ Use dependencies between kustomizations

### 2. Git Workflow

- ✅ Use feature branches and PRs
- ✅ Require approvals for production
- ✅ Tag releases for rollback
- ✅ Automate validation with CI

### 3. Security

- ✅ Use Sealed Secrets for sensitive data
- ✅ Enable RBAC per namespace
- ✅ Scan images for vulnerabilities
- ✅ Limit repository access

### 4. Progressive Delivery

```yaml
# Example: Canary deployment with Flagger
apiVersion: flagger.app/v1beta1
kind: Canary
metadata:
  name: my-app
spec:
  targetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: my-app
  service:
    port: 80
  analysis:
    interval: 1m
    threshold: 5
    maxWeight: 50
    stepWeight: 10
    metrics:
    - name: request-success-rate
      thresholdRange:
        min: 99
```

## 📚 Additional Resources

- [FluxCD Documentation](https://fluxcd.io/docs/)
- [FluxCD GitHub](https://github.com/fluxcd/flux2)
- [GitOps Principles](https://opengitops.dev/)
- [Sealed Secrets](https://github.com/bitnami-labs/sealed-secrets)
- [Prometheus Operator](https://prometheus-operator.dev/)

## 🆘 Support

- **FluxCD Slack**: [https://cloud-native.slack.com/#fluxcd](https://cloud-native.slack.com/#fluxcd)
- **GitHub Issues**: [https://github.com/fluxcd/flux2/issues](https://github.com/fluxcd/flux2/issues)
- **Community**: [https://fluxcd.io/community/](https://fluxcd.io/community/)

## 🔄 Next Steps

1. **Set up image automation** for automatic container updates
2. **Configure notifications** (Slack, Teams, email)
3. **Enable Flagger** for progressive delivery
4. **Set up multi-cluster** management
5. **Implement policy enforcement** with OPA Gatekeeper
