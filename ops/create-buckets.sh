#!/usr/bin/env bash
set -euo pipefail

PREFIX=${PREFIX:-dv-renata-akhmetshina-4265}
REGION=${AWS_REGION:-us-east-1}
BUCKETS=("$PREFIX-tfstate" "$PREFIX-backups" "$PREFIX-files")

usage() {
  echo "usage: $0" >&2
  echo "  creates the S3 buckets ${BUCKETS[*]} if they do not exist" >&2
  echo "  (Learner Lab denies s3:GetBucketObjectLockConfiguration, so Terraform cannot manage aws_s3_bucket;" >&2
  echo "   Terraform manages encryption, versioning, public access block and lifecycle of these buckets)" >&2
  exit 64
}

[[ $# -eq 0 ]] || usage
command -v aws >/dev/null || { echo "error: aws not found" >&2; exit 2; }

for bucket in "${BUCKETS[@]}"; do
  if aws s3api head-bucket --bucket "$bucket" 2>/dev/null; then
    echo "exists  s3://$bucket"
  else
    aws s3api create-bucket --bucket "$bucket" --region "$REGION" >/dev/null
    echo "created s3://$bucket"
  fi
done
aws s3api put-bucket-versioning --bucket "$PREFIX-tfstate" --versioning-configuration Status=Enabled
aws s3api put-public-access-block --bucket "$PREFIX-tfstate" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
