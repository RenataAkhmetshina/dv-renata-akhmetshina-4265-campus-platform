# Accepted security exceptions

| ID | Where | Why it is accepted |
|---|---|---|
| AVD-AWS-0107 | `aws_vpc_security_group_ingress_rule.server_http/https` | Ports 80/443 of the ingress must be open to the internet; SSH and 6443 are limited to my IP. |
| AVD-AWS-0104 | `aws_vpc_security_group_egress_rule.*` | Nodes need outbound HTTPS to ECR, S3, Secrets Manager, Docker Hub and package mirrors; there are no VPC endpoints in Learner Lab budget. |
| AVD-AWS-0132 | S3 buckets | SSE-S3 (AES256) encryption is used instead of a customer-managed KMS key to save cost; buckets are private with public access blocked. |
| KSV-0109 | `k8s/app/configmap.yaml` | False positive: the key `PASSWORD_MIN_LENGTH` and the `${DB_PASSWORD}` placeholder look like secrets but contain none; the password comes from a Secret. |
| gitleaks generic-api-key | `k8s/helm/kube-prometheus-stack.yaml` (`existingSecret:`) | False positive: the value is the **name** of a Kubernetes Secret (`dv-renata-akhmetshina-4265-grafana-secrets`), not a secret. Allowlisted by a narrow regex in `.gitleaks.toml` that matches only `dv-renata-akhmetshina-4265-*-secrets` names. |
