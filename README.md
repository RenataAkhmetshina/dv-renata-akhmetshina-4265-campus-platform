# Movie nights — dv-renata-akhmetshina-4265

> **CSS4003 DevOps 2 — Final Project (Narxoz University).** Built from the
> [campus-app template](https://github.com/weeebdev-edu/css4003-final-project).
> Owner: **Renata Akhmetshina (S23070342)**. Track: **AWS Academy Learner Lab** (us-east-1).

**Movie nights** is a small service for planning movie evenings in the dorm:
every *item* is one movie night (title = the movie, description = when, where
and who brings the snacks). The app is the template's FastAPI service; this
repository adds everything needed to run it in production: Terraform, a k3s
cluster on EC2, a self-hosted PostgreSQL with roles and backups, secrets from
AWS Secrets Manager, CI/CD with security gates, monitoring and central logs.

- Live URL: http://32.195.111.146/ (see `terraform output app_url`)
- Demo video: https://drive.google.com/file/d/1Jj6z_BOSW2FwDU_ICB5iXO1Z5gKGF3h3/view?usp=sharing
- Grafana: `kubectl -n dv-renata-akhmetshina-4265-monitoring port-forward svc/dv-renata-akhmetshina-4265-grafana 3000:80` → http://localhost:3000
- Report: `<link to REPORT.pdf>`

## My variant

| Field | Value | Where it is applied |
|---|---|---|
| theme | Movie nights | `APP_NAME` in `k8s/app/configmap.yaml`, `.env.example`, `ops/seed-data.sh`, this README |
| resource_prefix | `dv-renata-akhmetshina-4265` | every name in `infra/terraform/*.tf`, `k8s/**`, `k8s/helm/*.yaml` |
| vpc_cidr | `10.134.0.0/16` | `infra/terraform/variables.tf` (public `10.134.1.0/24`, private `10.134.11.0/24`) |
| db_engine | postgresql (self-hosted) | `k8s/db/statefulset.yaml` (PostgreSQL 18 StatefulSet + PVC) |
| clickhouse_required | no | — |
| cluster | k3s-2-nodes | `infra/terraform/compute.tf` (server in public, agent in private subnet) |
| logging_stack | loki-alloy | `k8s/helm/loki.yaml`, `k8s/helm/alloy.yaml` |
| password_min_length | 16 | `passwordcheck.min_password_length=16` in `k8s/db/statefulset.yaml`, `PASSWORD_MIN_LENGTH` in `k8s/app/configmap.yaml`, CI job `password-policy` |
| password_require_symbol | no | `PASSWORD_REQUIRE_SYMBOL=false` (app + CI) |
| hpa_cpu_target | 50 % | `k8s/app/hpa.yaml` |
| alert_error_rate_pct | 1 % | `k8s/platform/prometheus-rules.yaml` (`MovieNightsHighErrorRate`) |
| alert_p95_ms | 500 ms | `k8s/platform/prometheus-rules.yaml` (`MovieNightsHighLatencyP95`) |
| backup_cron_utc | `21 3 * * *` | `k8s/db/backup-cronjob.yaml` |
| backup_retention_days | 7 | `infra/terraform/storage.tf` (S3 lifecycle on `dv-renata-akhmetshina-4265-backups`) |

## Architecture

```mermaid
flowchart LR
  user([Users]) -->|HTTP :80| eip[Elastic IP]
  dev([Developer]) -->|git push / PR| gh[GitHub Actions]

  subgraph aws[AWS us-east-1 · VPC 10.134.0.0/16]
    subgraph pub[Public subnet 10.134.1.0/24]
      eip --> server[EC2 k3s server<br/>Traefik ingress<br/>self-hosted runner]
      nat[NAT gateway]
    end
    subgraph priv[Private subnet 10.134.11.0/24]
      agent[EC2 k3s agent]
    end
    server <-->|cluster traffic| agent
    agent -->|egress| nat
  end

  subgraph k8s[k3s cluster]
    ing[Ingress] --> svc[Service] --> pods[App Deployment<br/>2–6 pods, HPA 50%]
    pods --> pg[(PostgreSQL 18<br/>StatefulSet + PVC<br/>on the private node)]
    cron[CronJob 21 3 * * *] -->|pg_dump| pg
    eso[External Secrets Operator] -->|K8s Secrets| pods
    prom[Prometheus + Alertmanager] -->|scrape| pods
    prom -->|scrape| pg
    alloy[Alloy] -->|pod logs| loki[Loki 7d]
    graf[Grafana] --> prom
    graf --> loki
  end

  server -.runs.- k8s
  ecr[(ECR<br/>SHA + semver tags)] -->|pull| pods
  sm[(Secrets Manager)] --> eso
  cron -->|upload| s3b[(S3 backups<br/>expire after 7 days)]
  pods -->|attachments| s3f[(S3 files)]
  gh -->|PR: lint, tests, gitleaks, Trivy, pip-audit, IaC, password policy| gh
  gh -->|main / tag v*| server
```

Public: only the Elastic IP of the k3s server, ports 80/443 (SSH and 6443 only
from my IP). Private: the agent node, PostgreSQL, Prometheus, Grafana, Loki.
No node and no pod has cloud keys: everything uses `LabInstanceProfile`
through IMDSv2.

## Repository layout

```
app/                    the service (template) + app/sql/postgres_roles.sql, postgres_schema.sql
infra/terraform/        VPC, subnets, NAT, security groups, 2 EC2 + k3s user data, ECR, S3, Secrets Manager
k8s/platform/           namespace, ClusterSecretStore, Traefik access logs, Grafana secret, alert rules
k8s/db/                 PostgreSQL StatefulSet, exporter, init Job (roles), backup CronJob
k8s/app/                Deployment, Service, Ingress, HPA, PDB, ConfigMap, ExternalSecrets, ServiceMonitor
k8s/helm/               values for External Secrets, kube-prometheus-stack, Loki, Alloy
monitoring/dashboards/  Grafana dashboard JSON (RED, pods, nodes, DB, logs)
ops/                    backup, restore, healthcheck, deploy, bootstrap, secrets, rotation scripts
.github/workflows/      ci (PR gates), cd (main → SHA), release (tag → prod with approval), rollback
docs/adr/               architecture decisions
```

## Deploy from zero

Prerequisites: AWS CLI with Learner Lab credentials, Terraform ≥ 1.10,
kubectl, helm, jq, the `labsuser.pem` key from Learner Lab.

```bash
ops/create-buckets.sh                             # S3 buckets (Learner Lab blocks aws_s3_bucket in Terraform)
cd infra/terraform
cp terraform.tfvars.example terraform.tfvars     # put your IP: curl -s https://checkip.amazonaws.com
terraform init && terraform apply
cd ../..
ops/init-secrets.sh                               # random values into Secrets Manager
ops/get-kubeconfig.sh "$(terraform -chdir=infra/terraform output -raw server_public_ip)"
export KUBECONFIG=~/.kube/dv-renata-akhmetshina-4265.yaml
ops/bootstrap-cluster.sh                          # ESO, Prometheus/Grafana, Loki, Alloy
```

Then register the self-hosted runner on the server (Settings → Actions →
Runners) with the label `dv-renata-akhmetshina-4265` and merge to `main`: the
`cd` workflow builds the image, pushes `<sha>` to ECR and runs
`ops/deploy.sh <sha>`. A tag `vX.Y.Z` runs `release` (approval in the `prod`
environment) and deploys the same image tagged with the semver tag.

## Roll back

One workflow run: **Actions → rollback → Run workflow → tag = `v1.1.0`** (or a
SHA). From a shell on the server:

```bash
ops/deploy.sh v1.1.0 http://127.0.0.1                                  # redeploy a previous tag
kubectl -n dv-renata-akhmetshina-4265 rollout undo deployment/dv-renata-akhmetshina-4265-app   # or undo the last rollout
```

## Operations

| Task | Command |
|---|---|
| Health check | `ops/healthcheck.sh http://<ip>` |
| Manual backup | `kubectl -n dv-renata-akhmetshina-4265 create job --from=cronjob/dv-renata-akhmetshina-4265-db-backup manual-backup-1` |
| Restore latest backup | `ops/restore.sh latest` |
| Rotate the app DB password | `ops/rotate-db-password.sh http://<ip>` |
| Demo data | `ops/seed-data.sh http://<ip>` |

### Troubleshooting: the app is down

```bash
ops/healthcheck.sh http://<ip>                                        # which check fails: healthz or readyz?
kubectl -n dv-renata-akhmetshina-4265 get pods -o wide                 # CrashLoopBackOff? Pending? which node?
kubectl -n dv-renata-akhmetshina-4265 describe pod <pod>               # events: image pull, probes, OOMKilled
kubectl -n dv-renata-akhmetshina-4265 logs deploy/dv-renata-akhmetshina-4265-app --tail=50
kubectl -n dv-renata-akhmetshina-4265 get externalsecret               # secrets synced from Secrets Manager?
kubectl get nodes; kubectl top nodes                                   # node NotReady or full?
ssh ubuntu@<ip> 'sudo journalctl -u k3s --since "10 min ago" | tail -50'
ssh ubuntu@<ip> 'sudo ss -tlnp | grep -E ":80|:443|:6443"'             # is Traefik listening?
curl -v http://<ip>/readyz                                             # 503 = DB or S3 not reachable
```

## Local development

```bash
cp .env.example .env
docker compose up --build
curl localhost:8000/readyz
make venv && make test && make lint
```

## Cost and teardown

Learner Lab, us-east-1, on-demand (AWS Pricing Calculator: `<link>`):
2 × t3.medium ≈ $60/month, NAT gateway ≈ $33/month + data, Elastic IP ≈
$3.6/month, 2 × 30 GB gp3 ≈ $5/month, ECR/S3/Secrets Manager (6 secrets) ≈
$3/month — **≈ $105/month**, ≈ $3.5/day. Teardown: `terraform destroy` (proof
in the report), then `aws s3 rb s3://dv-renata-akhmetshina-4265-{tfstate,backups,files} --force` (the buckets are created by `ops/create-buckets.sh`, see ADR 0006).

## Decisions

See [docs/adr](docs/adr/) and [docs/security-exceptions.md](docs/security-exceptions.md).
