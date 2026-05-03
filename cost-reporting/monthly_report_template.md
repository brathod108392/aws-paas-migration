# Monthly AWS Cost Report — [MONTH YEAR]
**Agency:** Digital Marketing Agency, Surat  
**Report generated:** [DATE]  
**Prepared by:** Infrastructure Team

---

## Summary

| Metric | Value |
|--------|-------|
| Total AWS spend this month | ₹ X,XX,XXX |
| vs. last month | ▲/▼ X% |
| vs. pre-migration baseline (6x EC2) | ▼ 44% |

---

## Cost by Client (via Cost Explorer Tags)

| Client Tag | Service Breakdown | Total (INR) | vs. Last Month |
|------------|-------------------|-------------|----------------|
| ClientA | EB + RDS share + CDN | ₹ | |
| ClientB | EB + RDS share + CDN | ₹ | |
| ClientC | EB + RDS share + CDN | ₹ | |
| ClientD | EB + RDS share + CDN | ₹ | |
| ClientE | EC2 (legacy) + RDS share | ₹ | |
| ClientF | EC2 (legacy) + RDS share | ₹ | |
| Shared/Infra | ElastiCache, CloudWatch, SNS, Data Transfer | ₹ | |
| **Total** | | **₹** | |

> **Note:** Shared services (ElastiCache, CloudWatch, SNS) are split equally across 6 clients unless a specific client drove significant usage. Methodology documented in `docs/cost-allocation-methodology.md`.

---

## Service Cost Breakdown

| AWS Service | This Month (INR) | Notes |
|-------------|-----------------|-------|
| Elastic Beanstalk (EC2) | ₹ | 4 environments, t3.small, auto-scaling |
| Amazon RDS (Multi-AZ) | ₹ | db.t3.medium, 100GB storage |
| Amazon ElastiCache (Redis) | ₹ | cache.t3.micro |
| S3 + CloudFront | ₹ | Static assets + CDN |
| EC2 (legacy apps) | ₹ | ClientE and ClientF only |
| CloudWatch | ₹ | Dashboards, alarms, log ingestion |
| Data Transfer | ₹ | |
| **Total** | **₹** | |

---

## Cost Anomalies / Notes

- [ ] Any unexpected spikes?
- [ ] Any resources left running post-project?
- [ ] Savings Plan or Reserved Instance opportunities?

---

## Actions for Next Month

- [ ] Review ElastiCache node size — currently at X% memory utilisation
- [ ] Confirm ClientE and ClientF migration timeline to EB
- [ ] Evaluate RDS storage autoscaling trigger (currently at X% capacity)
