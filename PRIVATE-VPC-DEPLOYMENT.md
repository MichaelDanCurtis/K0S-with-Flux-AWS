# k0s + Kosmotion on AWS - Private VPC Deployment

Quick reference guide for deploying k0s with Kosmotion to an existing shared private VPC using AWS CloudFormation.

## Key Changes from Previous Version

- ✅ Uses **existing shared VPC** (no new VPC created)
- ✅ Deploys to **private subnets** (no public IPs by default)
- ✅ Requires **VPN or bastion host** access
- ✅ Suitable for **enterprise/production environments**

## Prerequisites

1. **Existing AWS VPC** (shared VPC)
2. **Private Subnet IDs** (at least one, can be multiple for HA)
3. **VPN or Bastion Host** configured for VPC access
4. **EC2 Key Pair** in your region
5. **AWS CLI** configured

## Quick Start

### Step 1: Identify Your VPC and Subnets

```powershell
# List VPCs
aws ec2 describe-vpcs --region us-east-1 --output table

# List private subnets in your VPC
aws ec2 describe-subnets --filters "Name=vpc-id,Values=vpc-xxxxx" --region us-east-1 --output table
```

### Step 2: Deploy the Cluster

```powershell
.\deploy.ps1 `
    -VpcId "vpc-xxxxxxxxxxxxx" `
    -PrivateSubnetIds @("subnet-xxxxx", "subnet-yyyyy") `
    -KeyName "your-key-name" `
    -Region "us-east-1" `
    -ControllerCount 1 `
    -WorkerCount 2
```

**Required Parameters:**
- `-VpcId`: ID of your existing shared VPC
- `-PrivateSubnetIds`: Array of private subnet IDs
- `-KeyName`: EC2 KeyPair name for SSH access

**Optional Parameters:**
- `-StackName`: CloudFormation stack name (default: `k0s-kosmotion`)
- `-Region`: AWS region (default: `us-east-1`)
- `-InstanceType`: EC2 instance type (default: `t3.medium`)
- `-ControllerCount`: Number of controllers (default: `1`)
- `-WorkerCount`: Number of workers (default: `2`)
- `-SSHLocation`: CIDR for SSH access (default: `10.0.0.0/8`)
- `-AssignPublicIp`: Whether to assign public IPs (default: `false`)

### Step 3: Access the Cluster

**Connect via VPN or Bastion:**
1. Connect to your VPC network (VPN or bastion host)
2. Get the controller private IP from stack outputs
3. SSH to the controller

```powershell
# Get controller IP
$ControllerIP = (aws cloudformation describe-stacks --stack-name k0s-kosmotion --query 'Stacks[0].Outputs[?OutputKey==`ControllerPrivateIP`].OutputValue' --output text)

# SSH (requires VPC network access)
ssh ubuntu@$ControllerIP
```

### Step 4: Get Kubeconfig for Lens

```powershell
# Download kubeconfig (via VPN/bastion)
scp ubuntu@${ControllerIP}:/home/ubuntu/lens-kubeconfig.yaml ./lens-kubeconfig.yaml

# Import into Lens IDE
# Note: Lens also needs network access to the VPC
```

## Example Deployments

### Single Controller with Workers in Multiple Subnets

```powershell
.\deploy.ps1 `
    -VpcId "vpc-0123456789abcdef0" `
    -PrivateSubnetIds @("subnet-111", "subnet-222", "subnet-333") `
    -KeyName "production-key" `
    -Region "us-west-2" `
    -InstanceType "t3.large" `
    -WorkerCount 3
```

### High-Availability Setup (Multiple Controllers)

```powershell
.\deploy.ps1 `
    -VpcId "vpc-0123456789abcdef0" `
    -PrivateSubnetIds @("subnet-aaa", "subnet-bbb", "subnet-ccc") `
    -KeyName "ha-key" `
    -Region "eu-west-1" `
    -InstanceType "t3.xlarge" `
    -ControllerCount 3 `
    -WorkerCount 5
```

### Development Environment (Single Node)

```powershell
.\deploy.ps1 `
    -VpcId "vpc-dev123" `
    -PrivateSubnetIds @("subnet-dev-private") `
    -KeyName "dev-key" `
    -WorkerCount 0  # Controller-only, no workers
