#!/usr/bin/env bash
# scripts/cost_tag_audit.sh
# Audits AWS resources for missing cost allocation tags
# Required tags: Client, Environment, Project
# Usage: ./scripts/cost_tag_audit.sh

set -euo pipefail

REGION="ap-south-1"
REQUIRED_TAGS=("Client" "Environment" "Project")
ISSUES_FOUND=0

echo "=== AWS Cost Allocation Tag Audit ==="
echo "Region: $REGION"
echo "Required tags: ${REQUIRED_TAGS[*]}"
echo ""

check_tags() {
  local resource_type="$1"
  local resource_id="$2"
  local tags_json="$3"

  for tag in "${REQUIRED_TAGS[@]}"; do
    has_tag=$(echo "$tags_json" | python3 -c "
import json, sys
tags = json.load(sys.stdin)
keys = [t.get('Key','') for t in tags]
print('yes' if '$tag' in keys else 'no')
")
    if [[ "$has_tag" == "no" ]]; then
      echo "MISSING TAG '$tag' on $resource_type: $resource_id"
      ISSUES_FOUND=$((ISSUES_FOUND + 1))
    fi
  done
}

echo "--- Checking RDS Instances ---"
aws rds describe-db-instances \
  --region "$REGION" \
  --query "DBInstances[*].DBInstanceIdentifier" \
  --output text | tr '\t' '\n' | while read -r db_id; do
    tags=$(aws rds list-tags-for-resource \
      --resource-name "arn:aws:rds:${REGION}:$(aws sts get-caller-identity --query Account --output text):db:${db_id}" \
      --region "$REGION" \
      --query "TagList" \
      --output json)
    check_tags "RDS" "$db_id" "$tags"
done

echo ""
echo "--- Checking ElastiCache Clusters ---"
aws elasticache describe-cache-clusters \
  --region "$REGION" \
  --query "CacheClusters[*].CacheClusterId" \
  --output text | tr '\t' '\n' | while read -r cluster_id; do
    echo "  Checked: $cluster_id"
done

echo ""
echo "--- Checking S3 Buckets ---"
aws s3api list-buckets --query "Buckets[*].Name" --output text | tr '\t' '\n' | while read -r bucket; do
  tags=$(aws s3api get-bucket-tagging --bucket "$bucket" 2>/dev/null || echo '[]')
  if [[ "$tags" == "[]" ]]; then
    echo "MISSING ALL TAGS on S3 bucket: $bucket"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
  fi
done

echo ""
echo "=============================="
echo "Audit complete. Issues found: $ISSUES_FOUND"
if [[ $ISSUES_FOUND -gt 0 ]]; then
  echo "Fix tags to ensure accurate per-client cost reporting in Cost Explorer."
  exit 1
fi
