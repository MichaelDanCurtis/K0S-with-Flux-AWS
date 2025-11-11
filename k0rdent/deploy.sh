#!/bin/bash
# Deploy k0s + Kosmotion Cluster to AWS using CloudFormation
# This script deploys the complete k0s infrastructure with monitoring and observability

set -e

# Default values
STACK_NAME="k0s-kosmotion"
REGION="us-east-1"
INSTANCE_TYPE="t3.medium"
CONTROLLER_COUNT=1
WORKER_COUNT=2
VPC_CIDR="10.0.0.0/16"
SSH_LOCATION="10.0.0.0/16"

# Required parameters
VPC_ID=""
PRIVATE_SUBNET_IDS=""
KEY_NAME=""

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

# Usage function
usage() {
    echo "Usage: $0 --vpc-id VPC_ID --private-subnet-ids SUBNET_IDS --key-name KEY_NAME [OPTIONS]"
    echo ""
    echo "Required Parameters:"
    echo "  --vpc-id                  VPC ID for deployment"
    echo "  --private-subnet-ids      Comma-separated list of private subnet IDs"
    echo "  --key-name                EC2 KeyPair name"
    echo ""
    echo "Optional Parameters:"
    echo "  --stack-name              CloudFormation stack name (default: k0s-kosmotion)"
    echo "  --region                  AWS region (default: us-east-1)"
    echo "  --instance-type           EC2 instance type (default: t3.medium)"
    echo "  --controller-count        Number of controller nodes (default: 1)"
    echo "  --worker-count            Number of worker nodes (default: 2)"
    echo "  --vpc-cidr                VPC CIDR for security group rules (default: 10.0.0.0/16)"
    echo "  --ssh-location            CIDR for SSH access (default: 10.0.0.0/16)"
    echo ""
    echo "Example:"
    echo "  $0 --vpc-id vpc-xxx --private-subnet-ids subnet-xxx,subnet-yyy --key-name my-key"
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
        --vpc-id)
            VPC_ID="$2"
            shift 2
            ;;
        --private-subnet-ids)
            PRIVATE_SUBNET_IDS="$2"
            shift 2
            ;;
        --instance-type)
            INSTANCE_TYPE="$2"
            shift 2
            ;;
        --key-name)
            KEY_NAME="$2"
            shift 2
            ;;
        --controller-count)
            CONTROLLER_COUNT="$2"
            shift 2
            ;;
        --worker-count)
            WORKER_COUNT="$2"
            shift 2
            ;;
        --vpc-cidr)
            VPC_CIDR="$2"
            shift 2
            ;;
        --ssh-location)
            SSH_LOCATION="$2"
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
if [ -z "$VPC_ID" ] || [ -z "$PRIVATE_SUBNET_IDS" ] || [ -z "$KEY_NAME" ]; then
    echo -e "${RED}Error: Missing required parameters${NC}"
    usage
fi

echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}k0s + Kosmotion CloudFormation Deployment${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo -e "${RED}✗ AWS CLI not found. Please install AWS CLI first.${NC}"
    echo -e "${YELLOW}  Download from: https://aws.amazon.com/cli/${NC}"
    exit 1
fi
AWS_VERSION=$(aws --version)
echo -e "${GREEN}✓ AWS CLI found: $AWS_VERSION${NC}"

# Check if AWS credentials are configured
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}✗ AWS credentials not configured. Run 'aws configure' first.${NC}"
    exit 1
fi
echo -e "${GREEN}✓ AWS credentials configured${NC}"

# Verify the template file exists
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_PATH="$SCRIPT_DIR/k0s-cloudformation.yaml"
if [ ! -f "$TEMPLATE_PATH" ]; then
    echo -e "${RED}✗ CloudFormation template not found at: $TEMPLATE_PATH${NC}"
    exit 1
fi
echo -e "${GREEN}✓ CloudFormation template found${NC}"

# Validate the KeyPair exists
echo ""
echo -e "${YELLOW}Validating EC2 KeyPair...${NC}"
if ! aws ec2 describe-key-pairs --key-names "$KEY_NAME" --region "$REGION" &> /dev/null; then
    echo -e "${RED}✗ KeyPair '$KEY_NAME' not found in region '$REGION'${NC}"
    echo ""
    echo -e "${YELLOW}Available KeyPairs in $REGION:${NC}"
    aws ec2 describe-key-pairs --region "$REGION" --query 'KeyPairs[*].KeyName' --output table
    exit 1
fi
echo -e "${GREEN}✓ KeyPair '$KEY_NAME' found${NC}"

# Display deployment parameters
echo ""
echo -e "${CYAN}Deployment Parameters:${NC}"
echo "  Stack Name:        $STACK_NAME"
echo "  Region:            $REGION"
echo "  VPC ID:            $VPC_ID"
echo "  Private Subnets:   $PRIVATE_SUBNET_IDS"
echo "  Instance Type:     $INSTANCE_TYPE"
echo "  KeyPair:           $KEY_NAME"
echo "  Controllers:       $CONTROLLER_COUNT"
echo "  Workers:           $WORKER_COUNT"
echo "  VPC CIDR:          $VPC_CIDR"
echo "  SSH Access From:   $SSH_LOCATION"
echo ""

