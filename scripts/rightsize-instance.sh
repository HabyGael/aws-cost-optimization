#!/bin/bash
# rightsize-instance.sh
# Changes the instance type of an EC2 instance (for example t3.small -> t3.micro).
# An instance type can only be changed while the instance is stopped, so the
# script stops it, waits, changes the type, starts it again and shows the result.
# These are the AWS CLI commands I ran in the lab, grouped into one script.
#
# Usage: ./rightsize-instance.sh <instance-id> <new-instance-type>
# Example: ./rightsize-instance.sh i-0123456789abcdef0 t3.micro

set -euo pipefail

INSTANCE_ID="${1:-}"
NEW_TYPE="${2:-}"
if [ -z "$INSTANCE_ID" ] || [ -z "$NEW_TYPE" ]; then
  echo "Usage: $0 <instance-id> <new-instance-type>"
  exit 1
fi

CURRENT_TYPE=$(aws ec2 describe-instances --instance-ids "$INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].InstanceType' --output text)
echo "Current type: $CURRENT_TYPE -> new type: $NEW_TYPE"

if [ "$CURRENT_TYPE" = "$NEW_TYPE" ]; then
  echo "The instance already has this type. Nothing to do."
  exit 0
fi

# 1. Stop the instance and wait until it is fully stopped
aws ec2 stop-instances --instance-ids "$INSTANCE_ID" > /dev/null
echo "Stopping $INSTANCE_ID..."
aws ec2 wait instance-stopped --instance-ids "$INSTANCE_ID"

# 2. Change the instance type
aws ec2 modify-instance-attribute \
  --instance-id "$INSTANCE_ID" \
  --instance-type "{\"Value\": \"$NEW_TYPE\"}"

# 3. Start it again and wait until it is running
aws ec2 start-instances --instance-ids "$INSTANCE_ID" > /dev/null
echo "Starting $INSTANCE_ID..."
aws ec2 wait instance-running --instance-ids "$INSTANCE_ID"

# 4. Check the result (the public IP address changes after a stop/start)
aws ec2 describe-instances --instance-ids "$INSTANCE_ID" \
  --query 'Reservations[].Instances[].[InstanceType,State.Name,PublicDnsName]' \
  --output table
