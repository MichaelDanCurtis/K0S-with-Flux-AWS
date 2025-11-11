# Lens IDE Setup Guide for k0s Cluster

This guide will help you connect Lens IDE to your k0s cluster deployed on AWS.

## What is Lens?

Lens (OpenLens) is the most powerful Kubernetes IDE that provides real-time cluster monitoring, debugging, and management capabilities. It's perfect for working with your k0s cluster.

## Prerequisites

1. **Lens IDE installed** on your local machine
   - Download from: https://k8slens.dev/
   - Or use OpenLens: https://github.com/MuhammedKalkan/OpenLens

2. **SSH access** to your k0s controller node

3. **Cluster deployed** using the CloudFormation template

## Step 1: Retrieve the Controller Private IP & Kubeconfig

This cluster runs in a shared private VPC (no public IP). Use a VPN, a bastion jump host, or AWS Systems Manager (SSM) Session Manager for access.

### Get the Controller Private IP (CloudFormation Output)

```powershell
# Get the private controller IP from the stack outputs
$ControllerIP = (aws cloudformation describe-stacks `
   --stack-name k0s-kosmotion `
   --query 'Stacks[0].Outputs[?OutputKey==`ControllerPrivateIP`].OutputValue' `
   --output text)
Write-Host "Controller Private IP: $ControllerIP"
```

To find the controller instance ID (for SSM):

```powershell
aws ec2 describe-instances `
   --filters "Name=tag:aws:cloudformation:stack-name,Values=k0s-kosmotion" "Name=instance-state-name,Values=running" `
   --query 'Reservations[].Instances[?Tags[?Key==`Role` && Value==`controller`]].InstanceId' `
   --output text
```

### Option A: SSM Session (No inbound SSH required)

```powershell
$ControllerInstanceId = '<instance-id>'
aws ssm start-session --target $ControllerInstanceId
# Inside the session:
cat /home/ubuntu/lens-kubeconfig.yaml
```

Copy output locally into `lens-kubeconfig.yaml`.

### Option B: Bastion + SSH Jump

```powershell
ssh -J ubuntu@<bastion-host> ubuntu@${ControllerIP}
cat ~/lens-kubeconfig.yaml
```

### Option C: Direct SSH (VPN connected)

```powershell
ssh ubuntu@${ControllerIP}
cat ~/lens-kubeconfig.yaml
```

Save the kubeconfig locally:

```powershell
Set-Content -Path ./lens-kubeconfig.yaml -Value '<PASTE_CONTENTS>'
```

## Step 2: Import Kubeconfig into Lens

### Method 1: File Import

1. Open **Lens IDE**
2. Click on **Catalog** (or press `Ctrl/Cmd + Shift + S`)
3. Click **+** button or **Add Cluster**
4. Select **Add from kubeconfig**
5. Choose the downloaded `lens-kubeconfig.yaml` file
6. Click **Add Cluster(s)**

### Method 2: Manual Addition

1. Open **Lens IDE**
2. Go to **File** → **Add Cluster**
3. Paste the contents of `lens-kubeconfig.yaml`
4. Click **Add Cluster**

### Method 3: Direct File Location

1. Copy `lens-kubeconfig.yaml` to your `.kube` directory:

   ```powershell
   # Windows
   Copy-Item lens-kubeconfig.yaml $env:USERPROFILE\.kube\k0s-kosmotion-config
   
   # macOS/Linux
   cp lens-kubeconfig.yaml ~/.kube/k0s-kosmotion-config
   ```

2. In Lens, go to **File** → **Preferences** → **Kubernetes**
3. Add the path to your kubeconfig file

## Step 3: Connect to the Cluster

1. In Lens, you should now see **k0s-kosmotion-cluster** in your cluster list
2. Click on the cluster to connect
3. Lens will verify the connection and display your cluster dashboard

## Features Available in Lens

Once connected, you'll have access to:

### 1. **Workloads**

- View and manage Deployments, StatefulSets, DaemonSets
- Real-time pod status and logs
- Resource utilization graphs

### 2. **Configuration**

- ConfigMaps and Secrets management
- Resource Quotas and Limit Ranges

### 3. **Network**

- Services discovery
- Ingress configuration
- Network policies

### 4. **Storage**

- Persistent Volumes
- Persistent Volume Claims
- Storage Classes

