# AWS ECS Fargate Nested CloudFormation Stacks

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![CloudFormation](https://img.shields.io/badge/AWS-CloudFormation-orange)](https://aws.amazon.com/cloudformation/)
[![ECS Fargate](https://img.shields.io/badge/AWS-ECS%20Fargate-orange)](https://aws.amazon.com/fargate/)

Production-ready, modular CloudFormation nested stack for deploying containerized applications on AWS ECS Fargate with ALB integration, auto-scaling, and monitoring.

## 🏗️ Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                         Master Stack                              │
├──────────────────────────────────────────────────────────────────┤
│  ┌─────────┐  ┌──────────────────┐  ┌───────────────┐            │
│  │   ECR   │  │ Task Definition  │  │ Target Group  │            │
│  └─────────┘  └──────────────────┘  └───────────────┘            │
│                                              │                    │
│  ┌──────────────────┐                        │                    │
│  │  Listener Rule   │────────────────────────┘                    │
│  └──────────────────┘                                             │
│           │                                                       │
│           ▼                                                       │
│  ┌──────────────────────────────────────────────────────────┐    │
│  │                     ECS Service                           │    │
│  │   ┌────────┐  ┌────────┐  ┌────────┐                     │    │
│  │   │ Task 1 │  │ Task 2 │  │ Task N │  (Fargate)          │    │
│  │   └────────┘  └────────┘  └────────┘                     │    │
│  └──────────────────────────────────────────────────────────┘    │
│           │                                                       │
│           ▼                                                       │
│  ┌────────────────┐  ┌──────────────────────────────────────┐    │
│  │  Auto Scaling  │  │        CloudWatch Alarms              │    │
│  │  (CPU/Memory)  │  │  Medium(60%) High(80%) Critical(90%)  │    │
│  └────────────────┘  └──────────────────────────────────────┘    │
└──────────────────────────────────────────────────────────────────┘
```

## ✨ Features

- **7 Modular Nested Stacks** - Separation of concerns, easy maintenance
- **Auto Scaling** - CPU and memory-based target tracking
- **Multi-tier Alerting** - Medium/High/Critical thresholds with SNS
- **Security** - Private subnets, restricted ECR policy, no public IPs
- **Deployment Safety** - Circuit breaker with automatic rollback
- **ECR Lifecycle** - Keeps last 30 images automatically
- **CloudWatch Logs** - Centralized logging with configurable retention

## 📁 Repository Structure

```
aws-ecs-fargate-nested-stacks/
├── templates/
│   ├── master.yaml              # Orchestration stack
│   └── nested/
│       ├── ecr.yaml             # ECR Repository
│       ├── task-definition.yaml # Task Definition + Logs
│       ├── alb-target-group.yaml
│       ├── alb-listener-rule.yaml
│       ├── ecs-service.yaml
│       ├── ecs-autoscaling.yaml
│       └── cloudwatch-alarms.yaml
├── parameters/
│   ├── dev.json
│   └── prod.json
├── scripts/
│   ├── deploy.sh
│   ├── upload-templates.sh
│   ├── validate.sh
│   └── cleanup.sh
├── docs/
│   ├── ARCHITECTURE.md
│   └── PREREQUISITES.md
├── .github/workflows/
│   └── validate.yaml
├── Makefile
└── README.md
```

## 🚀 Quick Start

### Prerequisites

- AWS CLI configured
- Existing ECS Cluster
- Existing ALB with HTTPS listener
- VPC with private subnets
- Required IAM roles (see [docs/PREREQUISITES.md](docs/PREREQUISITES.md))

### 1. Clone & Initialize

```bash
git clone https://github.com/p05-cloud/aws-ecs-fargate-nested-stacks.git
cd aws-ecs-fargate-nested-stacks
make init
```

### 2. Upload Templates to S3

```bash
make upload S3_BUCKET=your-templates-bucket
```

### 3. Configure Parameters

Edit `parameters/dev.json` with your values (VPC, subnets, ALB, IAM roles, etc.)

### 4. Deploy

```bash
# Validate first
make validate

# Deploy to dev
make deploy ENV=dev

# Deploy to prod
make deploy-prod
```

## 📋 Key Parameters

| Parameter | Description |
|-----------|-------------|
| `TemplateS3Bucket` | S3 bucket with nested templates |
| `ClusterName` | ECS Cluster name |
| `ServiceName` | Service name |
| `ServiceCPU` | CPU units (256-4096) |
| `ServiceMemory` | Memory MB (512-8192) |
| `DesiredCount` | Initial task count |
| `MinCapacity` / `MaxCapacity` | Auto-scaling bounds |
| `ListenerRulePriority` | Unique per listener (1-50000) |

See [docs/PREREQUISITES.md](docs/PREREQUISITES.md) for full parameter list.

## 🛠️ Make Commands

```bash
make help           # Show all commands
make validate       # Validate templates
make upload         # Upload to S3
make deploy         # Deploy stack
make deploy-dev     # Deploy to dev
make deploy-prod    # Deploy to prod (confirmation)
make delete         # Delete stack
make status         # Stack status
make outputs        # Stack outputs
```

## 📊 Monitoring

| Alarm | Threshold | Period |
|-------|-----------|--------|
| CPU Medium | 60% | 5 min |
| CPU High | 80% | 3 min |
| CPU Critical | 90% | 1 min |
| Memory Medium | 60% | 5 min |
| Memory High | 80% | 3 min |
| Memory Critical | 90% | 1 min |

## 🔒 Security Features

- ECR restricted to account-only access
- Tasks in private subnets (no public IP)
- Deployment circuit breaker with rollback
- Configurable IAM roles (least privilege)

## 📚 Documentation

- [Architecture Details](docs/ARCHITECTURE.md)
- [Prerequisites & IAM Roles](docs/PREREQUISITES.md)

## 🤝 Contributing

1. Fork the repo
2. Create feature branch
3. Validate: `make validate && make lint`
4. Submit PR

## 📝 License

MIT License - see [LICENSE](LICENSE)

## 👤 Author

**p05-cloud** - [@p05-cloud](https://github.com/p05-cloud)

---

⭐ Star this repo if it helped you!
