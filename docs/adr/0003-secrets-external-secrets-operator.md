# 0003. Secrets: AWS Secrets Manager + External Secrets Operator

- Status: accepted

## Context
DB passwords, `SECRET_KEY` and the Grafana password must live in a cloud secret
manager, reach the pods without being copied by hand, and be rotatable. Nothing
secret may be in git, images, Terraform state in git or CI logs.

## Decision
Terraform creates **empty placeholders** `dv-renata-akhmetshina-4265/*` in
Secrets Manager; `ops/init-secrets.sh` fills them with random values (never in
Terraform). External Secrets Operator uses a `ClusterSecretStore` with **no
credentials**: the AWS SDK picks up `LabInstanceProfile` from IMDSv2 (hop limit 2).
`ExternalSecret`s refresh every minute and create Kubernetes `Secret`s. The app
reads them as files (`SECRET_KEY_FILE`, `DB_PASSWORD_FILE`). The same operator
generates the ECR pull secret (`ECRAuthorizationToken`, refreshed every 6 h).
Rotation: `ops/rotate-db-password.sh` writes a new value, changes the role in
PostgreSQL, forces a sync and restarts the Deployment.

## Alternatives
- **CI job that runs `kubectl create secret`**: secrets pass through CI, no automatic refresh.
- **SSM Parameter Store SecureString**: cheaper, but Secrets Manager has versions and stages for rotation.
- **Sealed Secrets**: encrypted values in git, but not a cloud secret manager.

## Consequences
Any pod that can reach IMDS gets the instance role. Acceptable here; on real AWS
I would use IRSA or EKS Pod Identity with one role per service account.