### 5. **Monitoring**

Your cluster comes pre-configured with:

- **Prometheus** for metrics collection
- **Grafana** for visualization
- **Service Monitors** for automatic metrics discovery

Access Grafana directly (inside VPN / via tunnel):

```text
http://<CONTROLLER_IP>:30080
Username: admin
Password: admin (change on first login)
```

### 6. **Namespaces**

- Switch between namespaces easily
- View namespace resource quotas

### 7. **Helm Charts**

- Deploy applications from Helm repositories
- Manage releases

### 8. **Terminal**

- Built-in terminal access to pods
- Multi-pod terminal sessions

## Troubleshooting

### Connection Issues

**Problem**: Cannot connect to cluster

```powershell
# Verify the controller is accessible (from VPN / bastion context)
Test-NetConnection -ComputerName $ControllerIP -Port 6443

# Check if the API server is responding (use tunnel if created)
curl -k https://${ControllerIP}:6443/healthz
```

**Solution**: Ensure the security group allows port 6443 only from your VPC CIDR or specific bastion/VPN sources. Never open 6443 to the internet.

### Certificate Issues

**Problem**: Certificate verification failed

**Solution**: The kubeconfig includes the CA certificate. If issues persist:

```bash
# On the controller node (via SSM or SSH jump)
sudo k0s kubeconfig admin > new-kubeconfig.yaml
```

### Authentication Issues

**Problem**: Unauthorized errors

**Solution**: Regenerate the service account token:

```bash
# On the controller node
kubectl delete secret lens-user-token -n kube-system
kubectl create secret generic lens-user-token \
   --from-literal=token=$(kubectl create token lens-user -n kube-system) \
   -n kube-system
```

## Advanced Configuration

### Enable Metrics

Lens can show detailed metrics if your cluster has metrics-server installed:

```bash
# The cluster already has Prometheus, but you can also install metrics-server
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
```

### Custom Prometheus Queries

In Lens, you can add custom Prometheus queries:

1. Go to **Cluster Settings**
2. Navigate to **Metrics**
3. Add your Prometheus endpoint: `http://<CONTROLLER_IP>:30090`

### Add Multiple Contexts

If you have multiple clusters, you can merge kubeconfigs:

```powershell
# Windows PowerShell
$env:KUBECONFIG = "$env:USERPROFILE\.kube\config;$env:USERPROFILE\.kube\k0s-kosmotion-config"

# Update merged config
kubectl config view --flatten > $env:USERPROFILE\.kube\merged-config
```

## Lens Extensions

Enhance your Lens experience with extensions:

1. **Lens Metrics** - Advanced metrics visualization
2. **Lens Resource Map** - Visual resource relationships
3. **@alebcay/openlens-node-pod-menu** - Enhanced node/pod menus

Install extensions in Lens:

- Go to **File** → **Extensions**
- Browse or add extension packages

## Security Best Practices

1. **Use separate service accounts** for different users/teams
2. **Enable RBAC policies** for fine-grained access control
3. **Rotate tokens regularly**
4. **Use VPN or SSH tunneling** for production clusters

### SSH Tunnel Method (Recommended for Production)

Instead of exposing port 6443 publicly, use SSH tunneling (from bastion or VPN context):

```powershell
# Create SSH tunnel
ssh -L 6443:localhost:6443 -N ubuntu@${ControllerIP}
```

Then modify your kubeconfig to use `https://localhost:6443`

## Next Steps

1. **Deploy your first application** using Lens
2. **Explore Grafana dashboards** at `http://<CONTROLLER_IP>:30080` (reachable only inside the VPC / tunneled)
3. **Set up monitoring alerts** in Prometheus
4. **Configure Ingress** for your applications

## Useful Resources

Useful resources:

- [Lens Documentation](https://docs.k8slens.dev/)
- [k0s Documentation](https://docs.k0sproject.io/)
- [Prometheus Operator](https://prometheus-operator.dev/)
- [Grafana Dashboards](https://grafana.com/grafana/dashboards/)

## Support

For issues specific to:
Support links:

- **Lens**: <https://github.com/lensapp/lens/issues>
- **k0s**: <https://github.com/k0sproject/k0s/issues>
- **This deployment**: Check the CloudFormation stack events and EC2 instance logs