# Ask for confirmation
read -p "Do you want to proceed with deployment? (yes/no): " CONFIRMATION
if [[ ! "$CONFIRMATION" =~ ^(yes|y)$ ]]; then
    echo -e "${YELLOW}Deployment cancelled.${NC}"
    exit 0
fi

# Validate CloudFormation template
echo ""
echo -e "${YELLOW}Validating CloudFormation template...${NC}"
if ! aws cloudformation validate-template \
    --template-body "file://$TEMPLATE_PATH" \
    --region "$REGION" &> /dev/null; then
    echo -e "${RED}✗ Template validation failed${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Template validation successful${NC}"

# Check if stack already exists
echo ""
echo -e "${YELLOW}Checking if stack already exists...${NC}"
STACK_EXISTS=false
if aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --region "$REGION" &> /dev/null; then
    STACK_EXISTS=true
    echo -e "${YELLOW}⚠ Stack '$STACK_NAME' already exists${NC}"
    
    read -p "Do you want to update the existing stack? (yes/no): " UPDATE_CONFIRM
    if [[ ! "$UPDATE_CONFIRM" =~ ^(yes|y)$ ]]; then
        echo -e "${YELLOW}Deployment cancelled.${NC}"
        exit 0
    fi
else
    echo -e "${GREEN}✓ Stack does not exist, will create new stack${NC}"
fi

# Deploy or update the stack
echo ""
echo -e "${YELLOW}Deploying CloudFormation stack...${NC}"
echo -e "${YELLOW}This may take 5-10 minutes...${NC}"
echo ""

if [ "$STACK_EXISTS" = true ]; then
    # Update existing stack
    aws cloudformation update-stack \
        --stack-name "$STACK_NAME" \
        --template-body "file://$TEMPLATE_PATH" \
        --parameters \
            ParameterKey=VpcId,ParameterValue="$VPC_ID" \
            ParameterKey=PrivateSubnetIds,ParameterValue="\"$PRIVATE_SUBNET_IDS\"" \
            ParameterKey=InstanceType,ParameterValue="$INSTANCE_TYPE" \
            ParameterKey=KeyName,ParameterValue="$KEY_NAME" \
            ParameterKey=ControllerCount,ParameterValue="$CONTROLLER_COUNT" \
            ParameterKey=WorkerCount,ParameterValue="$WORKER_COUNT" \
            ParameterKey=VpcCidr,ParameterValue="$VPC_CIDR" \
            ParameterKey=SSHLocation,ParameterValue="$SSH_LOCATION" \
        --capabilities CAPABILITY_IAM \
        --region "$REGION"
    
    echo -e "${YELLOW}Stack update initiated. Waiting for completion...${NC}"
    
    if ! aws cloudformation wait stack-update-complete \
        --stack-name "$STACK_NAME" \
        --region "$REGION"; then
        echo ""
        echo -e "${RED}✗ Stack update failed!${NC}"
        echo ""
        echo -e "${YELLOW}Check the CloudFormation console for more details:${NC}"
        echo -e "${YELLOW}https://console.aws.amazon.com/cloudformation/home?region=$REGION#/stacks${NC}"
        exit 1
    fi
else
    # Create new stack
    aws cloudformation create-stack \
        --stack-name "$STACK_NAME" \
        --template-body "file://$TEMPLATE_PATH" \
        --parameters \
            ParameterKey=VpcId,ParameterValue="$VPC_ID" \
            ParameterKey=PrivateSubnetIds,ParameterValue="\"$PRIVATE_SUBNET_IDS\"" \
            ParameterKey=InstanceType,ParameterValue="$INSTANCE_TYPE" \
            ParameterKey=KeyName,ParameterValue="$KEY_NAME" \
            ParameterKey=ControllerCount,ParameterValue="$CONTROLLER_COUNT" \
            ParameterKey=WorkerCount,ParameterValue="$WORKER_COUNT" \
            ParameterKey=VpcCidr,ParameterValue="$VPC_CIDR" \
            ParameterKey=SSHLocation,ParameterValue="$SSH_LOCATION" \
        --capabilities CAPABILITY_IAM \
        --region "$REGION"
    
    echo -e "${YELLOW}Stack creation initiated. Waiting for completion...${NC}"
    
    if ! aws cloudformation wait stack-create-complete \
        --stack-name "$STACK_NAME" \
        --region "$REGION"; then
        echo ""
        echo -e "${RED}✗ Stack creation failed!${NC}"
        echo ""
        echo -e "${YELLOW}Check the CloudFormation console for more details:${NC}"
        echo -e "${YELLOW}https://console.aws.amazon.com/cloudformation/home?region=$REGION#/stacks${NC}"
        exit 1
    fi
