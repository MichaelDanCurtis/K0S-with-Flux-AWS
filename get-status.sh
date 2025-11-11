#!/bin/bash
# Get k0s Cluster Status and Information
# This script retrieves and displays the current status of your k0s cluster

set -e

# Default values
STACK_NAME="k0s-kosmotion"
REGION="us-east-1"
DETAILED=false

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

# Usage function
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --stack-name      CloudFormation stack name (default: k0s-kosmotion)"
    echo "  --region          AWS region (default: us-east-1)"
    echo "  --detailed        Show detailed cluster information"
    echo "  -h, --help        Show this help message"
    echo ""
    echo "Example:"
    echo "  $0 --stack-name my-k0s-cluster --detailed"
    exit 1
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --stack-name)
            STACK_NAME="$2"
            shift 2
            ;;
        --region)
            REGION="$2"
            shift 2
            ;;
        --detailed)
            DETAILED=true
            shift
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

echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}k0s Cluster Status${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""

# Check if stack exists
if ! STACK_INFO=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --query 'Stacks[0]' 2>&1); then
    echo -e "${RED}✗ Stack '$STACK_NAME' not found${NC}"
    exit 1
fi

# Display stack status
STACK_STATUS=$(echo "$STACK_INFO" | grep -o '"StackStatus": "[^"]*"' | cut -d'"' -f4)
if [[ "$STACK_STATUS" == *"COMPLETE"* ]]; then
    echo -e "${GREEN}Stack Status: $STACK_STATUS${NC}"
elif [[ "$STACK_STATUS" == *"PROGRESS"* ]]; then
    echo -e "${YELLOW}Stack Status: $STACK_STATUS${NC}"
else
    echo -e "${RED}Stack Status: $STACK_STATUS${NC}"
fi
echo ""

# Get outputs
OUTPUTS=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --query 'Stacks[0].Outputs' \
    --output json)

CONTROLLER_IP=$(echo "$OUTPUTS" | grep -A 1 '"OutputKey": "ControllerPrivateIP"' | grep "OutputValue" | cut -d'"' -f4)

if [ -z "$CONTROLLER_IP" ]; then
    echo -e "${RED}✗ Could not retrieve controller IP${NC}"
    exit 1
fi

echo -e "${CYAN}Cluster Information:${NC}"
echo "$OUTPUTS" | grep -E '(OutputKey|OutputValue)' | \
    sed 's/"OutputKey": "\([^"]*\)"/\1:/' | \
    sed 's/"OutputValue": "\([^"]*\)"/  \1/' | \
    grep -v "^--$" | \
    while IFS= read -r line; do
        if [[ $line == *":"* ]]; then
            echo -e "${WHITE}  $line${NC}"
        else
            echo -e "${YELLOW}$line${NC}"
        fi
    done
echo ""

# Test connectivity (note: private VPC may not be accessible)
echo -e "${YELLOW}Testing connectivity to controller...${NC}"
echo -e "${YELLOW}Note: Private VPC requires VPN/bastion access${NC}"

if timeout 2 bash -c "cat < /dev/null > /dev/tcp/$CONTROLLER_IP/22" 2>/dev/null; then
    echo -e "${GREEN}✓ SSH port (22) is accessible${NC}"
else
    echo -e "${RED}✗ SSH port (22) is not accessible (VPN/bastion required)${NC}"
fi

if timeout 2 bash -c "cat < /dev/null > /dev/tcp/$CONTROLLER_IP/6443" 2>/dev/null; then
    echo -e "${GREEN}✓ Kubernetes API (6443) is accessible${NC}"
else
    echo -e "${RED}✗ Kubernetes API (6443) is not accessible (VPN/bastion required)${NC}"
fi

echo ""

# Get EC2 instance details
echo -e "${CYAN}EC2 Instances:${NC}"
if ! aws ec2 describe-instances \
    --filters "Name=tag:aws:cloudformation:stack-name,Values=$STACK_NAME" \
    --region "$REGION" \
    --query 'Reservations[*].Instances[*].[InstanceId,InstanceType,State.Name,PrivateIpAddress,Tags[?Key==`Name`].Value|[0]]' \
    --output table; then
    echo -e "${YELLOW}⚠ Could not retrieve instance information${NC}"
fi

if [ "$DETAILED" = true ]; then
    echo ""
    echo -e "${CYAN}Detailed Information:${NC}"
    echo -e "${YELLOW}Fetching cluster status from controller...${NC}"
    echo ""
    
    # Note: This requires SSH key and VPN/bastion access
    echo -e "${YELLOW}To get detailed cluster status, run:${NC}"
    echo -e "${WHITE}  ssh ubuntu@$CONTROLLER_IP 'sudo k0s status'${NC}"
    echo -e "${WHITE}  ssh ubuntu@$CONTROLLER_IP 'sudo k0s kubectl get nodes'${NC}"
    echo -e "${WHITE}  ssh ubuntu@$CONTROLLER_IP 'sudo k0s kubectl get pods -A'${NC}"
fi

echo ""
echo -e "${CYAN}Quick Commands (via VPN/Bastion):${NC}"
echo -e "${WHITE}  Connect via SSH:${NC}"
echo -e "${YELLOW}    ssh ubuntu@$CONTROLLER_IP${NC}"
echo ""
echo -e "${WHITE}  Get kubeconfig:${NC}"
echo -e "${YELLOW}    ssh ubuntu@$CONTROLLER_IP 'sudo k0s kubeconfig admin' > kubeconfig${NC}"
echo ""
echo -e "${WHITE}  Download Lens kubeconfig:${NC}"
echo -e "${YELLOW}    scp ubuntu@${CONTROLLER_IP}:/home/ubuntu/lens-kubeconfig.yaml ./lens-kubeconfig.yaml${NC}"
echo ""
echo -e "${WHITE}  Access Grafana:${NC}"
echo -e "${YELLOW}    http://${CONTROLLER_IP}:30080 (admin/admin)${NC}"
echo ""
echo -e "${CYAN}============================================${NC}"
