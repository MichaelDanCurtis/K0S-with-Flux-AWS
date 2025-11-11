#!/usr/bin/env pwsh
# Bootstrap FluxCD on k0s cluster with GitHub repository

param(
    [Parameter(Mandatory=$true)]
    [string]$GitHubOwner,
    
    [Parameter(Mandatory=$true)]
    [string]$GitHubRepo,
    
    [Parameter(Mandatory=$true)]
    [string]$GitHubToken,
    
    [Parameter(Mandatory=$false)]
    [string]$Branch = "main",
    
    [Parameter(Mandatory=$false)]
    [string]$Path = "./flux/clusters/k0s-kosmotion",
    
    [Parameter(Mandatory=$false)]
    [string]$KubeconfigPath = "$PWD\kubeconfig.yaml"
)

$ErrorActionPreference = "Stop"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "FluxCD Bootstrap Script" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Check if flux CLI is installed
try {
    $fluxVersion = flux --version
    Write-Host "✓ Flux CLI found: $fluxVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ Flux CLI not found. Please install it first:" -ForegroundColor Red
    Write-Host "  Windows: choco install flux" -ForegroundColor Yellow
    Write-Host "  macOS:   brew install fluxcd/tap/flux" -ForegroundColor Yellow
    Write-Host "  Linux:   curl -s https://fluxcd.io/install.sh | sudo bash" -ForegroundColor Yellow
    exit 1
}

# Check if kubectl is configured
try {
    $env:KUBECONFIG = $KubeconfigPath
    $nodes = kubectl get nodes 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "kubectl not configured"
    }
    Write-Host "✓ kubectl configured and cluster accessible" -ForegroundColor Green
} catch {
    Write-Host "✗ Cannot access cluster. Please set KUBECONFIG correctly." -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Configuration:" -ForegroundColor Cyan
Write-Host "  GitHub Owner:    $GitHubOwner"
Write-Host "  Repository:      $GitHubRepo"
Write-Host "  Branch:          $Branch"
Write-Host "  Path:            $Path"
Write-Host "  Kubeconfig:      $KubeconfigPath"
Write-Host ""

# Confirm
$confirmation = Read-Host "Do you want to bootstrap FluxCD with this configuration? (yes/no)"
if ($confirmation -ne "yes" -and $confirmation -ne "y") {
    Write-Host "Bootstrap cancelled." -ForegroundColor Yellow
    exit 0
}

# Set GitHub token
$env:GITHUB_TOKEN = $GitHubToken

Write-Host ""
Write-Host "Bootstrapping FluxCD..." -ForegroundColor Yellow
Write-Host "This will:"
Write-Host "  1. Check if FluxCD components are installed"
Write-Host "  2. Create/update GitHub repository"
Write-Host "  3. Configure GitOps synchronization"
Write-Host "  4. Deploy initial manifests from flux/ directory"
Write-Host ""

try {
    # Bootstrap
    flux bootstrap github `
        --owner=$GitHubOwner `
        --repository=$GitHubRepo `
        --branch=$Branch `
        --path=$Path `
        --personal `
        --token-auth
    
    if ($LASTEXITCODE -ne 0) {
        throw "Flux bootstrap failed"
    }
    
    Write-Host ""
    Write-Host "✓ FluxCD bootstrap successful!" -ForegroundColor Green
    Write-Host ""
    
    # Wait for reconciliation
    Write-Host "Waiting for initial reconciliation..." -ForegroundColor Yellow
    Start-Sleep -Seconds 10
    
    # Check status
    Write-Host ""
    Write-Host "FluxCD Status:" -ForegroundColor Cyan
    flux check
    
    Write-Host ""
    Write-Host "Kustomizations:" -ForegroundColor Cyan
    flux get kustomizations
    
    Write-Host ""
    Write-Host "Helm Releases:" -ForegroundColor Cyan
    flux get helmreleases -A
    
    Write-Host ""
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host "Bootstrap Complete!" -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Your cluster is now GitOps-enabled!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next Steps:" -ForegroundColor Cyan
    Write-Host "  1. Clone your GitOps repository:" -ForegroundColor Yellow
    Write-Host "     git clone https://github.com/$GitHubOwner/$GitHubRepo" -ForegroundColor White
    Write-Host ""
    Write-Host "  2. Copy flux/ manifests to the repository:" -ForegroundColor Yellow
    Write-Host "     cp -r flux/* /path/to/$GitHubRepo/flux/" -ForegroundColor White
    Write-Host ""
    Write-Host "  3. Commit and push:" -ForegroundColor Yellow
    Write-Host "     cd /path/to/$GitHubRepo" -ForegroundColor White
    Write-Host "     git add flux/" -ForegroundColor White
    Write-Host "     git commit -m 'Add FluxCD configuration'" -ForegroundColor White
    Write-Host "     git push origin $Branch" -ForegroundColor White
    Write-Host ""
    Write-Host "  4. Watch reconciliation:" -ForegroundColor Yellow
    Write-Host "     flux get kustomizations --watch" -ForegroundColor White
    Write-Host ""
    Write-Host "For detailed documentation, see: FLUXCD-SETUP.md" -ForegroundColor Cyan
    Write-Host ""
    
} catch {
    Write-Host ""
    Write-Host "✗ Bootstrap failed!" -ForegroundColor Red
    Write-Host "Error: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "Troubleshooting:" -ForegroundColor Yellow
    Write-Host "  1. Verify GitHub token has repo permissions" -ForegroundColor White
    Write-Host "  2. Check cluster connectivity: kubectl get nodes" -ForegroundColor White
    Write-Host "  3. Check FluxCD components: flux check" -ForegroundColor White
    Write-Host "  4. View logs: flux logs --all-namespaces" -ForegroundColor White
    exit 1
}
