# 0006. S3 buckets are created by a script, their settings by Terraform

- Status: accepted

## Context
`terraform apply` failed on `aws_s3_bucket`: after creating a bucket the AWS
provider reads its object lock configuration, and the Learner Lab service control
policy has an explicit deny on `s3:GetBucketObjectLockConfiguration` (HTTP 403).

## Decision
`ops/create-buckets.sh` creates the three buckets (`-tfstate`, `-backups`,
`-files`) idempotently with the AWS CLI. Terraform manages everything else about
them by name: public access block, SSE-S3 encryption, versioning and the 7-day
lifecycle rule on `postgres/`.

## Alternatives
- **Older AWS provider version**: may read other denied APIs, and pins us to an old provider.
- **Cloud Control (`awscc_s3_bucket`)**: reads the same configuration.

## Consequences
`terraform destroy` does not delete the buckets; teardown removes them with
`aws s3 rb --force`. On a normal AWS account the buckets would go back into Terraform.
