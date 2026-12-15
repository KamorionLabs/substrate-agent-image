#!/bin/sh
# Runs inside the image (CI): every tool answers, and agent-init writes the
# profiles and the cluster list from AGENT_AWS_ACCOUNTS.
set -eux
[ "$(id -un)" = agent ]
claude --version
aws --version
kubectl version --client
gh --version
git --version
jq --version
rg --version
grep -qx '\[profile client-a-prod\]' "$HOME/.aws/config"
grep -qx 'credential_process = /usr/local/bin/aws-credential-process client-a-prod' "$HOME/.aws/config"
grep -qx '\[profile client-a-preprod\]' "$HOME/.aws/config"
grep -qx 'client-a-prod eu-west-3 cluster-a' "$HOME/.kube/clusters"
[ "$AWS_PROFILE" = client-a-prod ]
