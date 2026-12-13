# 0004. Backups: nightly pg_dump to S3 with a lifecycle rule

- Status: accepted
- Variant: `backup_cron_utc = 21 3 * * *`, `backup_retention_days = 7`

## Context
The self-hosted PostgreSQL needs scheduled backups in object storage, automatic
expiration and a tested restore.

## Decision
A Kubernetes `CronJob` (`schedule: "21 3 * * *"`, `timeZone: Etc/UTC`) runs
`ops/backup.sh` twice: an init container (`postgres:18.1`) runs
`pg_dump --format=custom`, then a container (`amazon/aws-cli`) uploads the file to
`s3://dv-renata-akhmetshina-4265-backups/postgres/` using the instance role.
An S3 lifecycle rule (Terraform) deletes objects under `postgres/` after **7 days**.
`ops/restore.sh latest` downloads the newest dump and runs `pg_restore --clean`.

## Alternatives
- **WAL archiving / pgBackRest**: point-in-time recovery, but much more to operate.
- **EBS snapshots of the node volume**: crash-consistent only, tied to one AZ, no per-DB restore.
- **cron on the VM**: works, but a CronJob keeps the schedule in git with the rest of the manifests.

## Consequences
RPO is up to 24 hours; RTO is a few minutes for a small database.
