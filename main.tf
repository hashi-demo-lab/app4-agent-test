# ==============================================================================
# Data Sources - Default VPC and Subnets
# ==============================================================================

# Lookup default VPC
data "aws_vpc" "default" {
  default = true
}

# Lookup default subnets across multiple availability zones
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# ==============================================================================
# ACM Certificate - SSL/TLS Certificate for HTTPS
# ==============================================================================

module "acm" {
  source  = "app.terraform.io/hashi-demos-apj/acm/aws"
  version = "~> 6.1.0"

  domain_name       = var.domain_name
  zone_id           = var.hosted_zone_id
  validation_method = "DNS"

  # Automated DNS validation via Route53
  create_route53_records = true
  wait_for_validation    = true

  tags = merge(
    local.common_tags,
    {
      Name = "${var.domain_name}-cert"
    }
  )
}

# ==============================================================================
# EC2 Instance - Web Server
# ==============================================================================

module "ec2" {
  source  = "app.terraform.io/hashi-demos-apj/ec2-instance/aws"
  version = "~> 6.1.0"

  name          = "web-server"
  instance_type = var.instance_type
  subnet_id     = data.aws_subnets.default.ids[0]

  # AMI selection via SSM parameter (Amazon Linux 2023)
  ami_ssm_parameter = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"

  # Web server installation user data
  user_data = local.user_data

  # Security group configuration - Allow HTTP traffic only from ALB
  create_security_group = true
  security_group_vpc_id = data.aws_vpc.default.id
  security_group_ingress_rules = {
    from_alb = {
      from_port                    = 80
      to_port                      = 80
      ip_protocol                  = "tcp"
      description                  = "HTTP from ALB"
      referenced_security_group_id = module.alb.security_group_id
    }
  }

  # IAM instance profile for Session Manager (no SSH access)
  create_iam_instance_profile = true
  iam_role_policies = {
    ssm = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  }

  tags = merge(
    local.common_tags,
    {
      Name = "web-server"
    }
  )
}

# ==============================================================================
# Application Load Balancer - HTTPS Termination and Traffic Distribution
# ==============================================================================

module "alb" {
  source  = "app.terraform.io/hashi-demos-apj/alb/aws"
  version = "~> 10.1.0"

  name    = "web-server-alb"
  vpc_id  = data.aws_vpc.default.id
  subnets = data.aws_subnets.default.ids

  # Security group configuration
  create_security_group = true
  security_group_ingress_rules = {
    http = {
      from_port   = 80
      to_port     = 80
      ip_protocol = "tcp"
      description = "HTTP from internet"
      cidr_ipv4   = "0.0.0.0/0"
    }
    https = {
      from_port   = 443
      to_port     = 443
      ip_protocol = "tcp"
      description = "HTTPS from internet"
      cidr_ipv4   = "0.0.0.0/0"
    }
  }
  security_group_egress_rules = {
    to_ec2 = {
      from_port                    = 80
      to_port                      = 80
      ip_protocol                  = "tcp"
      description                  = "HTTP to EC2 instance"
      referenced_security_group_id = module.ec2.security_group_id
    }
  }

  # Listeners configuration
  listeners = {
    # HTTP listener - Redirect to HTTPS
    http = {
      port     = 80
      protocol = "HTTP"
      redirect = {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
    # HTTPS listener - Forward to EC2 target group
    https = {
      port            = 443
      protocol        = "HTTPS"
      certificate_arn = module.acm.acm_certificate_arn
      forward = {
        target_group_key = "web-server"
      }
    }
  }

  # Target group configuration
  target_groups = {
    web-server = {
      name_prefix = "web-"
      protocol    = "HTTP"
      port        = 80
      target_type = "instance"
      target_id   = module.ec2.id
      health_check = {
        enabled             = true
        protocol            = "HTTP"
        path                = "/"
        port                = "traffic-port"
        matcher             = "200-299"
        interval            = 30
        timeout             = 5
        healthy_threshold   = 2
        unhealthy_threshold = 2
      }
    }
  }

  # Route53 DNS record for the domain
  route53_records = {
    web4 = {
      zone_id = var.hosted_zone_id
      name    = var.domain_name
      type    = "A"
    }
  }

  tags = merge(
    local.common_tags,
    {
      Name = "web-server-alb"
    }
  )
}

# ==============================================================================
# Certificate Monitoring - CloudWatch Alarm and SNS Topic
# ==============================================================================

# SNS topic for certificate expiration notifications
resource "aws_sns_topic" "certificate_expiration" {
  count = var.enable_certificate_monitoring ? 1 : 0

  name              = "certificate-expiration-${var.domain_name}"
  display_name      = "ACM Certificate Expiration Monitoring"
  kms_master_key_id = "alias/aws/sns" # Use AWS managed SNS encryption key

  tags = merge(
    local.common_tags,
    {
      Name = "certificate-expiration"
    }
  )
}

# CloudWatch alarm for certificate expiration (30-day threshold)
resource "aws_cloudwatch_metric_alarm" "certificate_expiration" {
  count = var.enable_certificate_monitoring ? 1 : 0

  alarm_name          = "acm-certificate-expiration-${var.domain_name}"
  alarm_description   = "Alert when ACM certificate ${var.domain_name} is within ${var.certificate_monitoring_threshold} days of expiration"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "DaysToExpiry"
  namespace           = "AWS/CertificateManager"
  period              = 86400 # 24 hours
  statistic           = "Minimum"
  threshold           = var.certificate_monitoring_threshold
  treat_missing_data  = "breaching"

  dimensions = {
    CertificateArn = module.acm.acm_certificate_arn
  }

  alarm_actions = [aws_sns_topic.certificate_expiration[0].arn]

  tags = merge(
    local.common_tags,
    {
      Name = "certificate-expiration-alarm"
    }
  )
}
