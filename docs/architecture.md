# Architecture Documentation

## Overview

This document describes the consolidated AWS infrastructure for the digital marketing agency's client web applications, post-migration.

---

## Architecture Diagram (Text)

```
                        Internet
                           │
                    [Route 53 / DNS]
                           │
                    [CloudFront CDN]
                    /              \
            Static Assets        Dynamic Requests
            (S3 Bucket)               │
                              [Application Load Balancer]
                              /    /    \    \
                         [EB Env] [EB Env] [EB Env] [EB Env]
                         ClientA  ClientB  ClientC  ClientD
                              \    /    \    /
                         [ElastiCache Redis]
                         (shared caching layer)
                                  │
                          [Amazon RDS MySQL]
                          (Multi-AZ, single instance)
                          clienta_db | clientb_db | ...

          [EC2 - ClientE]  [EC2 - ClientF]
          (legacy, Ansible managed)
                    \           /
                [Same RDS instance]

          [CloudWatch Dashboards + Alarms]
                         │
                    [SNS Topic]
                         │
                  [Slack #aws-alerts]
```

---

## Components

### Elastic Beanstalk (4 environments)

- **Platform:** PHP 8.1 / Amazon Linux 2
- **Instance type:** t3.small (scales to t3.medium under load)
- **Scaling:** 1–3 instances per environment, CPU-based trigger (25%/70%)
- **Deployment:** Rolling, 50% batch size, health-gated
- **Managed updates:** Minor platform updates, Sundays 1am IST
- **Logs:** Streamed to CloudWatch Logs, 30-day retention

### Amazon RDS MySQL

- **Engine:** MySQL 8.0
- **Instance:** db.t3.medium
- **Storage:** 100GB gp3, autoscaling enabled (max 200GB)
- **Multi-AZ:** Enabled (production)
- **Databases:** One schema per client (`clienta_db`, `clientb_db`, etc.)
- **Backups:** Automated daily snapshots, 7-day retention; manual snapshots before major changes
- **Parameter group:** Custom — `max_connections=300`, `innodb_buffer_pool_size` tuned

### Amazon ElastiCache (Redis)

- **Node type:** cache.t3.micro
- **Engine:** Redis 7.x
- **Use:** Session cache, query result cache, rate limiting
- **Eviction policy:** `allkeys-lru`
- **Auth:** Redis AUTH token stored in Parameter Store

### S3 + CloudFront

- **Bucket:** `agency-static-assets` (private, OAC-restricted)
- **CDN:** CloudFront distribution with HTTPS enforced
- **Cache behaviour:** 1-year TTL for versioned assets, short TTL for index.html
- **Cost:** Eliminated per-instance EBS storage for static files

### EC2 (Legacy — ClientE and ClientF)

- Remaining on EC2 due to non-standard application dependencies
- Ansible-managed for patching, log rotation, and cert renewal
- Connected to shared RDS instance and same monitoring stack
- Migration to EB planned (pending application refactor)

---

## Networking

- All resources in `ap-south-1` (Mumbai)
- EB environments, RDS, and ElastiCache in private subnets
- ALB in public subnets
- Security groups: EB instances allowed → RDS (3306) and ElastiCache (6379) only
- EC2 legacy instances: same SG rules applied manually

---

## Secrets Management

- Database credentials, Redis auth token, and application keys stored in AWS Systems Manager Parameter Store (SecureString, KMS-encrypted)
- Retrieved at instance startup via `.ebextensions/02-paramstore.config`
- No secrets in environment variables or source code

---

## Monitoring & Alerting

See `cloudwatch/` directory for full dashboard and alarm definitions.

**Alarms configured:**
- RDS CPU > 80% for 10 min
- RDS connections > 150 (detected connection spike within 4 minutes in production)
- RDS free storage < 5GB
- ElastiCache memory > 80%
- ALB 5xx rate spike
- EB environment health degraded

**Alert routing:** SNS → Lambda → Slack webhook → `#aws-alerts` channel
