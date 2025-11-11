# k0s + Kosmotion on AWS with CloudFormation (Private VPC)

Production-ready Kubernetes cluster deployment using k0s with Kosmotion observability features, deployed via AWS CloudFormation to **existing shared private VPCs**. Includes Lens IDE integration for powerful cluster management.

## 🌟 Also Available: k0rdent Multi-Cluster Management

Looking to manage multiple Kubernetes clusters at scale? Check out our **[k0rdent deployment](./k0rdent/)** for building Internal Developer Platforms (IDPs) with centralized multi-cluster management, GitOps, and platform engineering capabilities.

## 🚀 Features

- **k0s Kubernetes**: Lightweight, certified Kubernetes distribution
- **Kosmotion Integration**: Built-in observability with Prometheus & Grafana
- **FluxCD GitOps**: Pre-installed CI/CD pipeline for continuous delivery
- **CloudFormation**: Infrastructure as Code for AWS deployment
- **Private VPC Deployment**: Uses existing shared VPC with private subnets
- **Enterprise Ready**: Designed for corporate environments with VPN/bastion access
- **Lens IDE Support**: Pre-configured for seamless Lens IDE connection
- **Auto-scaling Workers**: Flexible worker node scaling across subnets
- **Production Ready**: Security groups, IAM roles, and monitoring included
- **Cert Manager**: Automated TLS certificate management
- **Ingress Controller**: Nginx ingress for external access
- **Sealed Secrets**: Secure secret management for GitOps

## ⚠️ Important: Private VPC Deployment

This deployment uses **existing shared private VPCs** and requires:
- ✅ Existing VPC with private subnets
- ✅ VPN or bastion host access to the VPC
- ✅ No public IPs assigned by default (secure by design)

**Quick Start: [PRIVATE-VPC-DEPLOYMENT.md](./PRIVATE-VPC-DEPLOYMENT.md)**

## 📋 Prerequisites

### Required
1. **AWS Account** with appropriate permissions
2. **AWS CLI** installed and configured
   ```powershell
   aws --version
   aws configure
   ```
3. **EC2 Key Pair** in your target AWS region
   ```powershell
   aws ec2 create-key-pair --key-name k0s-key --region us-east-1 --query 'KeyMaterial' --output text | Out-File -FilePath k0s-key.pem
   ```
4. **PowerShell** (Windows) or **Bash** (Linux/macOS)

