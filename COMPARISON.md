# k0s vs k0rdent: Which Deployment Should I Use?

This repository contains two complementary Kubernetes deployment options for AWS:

## 📦 k0s Standalone Cluster (Root Directory)

**Best for:** Single cluster deployments, development environments, edge computing, or when you need a simple, lightweight Kubernetes cluster.

### Use Cases
- Development and testing environments
- Single production application cluster
- Edge computing deployments
- Learning Kubernetes
- Simple microservices platforms
- CI/CD runners
- Small to medium workloads (1-50 nodes)

### What You Get
- ✅ Single k0s Kubernetes cluster (v1.28+)
- ✅ Kosmotion observability (Prometheus + Grafana)
- ✅ FluxCD for GitOps
- ✅ Cert Manager for TLS automation
- ✅ Ingress NGINX
- ✅ Sealed Secrets
- ✅ Lens IDE support
- ✅ Private VPC deployment

### Quick Start
```bash
cd ./
./deploy.sh --vpc-id vpc-xxx --private-subnet-ids subnet-xxx,subnet-yyy --key-name my-key
```

**Documentation:** [README-CLOUDFORMATION.md](./README-CLOUDFORMATION.md)

---

## 🚀 k0rdent Management Cluster (k0rdent/ Directory)

**Best for:** Managing multiple Kubernetes clusters at scale, platform engineering teams building Internal Developer Platforms (IDPs), multi-cloud/hybrid deployments.

### Use Cases
- **Multi-cluster management** (10s to 1000s of clusters)
- **Platform Engineering**: Build golden paths and IDP frameworks
- **Multi-cloud orchestration**: AWS, Azure, GCP, on-premises
- **MLOps/AIOps platforms**: Specialized cluster templates for AI/ML workloads
- **Large organizations**: Centralized governance and policy enforcement
- **Cluster as a Service**: Self-service cluster provisioning for teams
- **Edge at scale**: Manage distributed edge clusters from central control plane

### What You Get
- ✅ k0s-based management cluster (larger instances: t3.xlarge+)
- ✅ **k0rdent Cluster Manager (KCM)**: Declarative multi-cluster lifecycle management
- ✅ **Cluster API (CAPI)** integration for infrastructure providers
- ✅ **Template-based provisioning**: Define clusters with YAML templates
- ✅ **GitOps-ready**: Full FluxCD integration for platform definitions
- ✅ Kosmotion observability for management cluster
- ✅ Support for managing child clusters across AWS, Azure, GCP, vSphere, bare metal
- ✅ Self-healing and automated cluster upgrades
- ✅ Lens IDE support for management cluster
- ✅ Private VPC deployment

### Quick Start
```bash
cd k0rdent/
./deploy.sh --vpc-id vpc-xxx --private-subnet-ids subnet-xxx,subnet-yyy --key-name my-key --instance-type t3.xlarge
```

**Documentation:** [k0rdent/README.md](./k0rdent/README.md)

---

## 🤔 Decision Matrix

| Factor | k0s Standalone | k0rdent Management |
|--------|---------------|-------------------|
| **Number of Clusters** | 1 | 1-1000+ |
| **Instance Size** | t3.medium+ | t3.xlarge+ (management overhead) |
| **Use Case** | Single application/workload | Platform for multiple teams/apps |
| **Management Overhead** | Low | Medium (managing the manager) |
| **Multi-cloud Support** | No (single AWS cluster) | Yes (manage clusters anywhere) |
| **Learning Curve** | Easy | Moderate |
| **Cost** | Lower (fewer resources) | Higher (management cluster + child clusters) |
| **Scalability** | Vertical (add nodes to cluster) | Horizontal (add clusters) |
| **Best For** | Apps & services | Platform engineering |

## 🏗️ Architecture Comparison

### k0s Standalone Architecture
```
┌─────────────────────────────────────────┐
│          AWS Private VPC                │
│                                         │
│  ┌────────────────────────────────┐   │
│  │     k0s Cluster                │   │
│  │                                 │   │
│  │  ┌──────────┐  ┌──────────┐   │   │
│  │  │Controller│  │  Workers │   │   │
│  │  └──────────┘  └──────────┘   │   │
│  │                                 │   │
│  │  Your Applications Run Here    │   │
│  └────────────────────────────────┘   │
└─────────────────────────────────────────┘
```

