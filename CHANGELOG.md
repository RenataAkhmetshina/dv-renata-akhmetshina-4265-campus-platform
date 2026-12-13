# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0] - 2026-12-13
### Added
- Prometheus alert rules (error rate > 1 %, p95 > 500 ms, PostgreSQL down, pod restarts), Grafana dashboard.
- Loki + Alloy logging with 7-day retention, Traefik JSON access logs with `X-Request-Id`.
- Release workflow with `prod` approval and rollback workflow.
- ADRs, cost estimate, teardown notes.

## [0.2.0] - 2026-12-12
### Added
- k8s manifests: app Deployment, Service, Ingress, HPA (50 %), PDB; PostgreSQL StatefulSet with passwordcheck (min 16).
- External Secrets Operator with AWS Secrets Manager; ECR pull secret.
- Backup CronJob `21 3 * * *` to S3, restore script.
- CD to the k3s cluster from `main` with SHA image tags.

## [0.1.0] - 2026-12-12
### Added
- Movie nights theme: `APP_NAME`, password policy without required symbol.
- Terraform: VPC 10.134.0.0/16, public/private subnets, NAT, k3s server + agent, ECR, S3, Secrets Manager placeholders.
- CI security gates: gitleaks, Trivy image and config, pip-audit, password policy.
- Ops scripts: backup, restore, healthcheck.