### Optional but Recommended
5. **Lens IDE** for cluster management
   - Download: [https://k8slens.dev/](https://k8slens.dev/)

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────┐
│                    VPC                          │
│                 10.0.0.0/16                     │
│                                                 │
│  ┌────────────────────────────────────────┐   │
│  │         Public Subnet                   │   │
│  │          10.0.1.0/24                    │   │
│  │                                          │   │
│  │  ┌──────────────┐   ┌──────────────┐  │   │
│  │  │ Controller   │   │   Worker     │  │   │
│  │  │   Node(s)    │   │  Node(s)     │  │   │
│  │  │              │   │              │  │   │
│  │  │ - k0s        │   │ - k0s        │  │   │
│  │  │ - Prometheus │   │ - Workloads  │  │   │
│  │  │ - Grafana    │   │              │  │   │
│  │  │ - Ingress    │   │              │  │   │
│  │  └──────────────┘   └──────────────┘  │   │
│  │         │                   │          │   │
│  └─────────┼───────────────────┼──────────┘   │
│            │                   │              │
│      ┌─────┴───────────────────┴─────┐       │
│      │      Security Group           │       │
│      │  - SSH (22)                   │       │
│      │  - K8s API (6443)             │       │
│      │  - NodePort (30000-32767)     │       │
│      └───────────────────────────────┘       │
└─────────────────────────────────────────────────┘
                      │
                      ▼
              Internet Gateway
                      │
                      ▼
              Public Internet
                      │
                      ▼
                  Lens IDE
```

## 🎯 Quick Start

### Step 1: Clone or Download This Repository

```powershell
cd d:\Development\k0s-aws-deployment
```

### Step 2: Deploy the Cluster

```powershell
# Example: Deploy to existing private VPC
.\deploy.ps1 `
    -VpcId "vpc-0123456789abcdef0" `
    -PrivateSubnetIds "subnet-abc123","subnet-def456" `
    -VpcCidr "10.0.0.0/16" `
    -KeyName "your-key-name" `
    -Region "us-east-1"
```

**Required Parameters:**

- `VpcId`: Your existing shared VPC ID
- `PrivateSubnetIds`: Array of private subnet IDs (at least one)
- `VpcCidr`: CIDR block of your VPC (for security group rules)
- `KeyName`: Your EC2 key pair name

**Optional Parameters:**

- `SSHLocation`: CIDR for SSH access (defaults to VPC CIDR)
- `InstanceType`: EC2 instance type (default: t3.medium)
- `ControllerCount`: Number of controllers (default: 1)
- `WorkerCount`: Number of workers (default: 2)


**Parameters:**
- `-StackName`: CloudFormation stack name (default: `k0s-kosmotion`)
- `-Region`: AWS region (default: `us-east-1`)
- `-InstanceType`: EC2 instance type (default: `t3.medium`)
- `-KeyName`: **Required** - Your EC2 KeyPair name
- `-ControllerCount`: Number of controller nodes (default: `1`)
- `-WorkerCount`: Number of worker nodes (default: `2`)
- `-SSHLocation`: CIDR for SSH access (default: `0.0.0.0/0`)

**Example with custom parameters:**
```powershell
.\deploy.ps1 `
    -StackName "my-k0s-cluster" `
    -Region "us-west-2" `
    -InstanceType "t3.large" `
    -KeyName "my-keypair" `
    -ControllerCount 1 `
    -WorkerCount 3 `
    -SSHLocation "203.0.113.0/24"
```

### Step 3: Wait for Deployment

The deployment takes **5-10 minutes**. The script will:
1. Validate your AWS credentials
2. Check your EC2 KeyPair
3. Validate the CloudFormation template
4. Deploy the infrastructure
5. Configure k0s with Kosmotion features
6. Display cluster information

### Step 4: Verify Installation

```powershell
# Check cluster status
.\get-status.ps1

# Or SSH directly
$ControllerIP = (aws cloudformation describe-stacks --stack-name k0s-kosmotion --query 'Stacks[0].Outputs[?OutputKey==`ControllerPublicIP`].OutputValue' --output text)
ssh ubuntu@$ControllerIP
sudo k0s status
```

### Step 5: Connect with Lens IDE

See detailed instructions in **[LENS_SETUP.md](./LENS_SETUP.md)**

**Quick steps:**
```powershell
# Download Lens kubeconfig
scp ubuntu@${ControllerIP}:/home/ubuntu/lens-kubeconfig.yaml ./lens-kubeconfig.yaml

# Import into Lens IDE
# File → Add Cluster → Select lens-kubeconfig.yaml
```

## 📦 What Gets Installed

### Infrastructure
- **VPC**: Dedicated network with public subnet
- **EC2 Instances**: Controller and worker nodes
- **Security Groups**: Properly configured firewall rules
- **IAM Roles**: For AWS service integration
- **Elastic IP**: Static IP for controller

### Kubernetes Components
- **k0s**: Latest stable version
- **Calico CNI**: Networking (VXLAN mode)
- **etcd**: Distributed key-value store

### Observability Stack (Kosmotion)
- **Prometheus**: Metrics collection and storage
- **Grafana**: Visualization dashboards (port 30080)
- **AlertManager**: Alert routing and management
- **Service Monitors**: Auto-discovery of metrics

### CI/CD Pipeline

- **FluxCD**: Pre-installed GitOps continuous delivery
- **Helm Controller**: Declarative Helm chart management
- **Kustomize Controller**: Kustomization support
- **Source Controller**: Git repository synchronization
- **Notification Controller**: Alert and webhook support

### Additional Features
- **Cert Manager**: TLS certificate automation
- **Nginx Ingress**: HTTP/HTTPS routing (ports 30000/30001)
- **Metrics Server**: Resource metrics API

## 🔧 Management Scripts

### Deploy Cluster
```powershell
.\deploy.ps1 -KeyName "your-key"
```

### Get Cluster Status
```powershell
.\get-status.ps1
.\get-status.ps1 -Detailed
```

### Delete Cluster
```powershell
.\delete-stack.ps1
.\delete-stack.ps1 -Force  # Skip confirmation
```

## 📊 Accessing Services

After deployment, you can access:

### Kubernetes API
```
https://<CONTROLLER_IP>:6443
```

### Grafana Dashboard
```
http://<CONTROLLER_IP>:30080
Username: admin
Password: admin (change on first login)
```

### Ingress Endpoints
```
HTTP:  http://<CONTROLLER_IP>:30000
HTTPS: https://<CONTROLLER_IP>:30001
```

## 🔐 Security Considerations

### Production Recommendations

1. **Restrict SSH Access**
   ```powershell
   .\deploy.ps1 -KeyName "key" -SSHLocation "YOUR_IP/32"
   ```

2. **Use Private Subnets** for worker nodes (modify template)

3. **Enable VPN or Bastion Host** instead of public IPs

4. **Rotate Tokens Regularly**
   ```bash
   ssh ubuntu@<IP>
   sudo k0s token create --role worker
   ```

5. **Update Grafana Password** immediately after deployment

6. **Enable AWS CloudTrail** for audit logging

7. **Use AWS Secrets Manager** for sensitive data

## � GitOps CI/CD with FluxCD

**FluxCD is pre-installed** on your cluster! See the complete guide: **[FLUXCD-SETUP.md](./FLUXCD-SETUP.md)**

### Quick Bootstrap

```powershell
# 1. Get cluster access (via VPN/bastion)
scp ubuntu@<CONTROLLER_IP>:/home/ubuntu/lens-kubeconfig.yaml ./kubeconfig.yaml
$env:KUBECONFIG = "$PWD\kubeconfig.yaml"

# 2. Bootstrap with your Git repository
.\bootstrap-flux.ps1 `
  -GitHubOwner "your-org" `
  -GitHubRepo "k0s-gitops" `
  -GitHubToken "ghp_xxxxx"

# 3. Push flux/ manifests to your repo
cd /path/to/k0s-gitops
cp -r flux/* ./flux/
git add flux/
git commit -m "Add FluxCD configuration"
git push
```

**What you get:**

- 🚀 GitOps-based continuous delivery
- 🔧 Ingress NGINX (NodePort 30080/30443)
- 🔐 Sealed Secrets for secure secret management
- 📦 Demo application with Ingress
- 📊 Automatic Helm chart deployments

See [FLUXCD-QUICKREF.md](./FLUXCD-QUICKREF.md) for common commands.

## �🛠️ Customization

### Modify k0s Configuration

Edit `k0s-cloudformation.yaml` UserData section:

```yaml
spec:
  extensions:
    helm:
      charts:
        - name: my-custom-chart
          chartname: repo/chart
          version: "1.0.0"
          namespace: my-namespace
```

### Change Instance Types

```powershell
.\deploy.ps1 -KeyName "key" -InstanceType "t3.xlarge"
```

### Scale Workers

Update existing stack:
```powershell
.\deploy.ps1 -KeyName "key" -WorkerCount 5
```

### Add Additional Helm Charts

Edit the k0s config in `k0s-cloudformation.yaml`:
```yaml
charts:
  - name: additional-chart
    chartname: repo/chart
    namespace: namespace
```

## 📚 Common Operations

### Get Kubeconfig

```powershell
# Admin kubeconfig
ssh ubuntu@<CONTROLLER_IP> "sudo k0s kubeconfig admin" > kubeconfig

# Set environment variable
$env:KUBECONFIG = "$(Get-Location)\kubeconfig"

# Test connection
kubectl get nodes
```

### View Cluster Resources

```bash
ssh ubuntu@<CONTROLLER_IP>

# Nodes
sudo k0s kubectl get nodes

# All pods
sudo k0s kubectl get pods -A

# Services
sudo k0s kubectl get svc -A

# Deployments
sudo k0s kubectl get deploy -A
```

### Add Worker Node Manually

```bash
# On controller
sudo k0s token create --role worker > worker-token.txt

# On worker node
curl -sSLf https://get.k0s.sh | sudo sh
sudo k0s install worker --token-file worker-token.txt
sudo k0s start
```

### View Logs

```bash
# k0s controller logs
sudo journalctl -u k0scontroller -f

# k0s worker logs
sudo journalctl -u k0sworker -f

# Pod logs
sudo k0s kubectl logs -n <namespace> <pod-name>
```

## 🐛 Troubleshooting

### Stack Creation Fails

```powershell
# Check CloudFormation events
aws cloudformation describe-stack-events --stack-name k0s-kosmotion --region us-east-1 | ConvertFrom-Json | Select-Object -First 10
```

### Cannot Connect to Controller

```powershell
# Verify security group rules
aws ec2 describe-security-groups --filters "Name=tag:aws:cloudformation:stack-name,Values=k0s-kosmotion" --region us-east-1

# Test connectivity
Test-NetConnection -ComputerName <CONTROLLER_IP> -Port 6443
```

### k0s Not Starting

```bash
ssh ubuntu@<CONTROLLER_IP>

# Check service status
sudo systemctl status k0scontroller

# View logs
sudo journalctl -u k0scontroller -n 100

# Check installation log
cat /var/log/user-data.log
```

### Pods Not Running

```bash
# Check pod status
sudo k0s kubectl get pods -A

# Describe pod
sudo k0s kubectl describe pod <pod-name> -n <namespace>

# Check node resources
sudo k0s kubectl top nodes
```

### Lens Cannot Connect

1. Verify kubeconfig is correct
2. Check firewall rules
3. Test API endpoint:
   ```powershell
   curl -k https://<CONTROLLER_IP>:6443/healthz
   ```
4. Regenerate Lens kubeconfig (see LENS_SETUP.md)

## 💰 Cost Estimation

Approximate monthly costs (us-east-1):

| Resource | Quantity | Cost/Month |
|----------|----------|------------|
| t3.medium EC2 (controller) | 1 | ~$30 |
| t3.medium EC2 (worker) | 2 | ~$60 |
| EBS Storage (50GB each) | 3 | ~$15 |
| Elastic IP | 1 | ~$3.60 |
| Data Transfer | Variable | ~$10+ |
| **Total** | | **~$118.60** |

> **Note**: Costs vary by region and usage. Use AWS Cost Calculator for accurate estimates.

## 🔄 Updates and Maintenance

### Update k0s Version

```bash
ssh ubuntu@<CONTROLLER_IP>
sudo k0s version
sudo k0s update
```

### Update Helm Charts

```bash
# Update specific chart
sudo k0s kubectl helm upgrade <chart-name> <repo/chart> -n <namespace>
```

### Backup etcd

```bash
sudo k0s etcd snapshot
```

## 📖 Documentation

- **Lens Setup**: [LENS_SETUP.md](./LENS_SETUP.md)
- **k0s Documentation**: [https://docs.k0sproject.io/](https://docs.k0sproject.io/)
- **CloudFormation**: [AWS CloudFormation Docs](https://docs.aws.amazon.com/cloudformation/)
- **Prometheus Operator**: [https://prometheus-operator.dev/](https://prometheus-operator.dev/)

## 🤝 Contributing

Contributions welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## 📄 License

This project is provided as-is for educational and production use.

## 🆘 Support

For issues:
1. Check the troubleshooting section
2. Review CloudFormation stack events
3. Check EC2 instance system logs
4. SSH to controller and check `/var/log/user-data.log`

## 🎓 Learn More

- **k0s**: Zero friction Kubernetes - [https://k0sproject.io/](https://k0sproject.io/)
- **Kosmotion**: k0s observability features
- **Lens IDE**: Kubernetes IDE - [https://k8slens.dev/](https://k8slens.dev/)
- **AWS CloudFormation**: Infrastructure as Code

## ✨ Credits

Built with:
- k0s by Mirantis
- Prometheus & Grafana
- Cert Manager by Jetstack
- Nginx Ingress Controller
- AWS CloudFormation

---

**Happy Clustering! 🚀**

For questions or issues, please check the documentation or create an issue in the repository.
