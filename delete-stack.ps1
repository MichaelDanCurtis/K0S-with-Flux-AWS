# Delete k0s + Kosmotion CloudFormation Stack
# This script safely deletes the CloudFormation stack and all associated resources

param(
    [Parameter(Mandatory=$false)]
    [string]$StackName = "k0s-kosmotion",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1",
    
    [Parameter(Mandatory=$false)]
    [switch]$Force
)

$ErrorActionPreference = "Stop"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "k0s + Kosmotion Stack Deletion" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Check if stack exists
Write-Host "Checking if stack exists..." -ForegroundColor Yellow
try {
    $stack = aws cloudformation describe-stacks `
        --stack-name $StackName `
        --region $Region 2>&1
    
    if ($LASTEXITCODE -ne 0) {
        Write-Host "✗ Stack '$StackName' not found in region '$Region'" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "✓ Stack found" -ForegroundColor Green
} catch {
    Write-Host "✗ Error checking stack: $_" -ForegroundColor Red
    exit 1
}

# Get stack resources
Write-Host ""
Write-Host "Stack Resources to be deleted:" -ForegroundColor Yellow
try {
    aws cloudformation describe-stack-resources `
        --stack-name $StackName `
        --region $Region `
        --query 'StackResources[*].[ResourceType,LogicalResourceId]' `
        --output table
} catch {
    Write-Host "Warning: Could not list stack resources" -ForegroundColor Yellow
}

# Confirmation
if (-not $Force) {
    Write-Host ""
    Write-Host "⚠ WARNING: This will delete all resources in the stack!" -ForegroundColor Red
    Write-Host "  - EC2 Instances" -ForegroundColor Yellow
    Write-Host "  - EBS Volumes" -ForegroundColor Yellow
    Write-Host "  - VPC and Networking" -ForegroundColor Yellow
    Write-Host "  - Security Groups" -ForegroundColor Yellow
    Write-Host "  - All deployed applications" -ForegroundColor Yellow
    Write-Host ""
    
    $confirmation = Read-Host "Are you sure you want to delete stack '$StackName'? (yes/no)"
    if ($confirmation -ne "yes") {
        Write-Host "Deletion cancelled." -ForegroundColor Yellow
        exit 0
    }
}

# Delete the stack
Write-Host ""
Write-Host "Deleting CloudFormation stack..." -ForegroundColor Yellow
Write-Host "This may take several minutes..." -ForegroundColor Yellow
Write-Host ""

try {
    aws cloudformation delete-stack `
        --stack-name $StackName `
        --region $Region
    
    Write-Host "Deletion initiated. Waiting for completion..." -ForegroundColor Yellow
    
    aws cloudformation wait stack-delete-complete `
        --stack-name $StackName `
        --region $Region
    
    Write-Host ""
    Write-Host "✓ Stack deleted successfully!" -ForegroundColor Green
    
} catch {
    Write-Host ""
    Write-Host "✗ Stack deletion failed!" -ForegroundColor Red
    Write-Host "Error: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Check the CloudFormation console for more details:" -ForegroundColor Yellow
    Write-Host "https://console.aws.amazon.com/cloudformation/home?region=$Region#/stacks" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Cleanup Complete!" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