```

## Network Requirements

### Security Group Rules Created

The CloudFormation template creates a security group with these rules:

**Inbound:**
- SSH (22) - from `SSHLocation` parameter
- Kubernetes API (6443) - from anywhere (filtered by VPC)
- k0s join API (9443) - from VPC CIDR
- Konnectivity (8132-8133) - from VPC CIDR
- etcd (2379-2380) - from VPC CIDR
- Kubelet (10250) - from VPC CIDR
- NodePort Services (30000-32767) - from anywhere
- Prometheus (9090) - from anywhere (for Lens metrics)
- Internal cluster communication - all protocols

**Outbound:**
- All traffic allowed

### VPN/Bastion Requirements

To access the cluster, you need:

1. **VPN Connection** to the VPC, OR
2. **Bastion Host** in a public subnet with access to private subnets
3. **Security Group Rules** allowing SSH from your VPN/bastion

## Accessing Services

All services are accessible via private IPs within the VPC:

| Service | Port | URL Format |
|---------|------|------------|
| Kubernetes API | 6443 | `https://<private-ip>:6443` |
| Grafana | 30080 | `http://<private-ip>:30080` |
| Prometheus | 30090 | `http://<private-ip>:30090` |
| Ingress HTTP | 30000 | `http://<private-ip>:30000` |
| Ingress HTTPS | 30001 | `https://<private-ip>:30001` |

## Troubleshooting

### Cannot Connect to Controller

**Issue:** SSH connection times out

**Solutions:**
1. Verify you're connected to the VPC network (VPN/bastion)
2. Check security group allows SSH from your IP/network
3. Verify the controller instance is running
4. Test network connectivity: `Test-NetConnection -ComputerName <PRIVATE_IP> -Port 22`

### Lens Cannot Connect

**Issue:** Lens IDE cannot reach the Kubernetes API

**Solutions:**
1. Ensure you're connected to the VPC network
2. Verify the kubeconfig uses the private IP
3. Test API endpoint: `curl -k https://<PRIVATE_IP>:6443/healthz`
4. Consider setting up a kubectl proxy on your local machine

### No Public IP Assigned

**Issue:** Need public IP for testing

**Solution:** Deploy with public IP enabled:
```powershell
.\deploy.ps1 -VpcId "vpc-xxx" -PrivateSubnetIds @("subnet-xxx") -KeyName "key" -AssignPublicIp "true"
```

**Note:** Ensure your subnets have a route to an internet gateway if using public IPs.

## Architecture

```
┌─────────────────────────────────────────────────┐
│              Shared Private VPC                 │
│                                                 │
│  ┌────────────────────────────────────────┐   │
│  │      Private Subnet 1                   │   │
│  │                                          │   │
│  │  ┌──────────────┐                       │   │
│  │  │ Controller   │                       │   │
│  │  │ Private IP   │                       │   │
│  │  └──────────────┘                       │   │
│  └────────────────────────────────────────┘   │
│                                                 │
│  ┌────────────────────────────────────────┐   │
│  │      Private Subnet 2                   │   │
│  │                                          │   │
│  │  ┌──────────────┐   ┌──────────────┐  │   │
│  │  │   Worker 1   │   │   Worker 2   │  │   │
│  │  │ Private IP   │   │ Private IP   │  │   │
│  │  └──────────────┘   └──────────────┘  │   │
│  └────────────────────────────────────────┘   │
│                                                 │
│         Access via VPN or Bastion Host         │
└─────────────────────────────────────────────────┘
                      ▲
                      │
                  VPN Gateway
                  or Bastion
                      │
                      ▼
              Your Network / Lens IDE
```

## Management Scripts

### Deploy Cluster
```powershell
.\deploy.ps1 -VpcId "vpc-xxx" -PrivateSubnetIds @("subnet-1", "subnet-2") -KeyName "key"
```

### Get Cluster Status
```powershell
.\get-status.ps1 -StackName "k0s-kosmotion"
```

### Delete Cluster
```powershell
.\delete-stack.ps1 -StackName "k0s-kosmotion"
```

## Cost Optimization

Since the cluster is in a private VPC:

- ✅ **No Elastic IP costs** (no public IPs)
- ✅ **Reduced data transfer costs** (internal VPC traffic)
- ✅ **Better security posture** (no public exposure)

Monthly cost estimate (us-east-1):
- 3x t3.medium instances: ~$90/month
- 3x 50GB EBS volumes: ~$15/month
- **Total: ~$105/month**

## Security Best Practices

1. ✅ **Use private subnets** (implemented)
2. ✅ **Restrict SSH access** via `SSHLocation` parameter
3. ✅ **No public IPs** by default
4. ✅ **VPN/bastion access** only
5. ⚠️ **Rotate EC2 KeyPairs** regularly
6. ⚠️ **Update Grafana password** after deployment
7. ⚠️ **Enable VPC Flow Logs** for audit
8. ⚠️ **Use AWS Secrets Manager** for sensitive data

## Related Documentation

- [CloudFormation Template](./k0s-cloudformation.yaml) - Full infrastructure definition
- [Lens Setup Guide](./LENS_SETUP.md) - Connecting Lens IDE
- [Main README](./README-CLOUDFORMATION.md) - Detailed documentation

## Support

For issues specific to:
- **Shared VPC deployment**: Check VPC configuration and routing
- **Network connectivity**: Verify VPN/bastion setup
- **CloudFormation errors**: Check stack events in AWS Console
- **k0s issues**: SSH to controller and check logs

---

**Need help?** Check the troubleshooting section or review CloudFormation stack events for error details.
