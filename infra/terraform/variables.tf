variable "region" {
  description = "AWS region (Learner Lab works only in us-east-1)"
  type        = string
  default     = "us-east-1"
}

variable "prefix" {
  description = "Variant resource_prefix: the start of every resource name"
  type        = string
  default     = "dv-renata-akhmetshina-4265"
}

variable "vpc_cidr" {
  description = "Variant vpc_cidr"
  type        = string
  default     = "10.134.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Public subnet: k3s server, ingress, NAT gateway"
  type        = string
  default     = "10.134.1.0/24"
}

variable "private_subnet_cidr" {
  description = "Private subnet: k3s agent with the PostgreSQL StatefulSet"
  type        = string
  default     = "10.134.11.0/24"
}

variable "availability_zone" {
  description = "AZ for both subnets"
  type        = string
  default     = "us-east-1a"
}

variable "my_ip_cidr" {
  description = "Your public IP as /32: the only source allowed for SSH and the Kubernetes API"
  type        = string
}

variable "instance_type" {
  description = "EC2 type for both k3s nodes"
  type        = string
  default     = "t3.medium"
}

variable "key_name" {
  description = "Existing EC2 key pair (Learner Lab: vockey)"
  type        = string
  default     = "vockey"
}

variable "instance_profile_name" {
  description = "Existing instance profile (Learner Lab: LabInstanceProfile)"
  type        = string
  default     = "LabInstanceProfile"
}

variable "k3s_channel" {
  description = "k3s release channel"
  type        = string
  default     = "stable"
}

variable "backup_retention_days" {
  description = "Variant backup_retention_days: lifecycle expiration on the backup bucket"
  type        = number
  default     = 7
}

variable "secret_names" {
  description = "Secret Manager placeholders; values are set outside Terraform (ops/init-secrets.sh)"
  type        = list(string)
  default = [
    "app/secret-key",
    "db/postgres-password",
    "db/admin-password",
    "db/app-rw-password",
    "db/app-ro-password",
    "grafana/admin-password",
  ]
}
