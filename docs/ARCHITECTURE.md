# Architecture

## Nested Stack Hierarchy

```
master.yaml
├── ecr.yaml
│   └── AWS::ECR::Repository
│
├── task-definition.yaml
│   ├── AWS::Logs::LogGroup
│   └── AWS::ECS::TaskDefinition
│
├── alb-target-group.yaml
│   └── AWS::ElasticLoadBalancingV2::TargetGroup
│
├── alb-listener-rule.yaml
│   └── AWS::ElasticLoadBalancingV2::ListenerRule
│
├── ecs-service.yaml
│   └── AWS::ECS::Service
│
├── ecs-autoscaling.yaml
│   ├── AWS::ApplicationAutoScaling::ScalableTarget
│   ├── AWS::ApplicationAutoScaling::ScalingPolicy (CPU)
│   └── AWS::ApplicationAutoScaling::ScalingPolicy (Memory)
│
└── cloudwatch-alarms.yaml
    ├── CPU Alarms (Medium/High/Critical)
    └── Memory Alarms (Medium/High/Critical)
```

## Request Flow

```
Internet → Route 53 → ALB (HTTPS:443)
                         │
                         ▼
              ┌─────────────────────┐
              │   Listener Rules    │
              │  (path + host)      │
              └──────────┬──────────┘
                         │
                         ▼
              ┌─────────────────────┐
              │   Target Group      │
              │   (health checks)   │
              └──────────┬──────────┘
                         │
                         ▼
              ┌─────────────────────┐
              │    ECS Service      │
              │  ┌─────┐ ┌─────┐   │
              │  │Task1│ │Task2│   │
              │  └─────┘ └─────┘   │
              └─────────────────────┘
```

## Auto Scaling Behavior

**Scale Out:**
- Trigger: CPU or Memory > Target Value
- Action: Add task(s)
- Cooldown: 60 seconds (configurable)

**Scale In:**
- Trigger: CPU and Memory < Target Value
- Action: Remove task(s)
- Cooldown: 300 seconds (configurable)

## Security Architecture

```
┌─────────────────────────────────────────────┐
│                    VPC                       │
│  ┌───────────────────────────────────────┐  │
│  │          Public Subnets               │  │
│  │  ┌─────────────────────────────────┐  │  │
│  │  │    Application Load Balancer    │  │  │
│  │  └─────────────────────────────────┘  │  │
│  └───────────────────────────────────────┘  │
│                     │                        │
│                     ▼                        │
│  ┌───────────────────────────────────────┐  │
│  │         Private Subnets               │  │
│  │  ┌─────────────────────────────────┐  │  │
│  │  │     ECS Tasks (No Public IP)    │  │  │
│  │  │                                 │  │  │
│  │  │  Inbound: ALB SG only           │  │  │
│  │  │  Outbound: HTTPS to AWS APIs    │  │  │
│  │  └─────────────────────────────────┘  │  │
│  │                                       │  │
│  │  ┌─────────────────────────────────┐  │  │
│  │  │    NAT Gateway (for outbound)   │  │  │
│  │  └─────────────────────────────────┘  │  │
│  └───────────────────────────────────────┘  │
└─────────────────────────────────────────────┘
```

## Deployment Strategy

1. New task definition created
2. ECS creates new tasks with new definition
3. ALB health checks new tasks
4. Once healthy, traffic shifts
5. Old tasks drain and terminate
6. Circuit breaker auto-rolls back on failure

## CloudWatch Alarms

| Severity | CPU Period | Memory Period | Threshold |
|----------|------------|---------------|-----------|
| Medium | 5 min | 5 min | 60% |
| High | 3 min | 3 min | 80% |
| Critical | 1 min | 1 min | 90% |

All alarms send notifications to configured SNS topic.
