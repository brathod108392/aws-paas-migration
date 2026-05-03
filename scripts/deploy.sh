#!/usr/bin/env bash
# scripts/deploy.sh
# Helper script for deploying a client app to Elastic Beanstalk
# Usage: ./scripts/deploy.sh <env-name> [--dry-run]
# Example: ./scripts/deploy.sh clienta-prod

set -euo pipefail

ENV_NAME="${1:-}"
DRY_RUN="${2:-}"
REGION="ap-south-1"
SLACK_WEBHOOK="${SLACK_WEBHOOK_URL:-}"

if [[ -z "$ENV_NAME" ]]; then
  echo "Usage: $0 <eb-environment-name> [--dry-run]"
  exit 1
fi

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }
notify_slack() {
  local msg="$1"
  if [[ -n "$SLACK_WEBHOOK" ]]; then
    curl -s -X POST -H 'Content-type: application/json' \
      --data "{\"text\":\"$msg\"}" "$SLACK_WEBHOOK" > /dev/null
  fi
}

log "Starting deployment to EB environment: $ENV_NAME"

# Confirm environment exists
if ! eb status "$ENV_NAME" --region "$REGION" &>/dev/null; then
  log "ERROR: Environment $ENV_NAME not found in region $REGION"
  exit 1
fi

# Check environment health before deploying
HEALTH=$(aws elasticbeanstalk describe-environments \
  --environment-names "$ENV_NAME" \
  --region "$REGION" \
  --query "Environments[0].Health" \
  --output text)

if [[ "$HEALTH" != "Green" ]]; then
  log "WARNING: Environment health is $HEALTH — proceeding with caution"
  notify_slack ":warning: *Deploy warning* — $ENV_NAME health is $HEALTH before deploy started"
fi

if [[ "$DRY_RUN" == "--dry-run" ]]; then
  log "DRY RUN — skipping actual deploy. Would deploy to: $ENV_NAME"
  exit 0
fi

notify_slack ":rocket: *Deploy started* — $ENV_NAME (by $(git config user.name 2>/dev/null || echo 'unknown'))"

# Deploy using EB CLI (rolling deployment configured in env-config.yml)
eb deploy "$ENV_NAME" --region "$REGION" --timeout 20

EXIT_CODE=$?
if [[ $EXIT_CODE -eq 0 ]]; then
  log "Deployment to $ENV_NAME completed successfully"
  notify_slack ":white_check_mark: *Deploy successful* — $ENV_NAME"
else
  log "ERROR: Deployment to $ENV_NAME failed (exit code $EXIT_CODE)"
  notify_slack ":x: *Deploy FAILED* — $ENV_NAME — check EB console"
  exit $EXIT_CODE
fi
