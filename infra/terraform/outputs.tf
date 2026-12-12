output "vpc_id" {
  description = "VPC with the variant CIDR"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "VPC CIDR (variant)"
  value       = aws_vpc.main.cidr_block
}

output "subnets" {
  description = "Public and private subnet CIDRs"
  value = {
    public  = aws_subnet.public.cidr_block
    private = aws_subnet.private.cidr_block
  }
}

output "server_public_ip" {
  description = "Elastic IP of the k3s server: app URL and SSH"
  value       = aws_eip.server.public_ip
}

output "server_private_ip" {
  description = "Private IP of the k3s server"
  value       = aws_instance.server.private_ip
}

output "agent_private_ip" {
  description = "Private IP of the k3s agent (no public IP)"
  value       = aws_instance.agent.private_ip
}

output "app_url" {
  description = "Public URL of the app"
  value       = "http://${aws_eip.server.public_ip}/"
}

output "ecr_repository_url" {
  description = "ECR repository for the app image"
  value       = aws_ecr_repository.app.repository_url
}

output "backup_bucket" {
  description = "S3 bucket for PostgreSQL backups"
  value       = aws_s3_bucket.backups.bucket
}

output "files_bucket" {
  description = "S3 bucket for attachments"
  value       = aws_s3_bucket.files.bucket
}

output "secret_names" {
  description = "Secrets Manager placeholders"
  value       = [for s in aws_secretsmanager_secret.this : s.name]
}

output "ssh_server" {
  description = "SSH to the server"
  value       = "ssh -i ~/.ssh/labsuser.pem ubuntu@${aws_eip.server.public_ip}"
}

output "ssh_agent" {
  description = "SSH to the agent through the server"
  value       = "ssh -i ~/.ssh/labsuser.pem -J ubuntu@${aws_eip.server.public_ip} ubuntu@${aws_instance.agent.private_ip}"
}
