# k0rdent Management Cluster Deployment on AWS

Deploy a k0rdent management cluster on AWS using CloudFormation for multi-cluster Kubernetes management at scale.

## What is k0rdent?

k0rdent is an open-source Kubernetes-native platform for building, deploying, and managing Internal Developer Platforms (IDPs) at scale. It acts as a "super control plane" that orchestrates and manages multiple Kubernetes clusters across any cloud or infrastructure.

### Key Features

- **Multi-Cluster Management**: Manage hundreds or thousands of Kubernetes clusters from a single control plane
- **Declarative & GitOps-Ready**: Define clusters and platforms using modular templates
- **Multi-Cloud Support**: Seamless management across AWS, Azure, GCP, on-premises, and edge
- **Platform Engineering**: Build IDPs with golden paths for self-service and compliance
- **Modern Workloads**: Optimized for AI/ML, MLOps, AIOps, and traditional applications
- **Lifecycle Management**: Automated provisioning, upgrades, scaling, and self-healing

### Architecture

k0rdent extends Kubernetes using Cluster API (CAPI) principles:

1. **Management Cluster**: Central k0s cluster running k0rdent components
2. **k0rdent Cluster Manager (kcm)**: Lifecycle management of child clusters
3. **k0rdent State Manager (ksm)**: Configuration and policy management (integrated with kcm)
4. **k0rdent Observability (kof)**: Monitoring, events, and logs

## Deployment Overview

This deployment creates a k0s-based management cluster optimized for k0rdent:

- **Private VPC**: Secure deployment in existing AWS VPC with private subnets
- **k0s Foundation**: Lightweight Kubernetes distribution (v1.28+)
- **k0rdent Components**: Pre-installed KCM, KOF, and required CRDs
- **Observability**: Prometheus, Grafana (Kosmotion stack)
- **FluxCD**: Optional GitOps CI/CD pipeline
- **Lens IDE Support**: Pre-configured kubeconfig for management

## Prerequisites

### Required

1. **AWS Account** with appropriate permissions
2. **AWS CLI** configured with credentials
3. **Existing VPC** with private subnets
4. **VPN or Bastion** for private VPC access
5. **EC2 Key Pair** in target region
6. **PowerShell** (Windows) or **Bash** (Linux/macOS)

### Optional but Recommended

7. **Lens IDE** for cluster management
8. **kubectl** CLI for command-line management
9. **Helm** v3+ for additional deployments

## Quick Start

### 1. Deploy Management Cluster

#### PowerShell (Windows)
```powershell
cd k0rdent
.\deploy.ps1 `
  -VpcId vpc-xxx `
  -PrivateSubnetIds subnet-xxx,subnet-yyy `
  -VpcCidr 10.0.0.0/16 `
  -KeyName my-key `
  -InstanceType t3.xlarge `
  -StackName k0rdent-mgmt
```

#### Bash (Linux/macOS)
```bash
cd k0rdent
./deploy.sh \
  --vpc-id vpc-xxx \
  --private-subnet-ids subnet-xxx,subnet-yyy \
  --vpc-cidr 10.0.0.0/16 \
  --key-name my-key \
  --instance-type t3.xlarge \
  --stack-name k0rdent-mgmt
```

### 2. Access Management Cluster

Connect via VPN/bastion, then SSH to the controller:

```bash
ssh ubuntu@<controller-private-ip>
```

### 3. Verify k0rdent Installation

```bash
# Check k0s status
sudo k0s status

# View k0rdent components
sudo k0s kubectl get pods -n kcm-system
sudo k0s kubectl get pods -n kof-system

# Check cluster readiness
sudo k0s kubectl get nodes
sudo k0s kubectl get crds | grep k0rdent
```

### 4. Configure Lens IDE

Download kubeconfig:
```bash
scp ubuntu@<controller-private-ip>:/home/ubuntu/lens-kubeconfig.yaml ./k0rdent-kubeconfig.yaml
```

Import into Lens IDE for visual management.

## Deployment Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `StackName` | CloudFormation stack name | `k0rdent-mgmt` |
| `Region` | AWS region | `us-east-1` |
| `VpcId` | Existing VPC ID | Required |
| `PrivateSubnetIds` | Comma-separated private subnet IDs | Required |
| `VpcCidr` | VPC CIDR for security group rules | `10.0.0.0/16` |
| `KeyName` | EC2 key pair name | Required |
| `InstanceType` | EC2 instance type (recommend t3.xlarge or larger) | `t3.xlarge` |
| `ControllerCount` | Number of controller nodes | `1` |
| `WorkerCount` | Number of worker nodes | `2` |
| `SSHLocation` | CIDR for SSH access | `10.0.0.0/16` |

**Note**: k0rdent management clusters benefit from larger instance types (t3.xlarge or m5.xlarge) due to the overhead of managing multiple child clusters.

## Post-Deployment: Configure k0rdent

### 1. Add Infrastructure Provider Credentials

k0rdent uses Cluster API providers to manage child clusters. Configure providers for your target infrastructure:

#### AWS Provider
```bash
# Create AWS credentials secret
kubectl create secret generic aws-credentials \
  --from-literal=AccessKeyID=$AWS_ACCESS_KEY_ID \
  --from-literal=SecretAccessKey=$AWS_SECRET_ACCESS_KEY \
  -n kcm-system

# Apply AWS provider credentials
kubectl apply -f aws-cluster-identity.yaml
```

