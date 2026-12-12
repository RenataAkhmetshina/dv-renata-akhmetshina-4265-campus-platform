data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "random_password" "k3s_token" {
  length  = 48
  special = false
}

resource "aws_eip" "server" {
  domain = "vpc"
  tags   = { Name = "${var.prefix}-server-eip" }
}

locals {
  server_private_ip = cidrhost(var.public_subnet_cidr, 10)
  agent_private_ip  = cidrhost(var.private_subnet_cidr, 10)
}

resource "aws_instance" "server" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  private_ip             = local.server_private_ip
  vpc_security_group_ids = [aws_security_group.server.id]
  key_name               = var.key_name
  iam_instance_profile   = var.instance_profile_name

  user_data = templatefile("${path.module}/templates/server.sh.tftpl", {
    prefix      = var.prefix
    k3s_token   = random_password.k3s_token.result
    k3s_channel = var.k3s_channel
    public_ip   = aws_eip.server.public_ip
  })
  user_data_replace_on_change = true

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
    encrypted   = true
  }
  
  tags = { Name = "${var.prefix}-k3s-server" }

  
  lifecycle {
    ignore_changes = [ami]
  }
}

resource "aws_eip_association" "server" {
  instance_id   = aws_instance.server.id
  allocation_id = aws_eip.server.id
}

resource "aws_instance" "agent" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.private.id
  private_ip             = local.agent_private_ip
  vpc_security_group_ids = [aws_security_group.agent.id]
  key_name               = var.key_name
  iam_instance_profile   = var.instance_profile_name

  user_data = templatefile("${path.module}/templates/agent.sh.tftpl", {
    prefix      = var.prefix
    k3s_token   = random_password.k3s_token.result
    k3s_channel = var.k3s_channel
    server_ip   = local.server_private_ip
  })
  user_data_replace_on_change = true

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
    encrypted   = true
  }

  tags = { Name = "${var.prefix}-k3s-agent" }

  
  lifecycle {
    ignore_changes = [ami]
  }

  depends_on = [aws_nat_gateway.main, aws_route_table_association.private]
}
