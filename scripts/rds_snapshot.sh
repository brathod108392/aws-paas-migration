#!/usr/bin/env bash
# scripts/rds_snapshot.sh
# Triggers a manual RDS snapshot before major deployments or migrations
# Usage: ./scripts/rds_snapshot.sh [db-instance-identifier]

set -euo pipefail

DB_INSTANCE="${1:-agency-mysql-prod}"
REGION="ap-south-1"
TIMESTAMP=$(date '+%Y%m%d-%H%M%S')
SNAPSHOT_ID="${DB_INSTANCE}-manual-${TIMESTAMP}"

echo "Triggering manual snapshot for: $DB_INSTANCE"
echo "Snapshot ID: $SNAPSHOT_ID"

aws rds create-db-snapshot \
  --db-instance-identifier "$DB_INSTANCE" \
  --db-snapshot-identifier "$SNAPSHOT_ID" \
  --region "$REGION"

echo "Waiting for snapshot to become available..."
aws rds wait db-snapshot-available \
  --db-snapshot-identifier "$SNAPSHOT_ID" \
  --region "$REGION"

# Print snapshot details
aws rds describe-db-snapshots \
  --db-snapshot-identifier "$SNAPSHOT_ID" \
  --region "$REGION" \
  --query "DBSnapshots[0].{ID:DBSnapshotIdentifier,Status:Status,AllocatedStorage:AllocatedStorage,SnapshotCreateTime:SnapshotCreateTime}" \
  --output table

echo "Snapshot $SNAPSHOT_ID is ready."
