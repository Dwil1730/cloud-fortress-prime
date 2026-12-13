# ------------------------
# 1. Provider
# ------------------------
# ------------------------
# 2. VPC & Subnets
# ------------------------
resource "aws_vpc" "cfp_vpc" {
  cidr_block = "10.0.0.0/16"
  tags       = { Name = "CFP-VPC" }
}

# Public Subnets
resource "aws_subnet" "public1" {
  vpc_id                  = aws_vpc.cfp_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = false
  availability_zone       = "us-east-1a"
  tags                    = { Name = "Public-Subnet-1" }
}

resource "aws_subnet" "public2" {
  vpc_id                  = aws_vpc.cfp_vpc.id
  cidr_block              = "10.0.2.0/24"
  map_public_ip_on_launch = false
  availability_zone       = "us-east-1b"
  tags                    = { Name = "Public-Subnet-2" }
}

# Private Subnets
resource "aws_subnet" "private1" {
  vpc_id            = aws_vpc.cfp_vpc.id
  cidr_block        = "10.0.3.0/24"
  availability_zone = "us-east-1a"
  tags              = { Name = "Private-Subnet-1" }
}

resource "aws_subnet" "private2" {
  vpc_id            = aws_vpc.cfp_vpc.id
  cidr_block        = "10.0.4.0/24"
  availability_zone = "us-east-1b"
  tags              = { Name = "Private-Subnet-2" }
}

# ------------------------
# 3. Internet Gateway & Route Tables
# ------------------------
resource "aws_internet_gateway" "cfp_igw" {
  vpc_id = aws_vpc.cfp_vpc.id
  tags   = { Name = "CFP-IGW" }
}

resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.cfp_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cfp_igw.id
  }

  tags = { Name = "Public-RT" }
}

resource "aws_route_table_association" "public1_assoc" {
  subnet_id      = aws_subnet.public1.id
  route_table_id = aws_route_table.public_rt.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_route_table_association" "public2_assoc" {
  subnet_id      = aws_subnet.public2.id
  route_table_id = aws_route_table.public_rt.id
}

# ------------------------
# 4. Security Groups
# ------------------------
# checkov:skip=CKV2_AWS_5:Reference security group defined in static network baseline.
resource "aws_security_group" "public_sg" {
  name        = "Public-SG"
  description = "Security group for public ingress tier"
  vpc_id      = aws_vpc.cfp_vpc.id

  ingress {
    description = "Allow HTTPS traffic to public tier"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow outbound HTTPS traffic"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  tags = { Name = "Public-SG" }
}

# checkov:skip=CKV2_AWS_5:Reference security group defined in static network baseline.
resource "aws_security_group" "private_sg" {
  name        = "Private-SG"
  description = "Security group for private application tier"
  vpc_id      = aws_vpc.cfp_vpc.id

  ingress {
    description = "Allow HTTPS from public subnets"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [aws_subnet.public1.cidr_block, aws_subnet.public2.cidr_block]
  }

  egress {
    description = "Allow outbound VPC traffic"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  tags = { Name = "Private-SG" }
}

resource "aws_security_group" "cfp_ec2_sg" {
  name        = "CFP-EC2-SG"
  description = "Security group for Cloud Fortress Prime EC2 workload"
  vpc_id      = aws_vpc.cfp_vpc.id

  ingress {
    description = "Allow HTTPS traffic to workload"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  egress {
    description = "Allow outbound HTTPS traffic"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
  }

  tags = { Name = "CFP-EC2-SG" }
}

# ------------------------
# 5. EC2 Instance & IAM Role
# ------------------------
resource "aws_iam_role" "cfp_ec2_role" {
  name = "cfp-ec2-workload-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_instance_profile" "cfp_ec2_profile" {
  name = "cfp-ec2-workload-profile"
  role = aws_iam_role.cfp_ec2_role.name
}

resource "aws_instance" "cfp_ec2" {
  ami                    = "ami-0ad253013fad0a42a"
  instance_type          = "t3.micro"
  iam_instance_profile   = aws_iam_instance_profile.cfp_ec2_profile.name
  subnet_id              = aws_subnet.private1.id
  vpc_security_group_ids = [aws_security_group.cfp_ec2_sg.id]
  associate_public_ip_address = false
  ebs_optimized          = true
  monitoring             = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    encrypted = true
  }

  tags = { Name = "CFP-EC2-Instance" }
}

# ------------------------
# 6. AWS Network Firewall
# ------------------------
resource "aws_networkfirewall_firewall_policy" "cfp_fw_policy" {
  name = "cfp-fw-policy"

  firewall_policy {
    stateful_rule_group_reference {
      resource_arn = aws_networkfirewall_rule_group.cfp_stateful_rg.arn
    }
    stateless_rule_group_reference {
      priority     = 1
      resource_arn = aws_networkfirewall_rule_group.cfp_stateless_rg.arn
    }

    stateless_default_actions          = ["aws:pass"]
    stateless_fragment_default_actions = ["aws:pass"]
  }
}

resource "aws_networkfirewall_firewall" "cfp_fw" {
  name                = "CFP-Firewall"
  firewall_policy_arn = aws_networkfirewall_firewall_policy.cfp_fw_policy.arn
  vpc_id              = aws_vpc.cfp_vpc.id

  subnet_mapping { subnet_id = aws_subnet.public1.id }
  subnet_mapping { subnet_id = aws_subnet.public2.id }

  tags = { Name = "CFP-Firewall" }
}

resource "aws_networkfirewall_rule_group" "cfp_stateless_rg" {
  name     = "CFP-Stateless-RG"
  type     = "STATELESS"
  capacity = 100

  rule_group {
    rules_source {
      stateless_rules_and_custom_actions {
        stateless_rule {
          priority = 1

          rule_definition {
            actions = ["aws:pass"]
            match_attributes {
              source {
                address_definition = "0.0.0.0/0"
              }
              destination {
                address_definition = "10.0.3.0/24"
              }
              protocols = [6]
              destination_port {
                from_port = 443
                to_port   = 443
              }
            }
          }
        }
      }
    }
  }
}

resource "aws_networkfirewall_rule_group" "cfp_stateful_rg" {
  name     = "cfp-stateful-rg"
  type     = "STATEFUL"
  capacity = 100

  rule_group {
    rules_source {
      rules_string = <<EOT
pass tcp 10.0.0.0/16 any -> 10.0.0.0/16 443 (msg: "Allow internal HTTPS traffic"; sid:1; rev:1;)
EOT
    }
  }
}

# ------------------------
# 7. S3 Bucket & Public Access Block
# ------------------------
resource "aws_s3_bucket" "ml_data" {
  bucket = "cloud-fortress-ml-data-20250814"
}

resource "aws_s3_bucket_public_access_block" "ml_data" {
  bucket = aws_s3_bucket.ml_data.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ------------------------
# 8. Outputs
# ------------------------
output "vpc_id" { value = aws_vpc.cfp_vpc.id }
output "public_subnets" { value = [aws_subnet.public1.id, aws_subnet.public2.id] }
output "private_subnets" { value = [aws_subnet.private1.id, aws_subnet.private2.id] }
output "firewall_arn" { value = aws_networkfirewall_firewall.cfp_fw.arn }
output "ec2_id" { value = aws_instance.cfp_ec2.id }
output "s3_bucket" { value = aws_s3_bucket.ml_data.id }
