# Deploy k0s + Kosmotion Cluster to AWS using CloudFormation
# This script deploys the complete k0s infrastructure with monitoring and observability

param(
    [Parameter(Mandatory=$false)]
    [string]$StackName = "k0s-kosmotion",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1",
    
    [Parameter(Mandatory=$true)]
    [string]$VpcId,
    
    [Parameter(Mandatory=$true)]
    [string[]]$PrivateSubnetIds,
    
    [Parameter(Mandatory=$false)]
    [string]$InstanceType = "t3.medium",
    
    [Parameter(Mandatory=$true)]
    [string]$KeyName,
    
    [Parameter(Mandatory=$false)]
    [int]$ControllerCount = 1,
    
    [Parameter(Mandatory=$false)]
    [int]$WorkerCount = 2,
    
    [Parameter(Mandatory=$false)]
    [string]$VpcCidr = "10.0.0.0/16",
    
    [Parameter(Mandatory=$false)]
    [string]$SSHLocation = "10.0.0.0/16"
)

# Set error action preference
$ErrorActionPreference = "Stop"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "k0s + Kosmotion CloudFormation Deployment" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Check if AWS CLI is installed
try {
    $awsVersion = aws --version
    Write-Host "✓ AWS CLI found: $awsVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ AWS CLI not found. Please install AWS CLI first." -ForegroundColor Red
    Write-Host "  Download from: https://aws.amazon.com/cli/" -ForegroundColor Yellow
    exit 1
}

# Check if AWS credentials are configured
try {
    $identity = aws sts get-caller-identity 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "AWS credentials not configured"
    }
    Write-Host "✓ AWS credentials configured" -ForegroundColor Green
} catch {
    Write-Host "✗ AWS credentials not configured. Run 'aws configure' first." -ForegroundColor Red
    exit 1
}

# Verify the template file exists
$templatePath = Join-Path $PSScriptRoot "k0s-cloudformation.yaml"
if (-not (Test-Path $templatePath)) {
    Write-Host "✗ CloudFormation template not found at: $templatePath" -ForegroundColor Red
    exit 1
}
Write-Host "✓ CloudFormation template found" -ForegroundColor Green

# Validate the KeyPair exists
Write-Host ""
Write-Host "Validating EC2 KeyPair..." -ForegroundColor Yellow
try {
    $keyCheck = aws ec2 describe-key-pairs --key-names $KeyName --region $Region 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "✗ KeyPair '$KeyName' not found in region '$Region'" -ForegroundColor Red
        Write-Host ""
        Write-Host "Available KeyPairs in $Region:" -ForegroundColor Yellow
        aws ec2 describe-key-pairs --region $Region --query 'KeyPairs[*].KeyName' --output table
        exit 1
    }
    Write-Host "✓ KeyPair '$KeyName' found" -ForegroundColor Green
} catch {
    Write-Host "✗ Error checking KeyPair: $_" -ForegroundColor Red
    exit 1
}

# Display deployment parameters
Write-Host ""
Write-Host "Deployment Parameters:" -ForegroundColor Cyan
Write-Host "  Stack Name:        $StackName"
Write-Host "  Region:            $Region"
Write-Host "  VPC ID:            $VpcId"
Write-Host "  Private Subnets:   $($PrivateSubnetIds -join ', ')"
Write-Host "  Instance Type:     $InstanceType"
Write-Host "  KeyPair:           $KeyName"
Write-Host "  Controllers:       $ControllerCount"
Write-Host "  Workers:           $WorkerCount"
Write-Host "  VPC CIDR:          $VpcCidr"
Write-Host "  SSH Access From:   $SSHLocation"
Write-Host ""

# Ask for confirmation
$confirmation = Read-Host "Do you want to proceed with deployment? (yes/no)"
if ($confirmation -ne "yes" -and $confirmation -ne "y") {
    Write-Host "Deployment cancelled." -ForegroundColor Yellow
    exit 0
}

# Validate CloudFormation template
Write-Host ""
Write-Host "Validating CloudFormation template..." -ForegroundColor Yellow
try {
    aws cloudformation validate-template `
        --template-body file://$templatePath `
        --region $Region | Out-Null
    Write-Host "✓ Template validation successful" -ForegroundColor Green
} catch {
    Write-Host "✗ Template validation failed: $_" -ForegroundColor Red
    exit 1
}

