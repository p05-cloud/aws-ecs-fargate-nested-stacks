# Prerequisites

## Required AWS Resources

### 1. ECS Cluster
```bash
aws ecs create-cluster --cluster-name my-cluster
```

### 2. VPC & Networking
- VPC with DNS hostnames enabled
- 2+ private subnets (different AZs)
- NAT Gateway or VPC Endpoints
- Security group for ECS tasks

**Security Group Rules:**
| Direction | Protocol | Port | Source/Dest |
|-----------|----------|------|-------------|
| Inbound | TCP | Container Port | ALB SG |
| Outbound | TCP | 443 | 0.0.0.0/0 |

### 3. Application Load Balancer
- Existing ALB with HTTPS (443) listener
- Valid SSL certificate

### 4. IAM Roles

**Task Execution Role** (ECR pull, logs):
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ecr:GetAuthorizationToken",
        "ecr:BatchCheckLayerAvailability",
        "ecr:GetDownloadUrlForLayer",
        "ecr:BatchGetImage",
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ],
      "Resource": "*"
    }
  ]
}
```

**Task Role** (app permissions): Based on your app needs

**Auto Scaling Role**:
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ecs:DescribeServices",
        "ecs:UpdateService",
        "cloudwatch:DescribeAlarms",
        "application-autoscaling:*"
      ],
      "Resource": "*"
    }
  ]
}
```

### 5. SNS Topic
```bash
aws sns create-topic --name my-alerts
```

### 6. S3 Bucket (for templates)
```bash
aws s3 mb s3://my-cfn-templates
```

## Quick Setup Commands

```bash
# Get VPC/Subnet IDs
aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,Tags[?Key==`Name`].Value|[0]]' --output table
aws ec2 describe-subnets --query 'Subnets[*].[SubnetId,AvailabilityZone]' --output table

# Get ALB/Listener ARNs
aws elbv2 describe-load-balancers --query 'LoadBalancers[*].[LoadBalancerName,LoadBalancerArn]' --output table
aws elbv2 describe-listeners --load-balancer-arn <ALB_ARN> --query 'Listeners[*].[Port,ListenerArn]' --output table
```

## Full Parameters Reference

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `TemplateS3Bucket` | String | Yes | S3 bucket with nested templates |
| `TemplateS3Prefix` | String | No | S3 prefix (default: templates/nested) |
| `ClusterName` | String | Yes | ECS Cluster name |
| `ServiceName` | String | Yes | Service name |
| `ServiceCPU` | Number | No | CPU units (default: 256) |
| `ServiceMemory` | Number | No | Memory MB (default: 512) |
| `ContainerPort` | Number | No | Container port (default: 80) |
| `DesiredCount` | Number | No | Initial tasks (default: 1) |
| `RepositoryName` | String | Yes | ECR repo name |
| `CustomImage` | String | No | Custom image URI |
| `EnvFileS3Arn` | String | No | S3 ARN for .env file |
| `TaskRoleArn` | String | Yes | Task IAM role ARN |
| `ExecutionRoleArn` | String | Yes | Execution IAM role ARN |
| `AutoScalingRoleArn` | String | Yes | Auto scaling IAM role ARN |
| `VpcId` | String | Yes | VPC ID |
| `Subnet1` | String | Yes | First private subnet |
| `Subnet2` | String | Yes | Second private subnet |
| `SecurityGroup` | String | Yes | Security group ID |
| `Existing443ListenerArn` | String | Yes | HTTPS listener ARN |
| `TargetGroupName` | String | Yes | Target group name |
| `HealthCheckPath` | String | No | Health check path (default: /health) |
| `ServicePathPattern` | String | No | Path pattern (default: /*) |
| `ServiceHeaderValue` | String | Yes | Host header value |
| `ListenerRulePriority` | Number | No | Rule priority (default: 100) |
| `MinCapacity` | Number | No | Min tasks (default: 1) |
| `MaxCapacity` | Number | No | Max tasks (default: 10) |
| `TargetValue` | Number | No | Scaling target % (default: 70) |
| `ScaleInCooldown` | Number | No | Scale-in cooldown (default: 300) |
| `ScaleOutCooldown` | Number | No | Scale-out cooldown (default: 60) |
| `CustomAlarmName` | String | Yes | Alarm name prefix |
| `SNSARN` | String | Yes | SNS topic ARN |
