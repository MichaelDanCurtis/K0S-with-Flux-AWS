#!/bin/bash
# Bootstrap FluxCD on k0s cluster with GitHub repository

set -e

# Default values
BRANCH="main"
PATH_PREFIX="./flux/clusters/k0s-kosmotion"
KUBECONFIG_PATH="$PWD/kubeconfig.yaml"

# Required parameters
GITHUB_OWNER=""
GITHUB_REPO=""
GITHUB_TOKEN=""

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

# Usage function
usage() {
    echo "Usage: $0 --github-owner OWNER --github-repo REPO --github-token TOKEN [OPTIONS]"
    echo ""
    echo "Required Parameters:"
    echo "  --github-owner        GitHub username or organization"
    echo "  --github-repo         GitHub repository name"
    echo "  --github-token        GitHub personal access token"
    echo ""
    echo "Optional Parameters:"
    echo "  --branch              Git branch (default: main)"
    echo "  --path                Path in repo for FluxCD manifests (default: ./flux/clusters/k0s-kosmotion)"
    echo "  --kubeconfig          Path to kubeconfig file (default: ./kubeconfig.yaml)"
    echo "  -h, --help            Show this help message"
    echo ""
    echo "Example:"
    echo "  $0 --github-owner myuser --github-repo k0s-gitops --github-token ghp_xxxx"
    exit 1
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --github-owner)
            GITHUB_OWNER="$2"
            shift 2
            ;;
        --github-repo)
            GITHUB_REPO="$2"
            shift 2
            ;;
        --github-token)
            GITHUB_TOKEN="$2"
            shift 2
            ;;
        --branch)
            BRANCH="$2"
            shift 2
            ;;
        --path)
            PATH_PREFIX="$2"
            shift 2
            ;;
        --kubeconfig)
            KUBECONFIG_PATH="$2"
            shift 2
            ;;
        -h|--help)
            usage
            ;;
        *)
            echo -e "${RED}Unknown parameter: $1${NC}"
            usage
            ;;
    esac
done

# Validate required parameters
if [ -z "$GITHUB_OWNER" ] || [ -z "$GITHUB_REPO" ] || [ -z "$GITHUB_TOKEN" ]; then
    echo -e "${RED}Error: Missing required parameters${NC}"
    usage
fi

echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}FluxCD Bootstrap Script${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""

# Check if flux CLI is installed
if ! command -v flux &> /dev/null; then
    echo -e "${RED}✗ Flux CLI not found. Please install it first:${NC}"
    echo -e "${YELLOW}  macOS:   brew install fluxcd/tap/flux${NC}"
    echo -e "${YELLOW}  Linux:   curl -s https://fluxcd.io/install.sh | sudo bash${NC}"
    exit 1
fi
FLUX_VERSION=$(flux --version)
echo -e "${GREEN}✓ Flux CLI found: $FLUX_VERSION${NC}"

# Check if kubectl is configured
export KUBECONFIG="$KUBECONFIG_PATH"
if ! kubectl get nodes &> /dev/null; then
    echo -e "${RED}✗ Cannot access cluster. Please set KUBECONFIG correctly.${NC}"
    exit 1
fi
echo -e "${GREEN}✓ kubectl configured and cluster accessible${NC}"

echo ""
echo -e "${CYAN}Configuration:${NC}"
echo "  GitHub Owner:    $GITHUB_OWNER"
echo "  Repository:      $GITHUB_REPO"
echo "  Branch:          $BRANCH"
echo "  Path:            $PATH_PREFIX"
echo "  Kubeconfig:      $KUBECONFIG_PATH"
echo ""

# Confirm
read -p "Do you want to bootstrap FluxCD with this configuration? (yes/no): " CONFIRMATION
if [[ ! "$CONFIRMATION" =~ ^(yes|y)$ ]]; then
    echo -e "${YELLOW}Bootstrap cancelled.${NC}"
    exit 0
fi

# Set GitHub token
export GITHUB_TOKEN="$GITHUB_TOKEN"

echo ""
echo -e "${YELLOW}Bootstrapping FluxCD...${NC}"
echo "This will:"
echo "  1. Check if FluxCD components are installed"
echo "  2. Create/update GitHub repository"
echo "  3. Configure GitOps synchronization"
echo "  4. Deploy initial manifests from flux/ directory"
echo ""

# Bootstrap
if ! flux bootstrap github \
    --owner="$GITHUB_OWNER" \
    --repository="$GITHUB_REPO" \
    --branch="$BRANCH" \
    --path="$PATH_PREFIX" \
    --personal \
    --token-auth; then
    echo ""
    echo -e "${RED}✗ Bootstrap failed!${NC}"
    echo ""
    echo -e "${YELLOW}Troubleshooting:${NC}"
    echo -e "${WHITE}  1. Verify GitHub token has repo permissions${NC}"
    echo -e "${WHITE}  2. Check cluster connectivity: kubectl get nodes${NC}"
    echo -e "${WHITE}  3. Check FluxCD components: flux check${NC}"
    echo -e "${WHITE}  4. View logs: flux logs --all-namespaces${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}✓ FluxCD bootstrap successful!${NC}"
echo ""

# Wait for reconciliation
echo -e "${YELLOW}Waiting for initial reconciliation...${NC}"
sleep 10

# Check status
echo ""
echo -e "${CYAN}FluxCD Status:${NC}"
flux check

echo ""
echo -e "${CYAN}Kustomizations:${NC}"
flux get kustomizations

echo ""
echo -e "${CYAN}Helm Releases:${NC}"
flux get helmreleases -A

echo ""
echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}Bootstrap Complete!${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""
echo -e "${GREEN}Your cluster is now GitOps-enabled!${NC}"
echo ""
echo -e "${CYAN}Next Steps:${NC}"
echo -e "${YELLOW}  1. Clone your GitOps repository:${NC}"
echo -e "${WHITE}     git clone https://github.com/$GITHUB_OWNER/$GITHUB_REPO${NC}"
echo ""
echo -e "${YELLOW}  2. Copy flux/ manifests to the repository:${NC}"
echo -e "${WHITE}     cp -r flux/* /path/to/$GITHUB_REPO/flux/${NC}"
echo ""
echo -e "${YELLOW}  3. Commit and push:${NC}"
echo -e "${WHITE}     cd /path/to/$GITHUB_REPO${NC}"
echo -e "${WHITE}     git add flux/${NC}"
echo -e "${WHITE}     git commit -m 'Add FluxCD configuration'${NC}"
echo -e "${WHITE}     git push origin $BRANCH${NC}"
echo ""
echo -e "${YELLOW}  4. Watch reconciliation:${NC}"
echo -e "${WHITE}     flux get kustomizations --watch${NC}"
echo ""
echo -e "${CYAN}For detailed documentation, see: FLUXCD-SETUP.md${NC}"
echo ""
