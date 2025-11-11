# Get k0s Cluster Status and Information
# This script retrieves and displays the current status of your k0s cluster

param(
    [Parameter(Mandatory=$false)]
    [string]$StackName = "k0s-kosmotion",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1",
    
    [Parameter(Mandatory=$false)]
    [switch]$Detailed
)

$ErrorActionPreference = "Stop"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "k0s Cluster Status" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Check if stack exists
try {
    $stackInfo = aws cloudformation describe-stacks `
        --stack-name $StackName `
        --region $Region `
        --query 'Stacks[0]' 2>&1 | ConvertFrom-Json
    
    if ($LASTEXITCODE -ne 0) {
        Write-Host "✗ Stack '$StackName' not found" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "✗ Error: $_" -ForegroundColor Red
    exit 1
}

# Display stack status
Write-Host "Stack Status: $($stackInfo.StackStatus)" -ForegroundColor $(
    if ($stackInfo.StackStatus -like "*COMPLETE") { "Green" }
    elseif ($stackInfo.StackStatus -like "*PROGRESS") { "Yellow" }
    else { "Red" }
)
Write-Host ""

# Get outputs
$outputs = $stackInfo.Outputs
$controllerIP = ($outputs | Where-Object { $_.OutputKey -eq "ControllerPublicIP" }).OutputValue

if (-not $controllerIP) {
    Write-Host "✗ Could not retrieve controller IP" -ForegroundColor Red
    exit 1
}

Write-Host "Cluster Information:" -ForegroundColor Cyan
foreach ($output in $outputs) {
    Write-Host "  $($output.OutputKey): " -NoNewline -ForegroundColor White
    Write-Host $output.OutputValue -ForegroundColor Yellow
}
Write-Host ""

# Test connectivity
Write-Host "Testing connectivity to controller..." -ForegroundColor Yellow
try {
    $tcpTest = Test-NetConnection -ComputerName $controllerIP -Port 22 -WarningAction SilentlyContinue
    if ($tcpTest.TcpTestSucceeded) {
        Write-Host "✓ SSH port (22) is accessible" -ForegroundColor Green
    } else {
        Write-Host "✗ SSH port (22) is not accessible" -ForegroundColor Red
    }
    
    $apiTest = Test-NetConnection -ComputerName $controllerIP -Port 6443 -WarningAction SilentlyContinue
    if ($apiTest.TcpTestSucceeded) {
        Write-Host "✓ Kubernetes API (6443) is accessible" -ForegroundColor Green
    } else {
        Write-Host "✗ Kubernetes API (6443) is not accessible" -ForegroundColor Red
    }
} catch {
    Write-Host "⚠ Could not test connectivity" -ForegroundColor Yellow
}

Write-Host ""

# Get EC2 instance details
Write-Host "EC2 Instances:" -ForegroundColor Cyan
try {
    $instances = aws ec2 describe-instances `
        --filters "Name=tag:aws:cloudformation:stack-name,Values=$StackName" `
        --region $Region `
        --query 'Reservations[*].Instances[*].[InstanceId,InstanceType,State.Name,PrivateIpAddress,Tags[?Key==`Name`].Value|[0]]' `
        --output table
    
    Write-Host $instances
} catch {
    Write-Host "⚠ Could not retrieve instance information" -ForegroundColor Yellow
}

if ($Detailed) {
    Write-Host ""
    Write-Host "Detailed Information:" -ForegroundColor Cyan
    Write-Host "Fetching cluster status from controller..." -ForegroundColor Yellow
    Write-Host ""
    
    # Note: This requires SSH key and will prompt for connection
    Write-Host "To get detailed cluster status, run:" -ForegroundColor Yellow
    Write-Host "  ssh ubuntu@$controllerIP 'sudo k0s status'" -ForegroundColor White
    Write-Host "  ssh ubuntu@$controllerIP 'sudo k0s kubectl get nodes'" -ForegroundColor White
    Write-Host "  ssh ubuntu@$controllerIP 'sudo k0s kubectl get pods -A'" -ForegroundColor White
}

Write-Host ""
Write-Host "Quick Commands:" -ForegroundColor Cyan
Write-Host "  Connect via SSH:" -ForegroundColor White
Write-Host "    ssh ubuntu@$controllerIP" -ForegroundColor Yellow
Write-Host ""
Write-Host "  Get kubeconfig:" -ForegroundColor White
Write-Host "    ssh ubuntu@$controllerIP 'sudo k0s kubeconfig admin' > kubeconfig" -ForegroundColor Yellow
Write-Host ""
Write-Host "  Download Lens kubeconfig:" -ForegroundColor White
Write-Host "    scp ubuntu@${controllerIP}:/home/ubuntu/lens-kubeconfig.yaml ./lens-kubeconfig.yaml" -ForegroundColor Yellow
Write-Host ""
Write-Host "  Access Grafana:" -ForegroundColor White
Write-Host "    http://${controllerIP}:30080 (admin/admin)" -ForegroundColor Yellow
Write-Host ""
