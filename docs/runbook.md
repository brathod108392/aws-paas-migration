# Operations Runbook

Quick reference for common operational tasks on the agency AWS infrastructure.

---

## Deployments

### Deploy a client app to Elastic Beanstalk
```bash
# From the application repo root (requires EB CLI configured)
./scripts/deploy.sh clienta-prod

# Dry run first
./scripts/deploy.sh clienta-prod --dry-run
```

### Clone an environment (e.g. for a new client)
```bash
eb clone clienta-prod --clone_name clientg-prod --region ap-south-1
# Then update environment variables for the new client
eb setenv DB_NAME=clientg_db -e clientg-prod
```

---

## Database

### Take a manual snapshot before a risky change
```bash
./scripts/rds_snapshot.sh agency-mysql-prod
```

### Connect to RDS (from a bastion or local with SSH tunnel)
```bash
# SSH tunnel via bastion
ssh -L 3307:agency-rds.xxxxxxxxx.ap-south-1.rds.amazonaws.com:3306 ec2-user@<bastion-ip> -N &

# Then connect locally
mysql -h 127.0.0.1 -P 3307 -u admin -p
```

### Check slow query log
```bash
aws rds download-db-log-file-portion \
  --db-instance-identifier agency-mysql-prod \
  --log-file-name slowquery/mysql-slowquery.log \
  --region ap-south-1 \
  --output text
```

---

## Ansible (Legacy EC2 hosts)

### Run security patches manually
```bash
cd ansible/
ansible-playbook -i inventory/hosts.ini playbooks/patch.yml --check  # dry run
ansible-playbook -i inventory/hosts.ini playbooks/patch.yml
```

### Renew SSL certificates
```bash
ansible-playbook -i inventory/hosts.ini playbooks/maintenance.yml --tags cert-renewal
```

### Run against a single host
```bash
ansible-playbook -i inventory/hosts.ini playbooks/patch.yml --limit app5-client-e.example.internal
```

---

## CloudWatch

### Check active alarms
```bash
aws cloudwatch describe-alarms \
  --state-value ALARM \
  --region ap-south-1 \
  --query "MetricAlarms[*].{Name:AlarmName,Reason:StateReason}" \
  --output table
```

### Recreate alarms from definition file
```bash
# Parse alarms.yml and create via CLI (or use Terraform)
# See cloudwatch/alarms/alarms.yml for full definitions
```

---

## Cost & Tagging

### Audit missing cost allocation tags
```bash
./scripts/cost_tag_audit.sh
```

### View per-client costs in CLI
```bash
aws ce get-cost-and-usage \
  --time-period Start=2024-01-01,End=2024-02-01 \
  --granularity MONTHLY \
  --filter '{"Tags": {"Key": "Client", "Values": ["ClientA"]}}' \
  --metrics BlendedCost \
  --region us-east-1  # Cost Explorer API is always us-east-1
```

---

## Incident Response

### RDS connection spike (as seen in production)
1. Check CloudWatch alarm in Slack `#aws-alerts`
2. Identify which app is holding connections:
   ```sql
   SHOW PROCESSLIST;
   SELECT user, db, COUNT(*) FROM information_schema.processlist GROUP BY user, db;
   ```
3. If a specific EB environment is culpable, check its logs:
   ```bash
   eb logs clienta-prod --region ap-south-1
   ```
4. Scale down the offending environment or restart app servers if connections aren't releasing:
   ```bash
   eb restart clienta-prod
   ```

### EB environment health degraded
1. Check EB events: `eb events clienta-prod`
2. Check instance logs: `eb logs clienta-prod`
3. Check ALB target group health in console
4. Roll back if recent deploy caused it: `eb deploy --version <previous-version-label>`

---

## Scheduled Cron Jobs (on Ansible control node)

```cron
# Security patching — Sundays 2am IST
0 2 * * 0 cd /opt/ansible/aws-paas-migration && ansible-playbook -i ansible/inventory/hosts.ini ansible/playbooks/patch.yml >> /var/log/ansible-cron.log 2>&1

# Log rotation + cert renewal — 1st of month, 3am IST
0 3 1 * * cd /opt/ansible/aws-paas-migration && ansible-playbook -i ansible/inventory/hosts.ini ansible/playbooks/maintenance.yml >> /var/log/ansible-cron.log 2>&1

# Cost tag audit — every Monday 9am IST
0 9 * * 1 cd /opt/ansible/aws-paas-migration && ./scripts/cost_tag_audit.sh >> /var/log/tag-audit.log 2>&1
```
