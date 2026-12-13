# 0005. CI → cloud auth: self-hosted runner with the instance role

- Status: accepted

## Context
CD has to push to ECR and deploy to k3s without long-lived AWS keys in GitHub.
In Learner Lab we cannot create the IAM role that GitHub OIDC needs.

## Decision
A GitHub Actions runner runs on the k3s server and uses `LabInstanceProfile`
(short-lived credentials from IMDS) and the local kubeconfig. Only `cd`,
`release` and `rollback` use it (`runs-on: [self-hosted, dv-renata-akhmetshina-4265]`);
pull requests run on GitHub-hosted runners, so code from forks never reaches the VM.
`release` and `rollback` require approval in the `prod` environment.

## Alternatives
- **OIDC role**: the best option on a real account; impossible in Learner Lab.
- **Short-lived keys pasted into GitHub secrets**: expire every session, easy to forget.

## Consequences
The runner VM is a privileged machine; it is reachable only by SSH from my IP.
