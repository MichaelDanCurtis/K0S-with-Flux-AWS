# FluxCD Quick Reference

## Essential Commands

### Status & Health

```bash
# Check Flux installation
flux check

# Get all resources
flux get all

# Get kustomizations
flux get kustomizations

# Get helm releases
flux get helmreleases -A

# Get sources
flux get sources all
```

### Reconciliation

```bash
# Force reconcile everything
flux reconcile source git flux-system
flux reconcile kustomization flux-system

# Reconcile specific kustomization
flux reconcile kustomization apps
flux reconcile kustomization infrastructure

# Reconcile with source
flux reconcile kustomization apps --with-source
```

### Logs & Debugging

```bash
# All Flux logs
flux logs --all-namespaces --follow

# Specific controller
kubectl logs -n flux-system deploy/source-controller -f
kubectl logs -n flux-system deploy/kustomize-controller -f
kubectl logs -n flux-system deploy/helm-controller -f

# Error logs only
flux logs --level=error
```

### Suspend/Resume

```bash
# Suspend reconciliation (for maintenance)
flux suspend kustomization apps

# Resume
flux resume kustomization apps

# Suspend all
flux suspend kustomization --all
```

## Directory Structure

```
flux/
├── clusters/k0s-kosmotion/
│   └── flux-system-kustomization.yaml    # Main orchestration
├── infrastructure/                        # Infrastructure components
│   ├── kustomization.yaml
│   ├── sources/
│   │   └── helm-repositories.yaml
│   ├── ingress-nginx/
│   └── sealed-secrets/
└── apps/                                  # Applications
    ├── kustomization.yaml
    └── demo-app/
```

## Common Tasks

### Deploy New App

```bash
# 1. Create app directory
cd flux/apps
mkdir my-app

# 2. Add manifests (deployment, service, ingress)
# 3. Update kustomization.yaml
# 4. Commit & push

git add .
git commit -m "Add my-app"
git push

# 5. Force reconcile (optional)
flux reconcile kustomization apps
```

### Update Image

```bash
# Edit deployment.yaml
vim flux/apps/my-app/deployment.yaml
# Change image: nginx:1.25 -> nginx:1.26

git add .
git commit -m "Update my-app to nginx 1.26"
git push
```

### Deploy Helm Chart

```yaml
# flux/apps/redis/release.yaml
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
  targetNamespace: redis
  install:
    createNamespace: true
```

### Manage Secrets (Sealed Secrets)

```bash
# 1. Create secret locally
kubectl create secret generic my-secret \
  --from-literal=password=secret123 \
  --dry-run=client -o yaml > my-secret.yaml

# 2. Seal it
kubeseal --format=yaml < my-secret.yaml > my-sealed-secret.yaml

# 3. Commit sealed secret (safe!)
git add my-sealed-secret.yaml
git commit -m "Add sealed secret"
git push
```

## Troubleshooting

### HelmRelease Issues

```bash
# Get status
flux get helmrelease my-app -n flux-system

# Describe
kubectl describe helmrelease my-app -n flux-system

# Force reconcile
flux reconcile helmrelease my-app -n flux-system
```

### Kustomization Errors

```bash
# Get status
flux get kustomizations

# View events
kubectl describe kustomization apps -n flux-system

# Check build output
flux build kustomization apps --path ./flux/apps
```

### Source Issues

```bash
# Check git source
flux get sources git

# Reconcile source
flux reconcile source git flux-system

# Check authentication
kubectl get secret flux-system -n flux-system -o yaml
```

## Monitoring

### Prometheus Metrics

FluxCD exports metrics to Prometheus:

- `gotk_reconcile_duration_seconds`
- `gotk_reconcile_condition`
- `controller_runtime_reconcile_total`

Access via Grafana (NodePort 30080).

### Alerts

Set up alerts in Prometheus:

```yaml
groups:
- name: flux
  rules:
  - alert: FluxReconciliationFailure
    expr: gotk_reconcile_condition{type="Ready",status="False"} == 1
    for: 10m
    annotations:
      summary: "Flux reconciliation failing"
```

## Resources

- Docs: <https://fluxcd.io/docs/>
- GitHub: <https://github.com/fluxcd/flux2>
- Slack: cloud-native.slack.com #fluxcd