# Check if stack already exists
Write-Host ""
Write-Host "Checking if stack already exists..." -ForegroundColor Yellow
$stackExists = $false
try {
    $existingStack = aws cloudformation describe-stacks `
        --stack-name $StackName `
        --region $Region 2>&1
    
    if ($LASTEXITCODE -eq 0) {
        $stackExists = $true
        Write-Host "⚠ Stack '$StackName' already exists" -ForegroundColor Yellow
        
        $updateConfirm = Read-Host "Do you want to update the existing stack? (yes/no)"
        if ($updateConfirm -ne "yes" -and $updateConfirm -ne "y") {
            Write-Host "Deployment cancelled." -ForegroundColor Yellow
            exit 0
        }
    }
} catch {
    Write-Host "✓ Stack does not exist, will create new stack" -ForegroundColor Green
}

# Deploy or update the stack
Write-Host ""
Write-Host "Deploying CloudFormation stack..." -ForegroundColor Yellow
Write-Host "This may take 5-10 minutes..." -ForegroundColor Yellow
Write-Host ""

try {
    if ($stackExists) {
        # Update existing stack
        $subnetParam = ($PrivateSubnetIds -join ',')
        aws cloudformation update-stack `
            --stack-name $StackName `
            --template-body file://$templatePath `
            --parameters `
                ParameterKey=VpcId,ParameterValue=$VpcId `
                ParameterKey=PrivateSubnetIds,ParameterValue=`"$subnetParam`" `
                ParameterKey=InstanceType,ParameterValue=$InstanceType `
                ParameterKey=KeyName,ParameterValue=$KeyName `
                ParameterKey=ControllerCount,ParameterValue=$ControllerCount `
                ParameterKey=WorkerCount,ParameterValue=$WorkerCount `
                ParameterKey=VpcCidr,ParameterValue=$VpcCidr `
                ParameterKey=SSHLocation,ParameterValue=$SSHLocation `
            --capabilities CAPABILITY_IAM `
            --region $Region
        
        Write-Host "Stack update initiated. Waiting for completion..." -ForegroundColor Yellow
        
        aws cloudformation wait stack-update-complete `
            --stack-name $StackName `
            --region $Region
    } else {
        # Create new stack
        $subnetParam = ($PrivateSubnetIds -join ',')
        aws cloudformation create-stack `
            --stack-name $StackName `
            --template-body file://$templatePath `
            --parameters `
                ParameterKey=VpcId,ParameterValue=$VpcId `
                ParameterKey=PrivateSubnetIds,ParameterValue=`"$subnetParam`" `
                ParameterKey=InstanceType,ParameterValue=$InstanceType `
                ParameterKey=KeyName,ParameterValue=$KeyName `
                ParameterKey=ControllerCount,ParameterValue=$ControllerCount `
                ParameterKey=WorkerCount,ParameterValue=$WorkerCount `
                ParameterKey=VpcCidr,ParameterValue=$VpcCidr `
                ParameterKey=SSHLocation,ParameterValue=$SSHLocation `
            --capabilities CAPABILITY_IAM `
            --region $Region
        
        Write-Host "Stack creation initiated. Waiting for completion..." -ForegroundColor Yellow
        
        aws cloudformation wait stack-create-complete `
            --stack-name $StackName `
            --region $Region
    }
    
    Write-Host ""
    Write-Host "✓ Stack deployment successful!" -ForegroundColor Green
    
} catch {
    Write-Host ""
    Write-Host "✗ Stack deployment failed!" -ForegroundColor Red
    Write-Host "Error: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Check the CloudFormation console for more details:" -ForegroundColor Yellow
    Write-Host "https://console.aws.amazon.com/cloudformation/home?region=$Region#/stacks" -ForegroundColor Yellow
    exit 1
}

# Get stack outputs
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Deployment Complete!" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

try {
    $outputs = aws cloudformation describe-stacks `
        --stack-name $StackName `
        --region $Region `
        --query 'Stacks[0].Outputs' `
        --output json | ConvertFrom-Json
    
    $controllerIP = ($outputs | Where-Object { $_.OutputKey -eq "ControllerPrivateIP" }).OutputValue
    $apiEndpoint = ($outputs | Where-Object { $_.OutputKey -eq "KubernetesAPIEndpoint" }).OutputValue
    $sshCommand = ($outputs | Where-Object { $_.OutputKey -eq "SSHCommand" }).OutputValue
    $kubeconfigCommand = ($outputs | Where-Object { $_.OutputKey -eq "KubeconfigCommand" }).OutputValue
    $grafanaURL = ($outputs | Where-Object { $_.OutputKey -eq "GrafanaDashboard" }).OutputValue
    
    Write-Host "Cluster Information:" -ForegroundColor Cyan
    Write-Host "  Controller Private IP: $controllerIP" -ForegroundColor White
    Write-Host "  Kubernetes API:        $apiEndpoint" -ForegroundColor White
    Write-Host "  Grafana Dashboard:     $grafanaURL" -ForegroundColor White
    Write-Host ""
    
    Write-Host "⚠ IMPORTANT: Cluster deployed in PRIVATE VPC" -ForegroundColor Yellow
    Write-Host "  Access requires VPN or bastion host connection to the VPC" -ForegroundColor Yellow
    Write-Host ""
    
    Write-Host "Access Commands (via VPN/Bastion):" -ForegroundColor Cyan
    Write-Host "  SSH:                 $sshCommand" -ForegroundColor White
    Write-Host "  Get Kubeconfig:      $kubeconfigCommand" -ForegroundColor White
    Write-Host ""
    
    Write-Host "Next Steps:" -ForegroundColor Cyan
    Write-Host "  1. Connect to your VPC via VPN or bastion host" -ForegroundColor Yellow
    Write-Host "  2. Wait 3-5 minutes for k0s installation to complete" -ForegroundColor Yellow
    Write-Host "  3. SSH to the controller: $sshCommand" -ForegroundColor Yellow
    Write-Host "  4. Check installation: sudo k0s status" -ForegroundColor Yellow
    Write-Host "  5. View cluster info: cat ~/cluster-info.txt" -ForegroundColor Yellow
    Write-Host ""
    
    Write-Host "Lens IDE Setup (via VPN/Bastion):" -ForegroundColor Cyan
    Write-Host "  1. Connect to VPC network" -ForegroundColor Yellow
    Write-Host "  2. Download kubeconfig:" -ForegroundColor Yellow
    Write-Host "     scp ubuntu@${controllerIP}:/home/ubuntu/lens-kubeconfig.yaml ./lens-kubeconfig.yaml" -ForegroundColor White
    Write-Host "  3. Import into Lens IDE" -ForegroundColor Yellow
    Write-Host "  4. See LENS_SETUP.md for detailed instructions" -ForegroundColor Yellow
    Write-Host ""
    
    Write-Host "Monitoring (within VPC):" -ForegroundColor Cyan
    Write-Host "  Grafana:    $grafanaURL (admin/admin)" -ForegroundColor Yellow
    Write-Host ""
    
    # Save outputs to file
    $outputFile = "deployment-info.txt"
    @"
k0s + Kosmotion Cluster Deployment Information
===============================================

Stack Name: $StackName
Region: $Region
Deployment Time: $(Get-Date)

Cluster Information:
-------------------
Controller IP:       $controllerIP
Kubernetes API:      $apiEndpoint
Grafana Dashboard:   $grafanaURL

Access Commands:
---------------
SSH:                 $sshCommand
Get Kubeconfig:      $kubeconfigCommand

Lens IDE Kubeconfig:
-------------------
scp ubuntu@${controllerIP}:/home/ubuntu/lens-kubeconfig.yaml ./lens-kubeconfig.yaml

Next Steps:
----------
1. Wait 3-5 minutes for k0s installation to complete
2. SSH to the controller and check status
3. Download the Lens kubeconfig
4. Import kubeconfig into Lens IDE
5. Access Grafana dashboard

Useful Commands:
---------------
Check k0s status:
  ssh ubuntu@$controllerIP "sudo k0s status"

View cluster nodes:
  ssh ubuntu@$controllerIP "sudo k0s kubectl get nodes"

View all pods:
  ssh ubuntu@$controllerIP "sudo k0s kubectl get pods -A"

Get cluster info:
  ssh ubuntu@$controllerIP "cat ~/cluster-info.txt"

Delete stack:
  aws cloudformation delete-stack --stack-name $StackName --region $Region
"@ | Out-File -FilePath $outputFile -Encoding UTF8
    
    Write-Host "Deployment information saved to: $outputFile" -ForegroundColor Green
    
} catch {
    Write-Host "Warning: Could not retrieve stack outputs" -ForegroundColor Yellow
    Write-Host "Error: $_" -ForegroundColor Red
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