fi

echo ""
echo -e "${GREEN}✓ Stack deployment successful!${NC}"

# Get stack outputs
echo ""
echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}Deployment Complete!${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""

# Parse stack outputs
OUTPUTS=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --query 'Stacks[0].Outputs' \
    --output json)

CONTROLLER_IP=$(echo "$OUTPUTS" | grep -A 1 '"OutputKey": "ControllerPrivateIP"' | grep "OutputValue" | cut -d'"' -f4)
API_ENDPOINT=$(echo "$OUTPUTS" | grep -A 1 '"OutputKey": "KubernetesAPIEndpoint"' | grep "OutputValue" | cut -d'"' -f4)
SSH_COMMAND=$(echo "$OUTPUTS" | grep -A 1 '"OutputKey": "SSHCommand"' | grep "OutputValue" | cut -d'"' -f4)
KUBECONFIG_COMMAND=$(echo "$OUTPUTS" | grep -A 1 '"OutputKey": "KubeconfigCommand"' | grep "OutputValue" | cut -d'"' -f4)
GRAFANA_URL=$(echo "$OUTPUTS" | grep -A 1 '"OutputKey": "GrafanaDashboard"' | grep "OutputValue" | cut -d'"' -f4)

echo -e "${CYAN}Cluster Information:${NC}"
echo -e "${WHITE}  Controller Private IP: $CONTROLLER_IP${NC}"
echo -e "${WHITE}  Kubernetes API:        $API_ENDPOINT${NC}"
echo -e "${WHITE}  Grafana Dashboard:     $GRAFANA_URL${NC}"
echo ""

echo -e "${YELLOW}⚠ IMPORTANT: Cluster deployed in PRIVATE VPC${NC}"
echo -e "${YELLOW}  Access requires VPN or bastion host connection to the VPC${NC}"
echo ""

echo -e "${CYAN}Access Commands (via VPN/Bastion):${NC}"
echo -e "${WHITE}  SSH:                 $SSH_COMMAND${NC}"
echo -e "${WHITE}  Get Kubeconfig:      $KUBECONFIG_COMMAND${NC}"
echo ""

echo -e "${CYAN}Next Steps:${NC}"
echo -e "${YELLOW}  1. Connect to your VPC via VPN or bastion host${NC}"
echo -e "${YELLOW}  2. Wait 3-5 minutes for k0s installation to complete${NC}"
echo -e "${YELLOW}  3. SSH to the controller: $SSH_COMMAND${NC}"
echo -e "${YELLOW}  4. Check installation: sudo k0s status${NC}"
echo -e "${YELLOW}  5. View cluster info: cat ~/cluster-info.txt${NC}"
echo ""

echo -e "${CYAN}Lens IDE Setup (via VPN/Bastion):${NC}"
echo -e "${YELLOW}  1. Connect to VPC network${NC}"
echo -e "${YELLOW}  2. Download kubeconfig:${NC}"
echo -e "${WHITE}     scp ubuntu@${CONTROLLER_IP}:/home/ubuntu/lens-kubeconfig.yaml ./lens-kubeconfig.yaml${NC}"
echo -e "${YELLOW}  3. Import into Lens IDE${NC}"
echo -e "${YELLOW}  4. See LENS_SETUP.md for detailed instructions${NC}"
echo ""

echo -e "${CYAN}Monitoring (within VPC):${NC}"
echo -e "${YELLOW}  Grafana:    $GRAFANA_URL (admin/admin)${NC}"
echo ""

# Save outputs to file
OUTPUT_FILE="deployment-info.txt"
cat > "$OUTPUT_FILE" << EOF
k0s + Kosmotion Cluster Deployment Information
===============================================

Stack Name: $STACK_NAME
Region: $REGION
Deployment Time: $(date)

Cluster Information:
-------------------
Controller IP:       $CONTROLLER_IP
Kubernetes API:      $API_ENDPOINT
Grafana Dashboard:   $GRAFANA_URL

Access Commands:
---------------
SSH:                 $SSH_COMMAND
Get Kubeconfig:      $KUBECONFIG_COMMAND

Lens IDE Kubeconfig:
-------------------
scp ubuntu@${CONTROLLER_IP}:/home/ubuntu/lens-kubeconfig.yaml ./lens-kubeconfig.yaml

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
  ssh ubuntu@$CONTROLLER_IP "sudo k0s status"

View cluster nodes:
  ssh ubuntu@$CONTROLLER_IP "sudo k0s kubectl get nodes"

View all pods:
  ssh ubuntu@$CONTROLLER_IP "sudo k0s kubectl get pods -A"

Get cluster info:
  ssh ubuntu@$CONTROLLER_IP "cat ~/cluster-info.txt"

Delete stack:
  aws cloudformation delete-stack --stack-name $STACK_NAME --region $REGION
EOF

echo -e "${GREEN}Deployment information saved to: $OUTPUT_FILE${NC}"
echo ""
echo -e "${CYAN}============================================${NC}"
