#!/bin/bash
# Delete k0s + Kosmotion CloudFormation Stack
# This script safely deletes the CloudFormation stack and all associated resources

set -e

# Default values
STACK_NAME="k0s-kosmotion"
REGION="us-east-1"
FORCE=false

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Usage function
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --stack-name      CloudFormation stack name (default: k0s-kosmotion)"
    echo "  --region          AWS region (default: us-east-1)"
    echo "  --force           Skip confirmation prompt"
    echo "  -h, --help        Show this help message"
    echo ""
    echo "Example:"
    echo "  $0 --stack-name my-k0s-cluster --region us-west-2"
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
        --force)
            FORCE=true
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
echo -e "${CYAN}k0s + Kosmotion Stack Deletion${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""

# Check if stack exists
echo -e "${YELLOW}Checking if stack exists...${NC}"
if ! aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --region "$REGION" &> /dev/null; then
    echo -e "${RED}✗ Stack '$STACK_NAME' not found in region '$REGION'${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Stack found${NC}"

# Get stack resources
echo ""
echo -e "${YELLOW}Stack Resources to be deleted:${NC}"
aws cloudformation describe-stack-resources \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --query 'StackResources[*].[ResourceType,LogicalResourceId]' \
    --output table || echo -e "${YELLOW}Warning: Could not list stack resources${NC}"

# Confirmation
if [ "$FORCE" != true ]; then
    echo ""
    echo -e "${RED}⚠ WARNING: This will delete all resources in the stack!${NC}"
    echo -e "${YELLOW}  - EC2 Instances${NC}"
    echo -e "${YELLOW}  - EBS Volumes${NC}"
    echo -e "${YELLOW}  - Security Groups${NC}"
    echo -e "${YELLOW}  - All deployed applications${NC}"
    echo ""
    
    read -p "Are you sure you want to delete stack '$STACK_NAME'? (yes/no): " CONFIRMATION
    if [ "$CONFIRMATION" != "yes" ]; then
        echo -e "${YELLOW}Deletion cancelled.${NC}"
        exit 0
    fi
fi

# Delete the stack
echo ""
echo -e "${YELLOW}Deleting CloudFormation stack...${NC}"
echo -e "${YELLOW}This may take several minutes...${NC}"
echo ""

if ! aws cloudformation delete-stack \
    --stack-name "$STACK_NAME" \
    --region "$REGION"; then
    echo ""
    echo -e "${RED}✗ Failed to initiate stack deletion!${NC}"
    exit 1
fi

echo -e "${YELLOW}Deletion initiated. Waiting for completion...${NC}"

if ! aws cloudformation wait stack-delete-complete \
    --stack-name "$STACK_NAME" \
    --region "$REGION"; then
    echo ""
    echo -e "${RED}✗ Stack deletion failed!${NC}"
    echo ""
    echo -e "${YELLOW}Check the CloudFormation console for more details:${NC}"
    echo -e "${YELLOW}https://console.aws.amazon.com/cloudformation/home?region=$REGION#/stacks${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}✓ Stack deleted successfully!${NC}"
echo ""
echo -e "${CYAN}============================================${NC}"
