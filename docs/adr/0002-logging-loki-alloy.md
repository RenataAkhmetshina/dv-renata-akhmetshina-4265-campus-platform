# 0002. Logging: Grafana Loki + Grafana Alloy

- Status: accepted
- Variant: `logging_stack = loki-alloy`

## Context
The app writes one JSON line per request with a `request_id`. We need all pod
logs in one place, a query that follows one request and a retention period.

## Decision
Loki in SingleBinary mode with filesystem storage on a 5 Gi PVC and Alloy
(`loki.source.kubernetes`) that reads the logs of every pod through the
Kubernetes API and adds `namespace`, `pod`, `container`, `app`, `node` labels.
`request_id` is **not** a label (high cardinality); it is extracted at query time:
`{namespace="dv-renata-akhmetshina-4265"} | json | request_id="demo-123"`.
Traefik access logs are JSON and keep the `X-Request-Id` header, so one id is
visible in the ingress log and in the app log.
Retention: **7 days** (`retention_period: 168h`, compactor deletes old chunks):
the same as the backups, enough to debug an incident from last week, and it
keeps the disk on a small node under control.

## Alternatives
- **Fluent Bit → CloudWatch Logs**: not my variant; costs per GB ingested.
- **ELK**: too heavy for 2 × 4 GB nodes.

## Consequences
Logs live inside the cluster: if the node with the Loki PVC is lost, the logs are lost too.