### k0rdent Architecture
```
┌─────────────────────────────────────────────────────────────────┐
│                    AWS Private VPC (Management)                 │
│                                                                 │
│  ┌───────────────────────────────────────────────────────┐    │
│  │        k0rdent Management Cluster (k0s)               │    │
│  │                                                        │    │
│  │  ┌──────────┐  ┌──────────┐                          │    │
│  │  │Controller│  │  Workers │                          │    │
│  │  └──────────┘  └──────────┘                          │    │
│  │                                                        │    │
│  │  ┌────────────────────────────────────────────────┐  │    │
│  │  │ k0rdent Components:                            │  │    │
│  │  │ - Cluster Manager (KCM)                       │  │    │
│  │  │ - Cluster API Providers                       │  │    │
│  │  │ - FluxCD GitOps                               │  │    │
│  │  │ - Observability (KOF)                         │  │    │
│  │  └────────────────────────────────────────────────┘  │    │
│  └───────────────────────────────────────────────────────┘    │
│                            │                                   │
│                            │ Manages                           │
│                            ▼                                   │
└─────────────────────────────────────────────────────────────────┘
         │                  │                   │
         │                  │                   │
         ▼                  ▼                   ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│ Child       │    │ Child       │    │ Child       │
│ Cluster 1   │    │ Cluster 2   │    │ Cluster N   │
│ (AWS)       │    │ (Azure)     │    │ (On-prem)   │
│             │    │             │    │             │
│ Your Apps   │    │ Your Apps   │    │ Your Apps   │
└─────────────┘    └─────────────┘    └─────────────┘
```

## 📝 Common Scenarios

### Scenario 1: Single Application Deployment
**Choose:** k0s Standalone
- Deploy your app to a dedicated cluster
- Full control and isolation
- Lower overhead

### Scenario 2: Multiple Teams, Multiple Applications
**Choose:** k0rdent Management
- Provision dedicated clusters per team
- Enforce organizational policies
- Central visibility and governance

### Scenario 3: Development → Staging → Production Pipeline
**Choose:** k0s Standalone (for small orgs) or k0rdent (for larger orgs)
- **Small org**: Deploy 3 separate k0s clusters
- **Large org**: Use k0rdent to manage dev/staging/prod clusters with templates

### Scenario 4: Multi-Region HA Application
**Choose:** k0rdent Management
- Deploy clusters in multiple AWS regions
- Centralized failover and traffic management
- Consistent configuration across regions

### Scenario 5: ML/AI Platform
**Choose:** k0rdent Management
- GPU-enabled cluster templates
- Specialized clusters for training vs inference
- Automated lifecycle for ephemeral training clusters

## 🔄 Can I Use Both?

**Yes!** Common patterns:

1. **Start with k0s standalone** for initial application deployment
2. **Migrate to k0rdent** when you need to manage multiple clusters
3. **k0rdent manages k0s clusters** - k0rdent can provision and manage k0s-based child clusters

## 📚 Next Steps

### For k0s Standalone:
1. Read [README-CLOUDFORMATION.md](./README-CLOUDFORMATION.md)
2. Review [PRIVATE-VPC-DEPLOYMENT.md](./PRIVATE-VPC-DEPLOYMENT.md)
3. Deploy with `./deploy.sh`
4. Configure [FluxCD](./FLUXCD-SETUP.md) for GitOps
5. Connect with [Lens IDE](./LENS_SETUP.md)

### For k0rdent:
1. Read [k0rdent/README.md](./k0rdent/README.md)
2. Deploy management cluster with `cd k0rdent && ./deploy.sh`
3. Configure infrastructure providers (AWS, Azure, etc.)
4. Create cluster templates for your use cases
5. Deploy child clusters declaratively

## 🆘 Still Not Sure?

**Start with k0s standalone if:**
- You're new to Kubernetes
- You need a cluster quickly
- You have a single application to deploy
- Your team is < 10 people

**Start with k0rdent if:**
- You manage 3+ Kubernetes clusters today
- You're building a platform for other teams
- You need multi-cloud/hybrid capabilities
- You have platform engineering resources

## 📞 Support

- **k0s Documentation**: https://docs.k0sproject.io
- **k0rdent Documentation**: https://docs.k0rdent.io
- **k0rdent Slack**: #k0rdent on CNCF Slack
- **Repository Issues**: https://github.com/k0rdent/k0rdent/issues
