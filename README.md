# AWS Server Consolidation & PaaS Migration

> Infrastructure consolidation project for a digital marketing agency based in Surat. Migrated 6 self-managed EC2 instances to AWS managed services (Elastic Beanstalk, RDS, ElastiCache, S3/CloudFront), resulting in a **44% reduction in monthly AWS spend**.

---

## Project Overview

The agency was running 6 separate EC2 instances — one per client web application — each requiring manual OS patching, individual monitoring, and separate MySQL installs. This project re-platformed the workloads onto managed AWS services to reduce operational overhead and cost.

### Before

| Component | Setup |
|-----------|-------|
| App hosting | 6x EC2 instances (self-managed) |
| Databases | 3x MySQL on EC2 |
| Caching | None |
| Static assets | Per-instance storage |
| Monitoring | None |
| Patching | Manual, ad hoc |

### After

| Component | Setup |
|-----------|-------|
| App hosting | AWS Elastic Beanstalk (4 apps migrated) |
| Databases | Amazon RDS MySQL (Multi-AZ, shared instance) |
| Caching | Amazon ElastiCache (Redis) |
| Static assets | S3 + CloudFront CDN |
| Monitoring | CloudWatch dashboards + SNS → Slack |
| Patching | Ansible playbooks on cron schedule |

---

## Repository Structure

```
.
├── ansible/
│   ├── inventory/              # Host inventory files
│   ├── playbooks/              # Top-level playbooks
│   └── roles/
│       ├── patching/           # OS security patching
│       ├── log-rotation/       # Log rotation config
│       └── cert-renewal/       # SSL cert renewal (Certbot)
├── elasticbeanstalk/
│   ├── app1-config/            # Sample EB environment config
│   └── .ebextensions/          # EB config files (scaling, env vars)
├── cloudwatch/
│   ├── dashboards/             # Dashboard JSON definitions
│   └── alarms/                 # Alarm definitions (Terraform-style or JSON)
├── scripts/
│   ├── deploy.sh               # EB deploy helper script
│   ├── rds_snapshot.sh         # Manual RDS snapshot trigger
│   └── cost_tag_audit.sh       # Audit missing cost allocation tags
├── cost-reporting/
│   └── monthly_report_template.md
└── docs/
    ├── architecture.md
    └── runbook.md
```

---

## Key Results

- **44% reduction** in monthly AWS bill by consolidating onto shared managed services
- **OS patching eliminated** for 4 of 6 applications (Elastic Beanstalk managed runtimes)
- **DB connection spike detected and alerted within 4 minutes** via CloudWatch alarm before any client-facing impact
- Reduced average page load time through ElastiCache Redis caching layer
- Per-client cost visibility via AWS Cost Explorer tagging

---

## AWS Services Used

- **Elastic Beanstalk** — App hosting with auto-scaling and rolling deployments
- **RDS MySQL** (Multi-AZ) — Consolidated database with per-client schemas
- **ElastiCache Redis** — Shared caching layer
- **S3 + CloudFront** — Static asset hosting and CDN
- **CloudWatch** — Metrics, dashboards, alarms
- **SNS** — Alert routing to Slack
- **Cost Explorer** — Per-client cost tagging and reporting
- **Ansible** — Automation for remaining EC2-hosted apps

---

## Prerequisites

- AWS CLI configured with appropriate IAM permissions
- EB CLI installed (`pip install awsebcli`)
- Ansible 2.12+ installed
- Python 3.9+