#### Azure Provider
```bash
# Create Azure credentials secret
kubectl create secret generic azure-credentials \
  --from-literal=clientID=$AZURE_CLIENT_ID \
  --from-literal=clientSecret=$AZURE_CLIENT_SECRET \
  --from-literal=subscriptionID=$AZURE_SUBSCRIPTION_ID \
  --from-literal=tenantID=$AZURE_TENANT_ID \
  -n kcm-system
```

### 2. Deploy Child Clusters

Create a managed cluster definition:

```yaml
# child-cluster.yaml
apiVersion: k0rdent.mirantis.com/v1alpha1
kind: ManagedCluster
metadata:
  name: production-cluster
  namespace: kcm-system
spec:
  template: aws-standalone-cp
  credential: aws-credentials
  config:
    clusterIdentity:
      name: aws-cluster-identity
      namespace: kcm-system
    region: us-east-1
    controlPlane:
      instanceType: t3.large
    worker:
      instanceType: t3.medium
      replicas: 3
```

Apply the cluster:
```bash
kubectl apply -f child-cluster.yaml

# Watch cluster provisioning
kubectl get managedcluster -n kcm-system -w
```

### 3. Configure GitOps (Optional)

Enable FluxCD for GitOps management of k0rdent configurations:

```bash
# From your workstation (via VPN/bastion)
cd k0rdent
./bootstrap-flux.sh \
  --github-owner myorg \
  --github-repo k0rdent-gitops \
  --github-token ghp_xxx \
  --kubeconfig ./k0rdent-kubeconfig.yaml
```

## Accessing Services

### Kubernetes API
```bash
https://<controller-private-ip>:6443
```

### Grafana Dashboard
```bash
http://<controller-private-ip>:30080
# Default credentials: admin/admin
```

### Prometheus
```bash
http://<controller-private-ip>:9090
```

## Management Commands

### Get Cluster Status
```bash
# PowerShell
.\get-status.ps1 -StackName k0rdent-mgmt

# Bash
./get-status.sh --stack-name k0rdent-mgmt --detailed
```

### View Managed Clusters
```bash
kubectl get managedcluster -A
kubectl describe managedcluster <cluster-name> -n kcm-system
```

### Check k0rdent Components
```bash
# Cluster Manager
kubectl get pods -n kcm-system
kubectl logs -n kcm-system -l app=kcm

# Observability
kubectl get pods -n kof-system
```

### Delete Stack
```bash
# PowerShell
.\delete-stack.ps1 -StackName k0rdent-mgmt

# Bash
./delete-stack.sh --stack-name k0rdent-mgmt
```

## Documentation

- **k0rdent-cloudformation.yaml** - CloudFormation template for management cluster
- **K0RDENT-SETUP.md** - Detailed setup and configuration guide
- **K0RDENT-EXAMPLES.md** - Example cluster definitions and templates
- **LENS_SETUP.md** - Lens IDE configuration (in parent directory)
- **FLUXCD-SETUP.md** - GitOps setup (in parent directory)

## Official k0rdent Resources

- **Website**: https://k0rdent.io
- **Documentation**: https://docs.k0rdent.io
- **GitHub**: https://github.com/k0rdent/k0rdent
- **Application Catalog**: https://catalog.k0rdent.io
- **Slack**: #k0rdent on CNCF Slack

## Architecture Considerations

### Sizing Recommendations

| Use Case | Instance Type | Controllers | Workers | Notes |
|----------|--------------|-------------|---------|-------|
| Development/Testing | t3.xlarge | 1 | 2 | Up to 10 child clusters |
| Small Production | m5.xlarge | 1 | 3 | Up to 50 child clusters |
| Medium Production | m5.2xlarge | 3 | 5 | Up to 200 child clusters |
| Large Production | m5.4xlarge | 3 | 7 | 200+ child clusters |

### Storage Considerations

- **etcd**: Management cluster etcd stores all child cluster state
- **Backups**: Implement regular etcd backups (Velero, native backups)
- **Monitoring**: Track etcd performance metrics as cluster count grows

### Network Design

- **Private VPC**: All management traffic stays within VPC
- **Child Clusters**: Can be in same or different VPCs (use VPC peering/TGW)
- **API Access**: Management cluster API should be accessible to child clusters

## Troubleshooting

### k0rdent Components Not Ready
```bash
# Check controller logs
kubectl logs -n kcm-system deployment/kcm-controller-manager

# Verify CRDs installed
kubectl get crds | grep k0rdent
```

### Child Cluster Provisioning Fails
```bash
# Check managed cluster status
kubectl describe managedcluster <name> -n kcm-system

# View provider logs
kubectl logs -n capi-system -l cluster.x-k8s.io/provider=infrastructure-aws
```

### Access Issues
- Verify VPN/bastion connectivity to private VPC
- Check security group rules allow access from your IP
- Ensure KeyPair matches the one specified in deployment

## Support

For issues and questions:
1. Check [k0rdent documentation](https://docs.k0rdent.io)
2. Search [GitHub issues](https://github.com/k0rdent/k0rdent/issues)
3. Join [#k0rdent on CNCF Slack](https://cloud-native.slack.com/archives/C08A63Q4NCD)

## License

Apache License 2.0

k0rdent is an open-source project originated by Mirantis.
