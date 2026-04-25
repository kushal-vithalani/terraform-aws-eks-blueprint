# terraform-aws-eks-blueprint

A production-ready AWS EKS cluster built with Terraform, following AWS and Kubernetes best practices. Designed for teams that need a secure, scalable, and observable foundation — without starting from scratch.

---

## Architecture

```
VPC (multi-AZ)
├── Public Subnets    → ALB, NAT Gateway
├── Private Subnets   → EKS Worker Nodes
└── Intra Subnets     → EKS Control Plane ENIs

EKS Cluster
├── Managed Node Groups (on-demand + spot)
├── IRSA (IAM Roles for Service Accounts)
├── Cluster Autoscaler
├── AWS Load Balancer Controller
└── EBS CSI Driver

Security
├── Least-privilege IAM
├── Private API endpoint option
├── Security Groups (node ↔ control plane)
└── Secrets Manager integration
```

---

## Features

- **VPC** — Multi-AZ, public/private/intra subnets, NAT Gateway, VPC flow logs
- **EKS** — Managed node groups, private endpoint, envelope encryption with KMS
- **IRSA** — Fine-grained IAM per service account, no node-level AWS credentials
- **Autoscaling** — Cluster Autoscaler with on-demand + Spot mixed instance policy
- **Add-ons** — AWS Load Balancer Controller, EBS CSI Driver, CoreDNS, kube-proxy
- **Observability-ready** — Prometheus scrape annotations, CloudWatch Container Insights
- **Environments** — Separate `dev` and `prod` configurations via Terraform workspaces

---

## Prerequisites

- Terraform >= 1.5
- AWS CLI configured (`aws configure`)
- kubectl
- helm >= 3.x

---

## Quick Start

```bash
# Clone the repo
git clone https://github.com/kushal-vithalani/terraform-aws-eks-blueprint.git
cd terraform-aws-eks-blueprint

# Deploy dev environment
cd environments/dev
terraform init
terraform plan
terraform apply

# Configure kubectl
aws eks update-kubeconfig --region ap-south-1 --name dev-eks-cluster

# Verify
kubectl get nodes
```

---

## Repository Structure

```
terraform-aws-eks-blueprint/
├── modules/
│   ├── vpc/          # VPC, subnets, NAT, flow logs
│   ├── eks/          # EKS cluster, node groups, add-ons
│   └── irsa/         # IAM roles for service accounts
├── environments/
│   ├── dev/          # Dev tfvars and backend config
│   └── prod/         # Prod tfvars and backend config
├── scripts/
│   └── bootstrap.sh  # One-shot setup script
└── .github/
    └── workflows/    # Terraform CI/CD via GitHub Actions
```

---

## Module Inputs

### VPC Module

| Variable | Description | Default |
|---|---|---|
| `vpc_cidr` | CIDR block for the VPC | `10.0.0.0/16` |
| `azs` | Availability zones | `["ap-south-1a", "ap-south-1b", "ap-south-1c"]` |
| `private_subnets` | Private subnet CIDRs | `["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]` |
| `public_subnets` | Public subnet CIDRs | `["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]` |
| `enable_nat_gateway` | Enable NAT gateway | `true` |
| `enable_flow_logs` | Enable VPC flow logs to CloudWatch | `true` |

### EKS Module

| Variable | Description | Default |
|---|---|---|
| `cluster_name` | EKS cluster name | — |
| `cluster_version` | Kubernetes version | `1.30` |
| `node_instance_types` | EC2 instance types for nodes | `["t3.medium"]` |
| `node_min_size` | Min nodes per group | `1` |
| `node_max_size` | Max nodes per group | `5` |
| `node_desired_size` | Desired nodes per group | `2` |
| `enable_private_endpoint` | Restrict API to private network | `true` |
| `enable_kms_encryption` | Envelope encrypt etcd secrets | `true` |

---

## IRSA — IAM Roles for Service Accounts

IRSA allows pods to assume IAM roles without storing credentials on nodes. Each service account gets its own scoped role.

```hcl
module "irsa_s3_reader" {
  source = "../../modules/irsa"

  role_name        = "s3-reader"
  cluster_oidc_url = module.eks.cluster_oidc_issuer_url
  namespace        = "app"
  service_account  = "s3-reader-sa"

  policy_arns = [
    aws_iam_policy.s3_read.arn
  ]
}
```

---

## CI/CD Pipeline

GitHub Actions workflow runs on every PR and push to `main`:

1. `terraform fmt` — enforce formatting
2. `terraform validate` — syntax check
3. `terraform plan` — dry-run, output posted as PR comment
4. `terraform apply` — only on merge to `main`

---

## Cost Estimates (ap-south-1)

| Component | Dev (monthly) | Prod (monthly) |
|---|---|---|
| EKS Control Plane | ~$73 | ~$73 |
| EC2 Nodes (2x t3.medium) | ~$27 | ~$80+ |
| NAT Gateway | ~$35 | ~$35 |
| **Total estimate** | **~$135** | **~$190+** |

> Use `terraform destroy` to tear down dev environments when not in use.

---

## Security Considerations

- API server endpoint is **private by default** — access via VPN or bastion
- Node IAM roles follow **least-privilege** — no `AdministratorAccess`
- Secrets stored in **AWS Secrets Manager**, injected via External Secrets Operator
- KMS key used for **envelope encryption** of Kubernetes secrets in etcd

---

## Contributing

PRs welcome. Please open an issue first for major changes.

---

## License

MIT
