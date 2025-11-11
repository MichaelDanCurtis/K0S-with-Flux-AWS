# K0S with Flux - AWS

Production-ready Kubernetes deployment solution for AWS featuring k0s, FluxCD GitOps, and optional multi-cluster management with k0rdent.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![CloudFormation](https://img.shields.io/badge/IaC-CloudFormation-orange)](https://aws.amazon.com/cloudformation/)
[![k0s](https://img.shields.io/badge/Kubernetes-k0s-326CE5)](https://k0sproject.io/)
[![FluxCD](https://img.shields.io/badge/GitOps-FluxCD-5468FF)](https://fluxcd.io/)

## 🎯 What This Repository Provides

This repository contains **two complementary deployment options** for running Kubernetes on AWS with enterprise-grade features:

### 1️⃣ k0s Standalone Cluster (Main Directory)
A single, production-ready Kubernetes cluster with observability and GitOps built-in.

**Perfect for:**
- Single application deployments
- Development and testing environments
- Edge computing
- Small to medium workloads (1-50 nodes)
- Teams new to Kubernetes

### 2️⃣ k0rdent Multi-Cluster Management (`k0rdent/` Directory)
A Kubernetes-native platform for managing hundreds or thousands of clusters at scale.

**Perfect for:**
- Platform engineering teams
- Multi-cloud/hybrid deployments
- Managing multiple environments (dev/staging/prod)
- Building Internal Developer Platforms (IDPs)
- Large organizations with 10+ clusters

## 🚀 Quick Start

### Deploy k0s Standalone Cluster

```bash
# Clone the repository
git clone https://github.com/MichaelDanCurtis/K0S-with-Flux-AWS.git
cd K0S-with-Flux-AWS

# Deploy (PowerShell)
.\deploy.ps1 -VpcId vpc-xxx -PrivateSubnetIds subnet-xxx,subnet-yyy -KeyName my-key

# Deploy (Bash)
./deploy.sh --vpc-id vpc-xxx --private-subnet-ids subnet-xxx,subnet-yyy --key-name my-key
```

### Deploy k0rdent Management Cluster

```bash
cd k0rdent

# Deploy with larger instance for management overhead
./deploy.sh --vpc-id vpc-xxx --private-subnet-ids subnet-xxx,subnet-yyy \
  --key-name my-key --instance-type t3.xlarge
```

## 📋 Features

### k0s Standalone Cluster

- ✅ **k0s Kubernetes** - Lightweight, certified Kubernetes (v1.28+)
- ✅ **Kosmotion Observability** - Pre-configured Prometheus + Grafana
- ✅ **FluxCD GitOps** - Continuous delivery pipeline included
- ✅ **CloudFormation IaC** - Declarative AWS infrastructure
- ✅ **Private VPC Ready** - Enterprise security by default
- ✅ **Lens IDE Support** - Pre-configured for visual management
- ✅ **Cert Manager** - Automated TLS certificates
- ✅ **Ingress NGINX** - Production-ready ingress controller
- ✅ **Sealed Secrets** - Secure secret management

### k0rdent Multi-Cluster Platform

- ✅ **Multi-Cluster Management** - Manage 10s to 1000s of clusters
- ✅ **Kubernetes Cluster API** - Infrastructure-agnostic provisioning
- ✅ **Template-Based Provisioning** - Reusable cluster definitions
- ✅ **Multi-Cloud Support** - AWS, Azure, GCP, on-premises, edge
- ✅ **Self-Healing** - Automated lifecycle management
- ✅ **Policy Enforcement** - Centralized governance
- ✅ **GitOps-Native** - Full FluxCD integration

## 📚 Documentation

### Getting Started
- **[README-CLOUDFORMATION.md](./README-CLOUDFORMATION.md)** - Complete k0s deployment guide
- **[PRIVATE-VPC-DEPLOYMENT.md](./PRIVATE-VPC-DEPLOYMENT.md)** - Quick start for private VPC
- **[k0rdent/README.md](./k0rdent/README.md)** - k0rdent multi-cluster guide
- **[COMPARISON.md](./COMPARISON.md)** - Which deployment should I choose?

### Configuration & Operations
- **[FLUXCD-SETUP.md](./FLUXCD-SETUP.md)** - Complete GitOps configuration guide
- **[FLUXCD-QUICKREF.md](./FLUXCD-QUICKREF.md)** - Quick reference commands
- **[LENS_SETUP.md](./LENS_SETUP.md)** - Lens IDE connection guide

## 🏗️ Architecture

### k0s Standalone
```
┌─────────────────────────────────────────┐
│          AWS Private VPC                │
│  ┌────────────────────────────────┐    │
│  │     k0s Cluster                │    │
│  │  • Controller + Workers        │    │
│  │  • Kosmotion (Prometheus)      │    │
│  │  • FluxCD GitOps               │    │
│  │  • Your Applications           │    │
│  └────────────────────────────────┘    │
└─────────────────────────────────────────┘
```

### k0rdent Multi-Cluster
```
┌──────────────────────────────────────────┐
│    k0rdent Management Cluster            │
│    • Cluster Manager (KCM)               │
│    • Cluster API Providers               │
│    • GitOps Templates                    │
└──────────────┬───────────────────────────┘
               │ Manages
       ┌───────┴────────┬──────────┐
       ▼                ▼          ▼
   ┌────────┐      ┌────────┐  ┌────────┐
   │Child   │      │Child   │  │Child   │
   │Cluster │      │Cluster │  │Cluster │
   │(AWS)   │      │(Azure) │  │(GCP)   │
   └────────┘      └────────┘  └────────┘
```

## 🔧 Prerequisites

- **AWS Account** with appropriate permissions
- **AWS CLI** configured with credentials
- **Existing VPC** with private subnets
- **EC2 Key Pair** in target region
- **VPN or Bastion Host** for private VPC access
- **PowerShell** (Windows) or **Bash** (Linux/macOS)

Optional but recommended:
- **Lens IDE** for cluster management
- **kubectl** CLI
- **Helm** v3+

## 💻 Deployment Scripts

Both PowerShell and Bash versions included:

| Script | Purpose |
|--------|---------|
| `deploy.ps1` / `deploy.sh` | Deploy or update CloudFormation stack |
| `delete-stack.ps1` / `delete-stack.sh` | Safely delete stack |
| `get-status.ps1` / `get-status.sh` | View cluster status and outputs |
| `bootstrap-flux.ps1` / `bootstrap-flux.sh` | Configure FluxCD GitOps |

## 📊 What Gets Deployed

### k0s Cluster Infrastructure
- EC2 instances for controller and worker nodes
- Security groups with VPC-only access
- IAM roles with appropriate permissions
- Auto-scaling group for workers
- SSM Session Manager support

### Pre-Installed Components
- k0s Kubernetes v1.28+
- Prometheus (metrics collection)
- Grafana (dashboards on NodePort 30080)
- Alertmanager (alert management)
- Cert Manager (TLS automation)
- FluxCD (GitOps CD pipeline)
- Ingress NGINX (optional via FluxCD)
- Sealed Secrets (optional via FluxCD)

### k0rdent Additional Components
- k0rdent Cluster Manager (KCM)
- Cluster API core + providers
- Enhanced IAM for multi-cluster provisioning

## 🔐 Security

- **Private VPC deployment** - No public IPs by default
- **VPC-only security groups** - All ingress restricted to VPC CIDR
- **IAM roles** with least-privilege permissions
- **Encrypted EBS volumes** (gp3)
- **SSM Session Manager** - Secure shell access without SSH keys
- **Network isolation** - Separate security groups per cluster

## 📈 Monitoring & Observability

- **Grafana Dashboard**: `http://<controller-ip>:30080` (admin/admin)
- **Prometheus**: `http://<controller-ip>:30090`
- **Kubernetes Dashboard**: Via Lens IDE
- **FluxCD Status**: `flux get kustomizations`
- **Cluster Metrics**: Pre-configured ServiceMonitors

## 🛠️ Example: Deploy with FluxCD

```bash
# 1. Deploy cluster
./deploy.sh --vpc-id vpc-xxx --private-subnet-ids subnet-xxx,subnet-yyy --key-name my-key

# 2. Connect via VPN/bastion and get kubeconfig
scp ubuntu@<controller-ip>:~/kubeconfig.yaml ./kubeconfig.yaml

# 3. Bootstrap FluxCD with your Git repo
./bootstrap-flux.sh --github-owner myorg --github-repo k0s-gitops --github-token ghp_xxx

# 4. Deploy applications via GitOps
# Add manifests to flux/ directory and push to Git
```

## 🎓 Learning Resources

- **k0s Documentation**: https://docs.k0sproject.io
- **FluxCD Documentation**: https://fluxcd.io/docs/
- **k0rdent Documentation**: https://docs.k0rdent.io
- **AWS CloudFormation**: https://docs.aws.amazon.com/cloudformation/
- **Lens IDE**: https://k8slens.dev/

## 🤝 Contributing

Contributions welcome! Feel free to:
- Open issues for bugs or feature requests
- Submit pull requests with improvements
- Share your deployment experiences
- Suggest documentation enhancements

## 📝 License

MIT License - See LICENSE file for details

## 🆘 Troubleshooting

### Common Issues

**Problem**: Can't access cluster API
- **Solution**: Verify VPN/bastion connection to private VPC

**Problem**: FluxCD not reconciling
- **Solution**: Check `flux logs --all-namespaces`

**Problem**: Grafana not accessible
- **Solution**: Wait 3-5 minutes after deployment for k0s installation to complete

**Problem**: Worker nodes not joining
- **Solution**: Check SSM Parameter Store for join token

See individual documentation files for detailed troubleshooting guides.

## 🌟 Star This Repository

If you find this project useful, please consider giving it a star! It helps others discover this deployment solution.

## 📞 Support

For issues specific to:
- **k0s**: https://github.com/k0sproject/k0s/issues
- **FluxCD**: https://github.com/fluxcd/flux2/issues
- **k0rdent**: https://github.com/k0rdent/k0rdent/issues
- **This deployment**: Open an issue in this repository

---

**Built with ❤️ for the Kubernetes community**

Deploy once, scale forever. 🚀
