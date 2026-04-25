#!/usr/bin/env bash
set -euo pipefail

# bootstrap.sh — one-shot setup for the EKS blueprint
# Usage: ./scripts/bootstrap.sh <environment> <region>
# Example: ./scripts/bootstrap.sh dev ap-south-1

ENV=${1:-dev}
REGION=${2:-ap-south-1}
CLUSTER_NAME="${ENV}-eks-cluster"

echo ">>> Deploying EKS Blueprint — environment: $ENV, region: $REGION"

# 1. Deploy Terraform
cd "environments/$ENV"
terraform init
terraform apply -auto-approve

# 2. Configure kubectl
echo ">>> Configuring kubectl..."
aws eks update-kubeconfig \
  --region "$REGION" \
  --name "$CLUSTER_NAME"

# 3. Verify cluster
echo ">>> Verifying cluster nodes..."
kubectl get nodes -o wide

echo ""
echo "✓ EKS cluster $CLUSTER_NAME is ready."
echo "  Run: kubectl get nodes"
