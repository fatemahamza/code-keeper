#!/bin/bash

GITLAB_ID="i-0cb16be870894d744"
RUNNER_ID="i-09e61dc039e5206a9"
REGION="us-east-1"
INVENTORY="inventory/hosts.ini"
KEY="~/.ssh/CD_key.pem"

start() {
  echo "Starting GitLab and Runner instances..."
  aws ec2 start-instances --instance-ids $GITLAB_ID $RUNNER_ID --region $REGION

  echo "Waiting for instances to be running..."
  aws ec2 wait instance-running --instance-ids $GITLAB_ID $RUNNER_ID --region $REGION

  echo "Fetching new IPs..."
  GITLAB_IP=$(aws ec2 describe-instances --instance-ids $GITLAB_ID --region $REGION \
    --query "Reservations[0].Instances[0].PublicIpAddress" --output text)
  RUNNER_IP=$(aws ec2 describe-instances --instance-ids $RUNNER_ID --region $REGION \
    --query "Reservations[0].Instances[0].PublicIpAddress" --output text)

  echo "Updating Ansible inventory..."
  cat > $INVENTORY <<EOF
[gitlab]
gitlab-server ansible_host=$GITLAB_IP

[runners]
gitlab-runner ansible_host=$RUNNER_IP
EOF

  echo ""
  echo "GitLab IP:  $GITLAB_IP"
  echo "Runner IP:  $RUNNER_IP"
  echo "GitLab URL: http://$GITLAB_IP"
  echo ""
  echo "Waiting for GitLab to be reachable..."
  until curl -s -o /dev/null -w "%{http_code}" http://$GITLAB_IP | grep -qE "200|302"; do
    echo "  Not ready yet, retrying in 10s..."
    sleep 10
  done

  echo "GitLab is up! Go to http://$GITLAB_IP"
}

stop() {
  echo "Stopping GitLab and Runner instances..."
  aws ec2 stop-instances --instance-ids $GITLAB_ID $RUNNER_ID --region $REGION

  echo "Waiting for instances to stop..."
  aws ec2 wait instance-stopped --instance-ids $GITLAB_ID $RUNNER_ID --region $REGION

  echo "All instances stopped."
}

case "$1" in
  start) start ;;
  stop)  stop  ;;
  *)
    echo "Usage: ./gitlab-manage.sh [start|stop]"
    exit 1
    ;;
esac