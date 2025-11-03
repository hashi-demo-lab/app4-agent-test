# ALB Module Contract

**Module**: `hashi-demos-apj/alb/aws`
**Version**: `10.1.0`
**Source**: `app.terraform.io/hashi-demos-apj/alb/aws`

## Purpose

Provisions an Application Load Balancer with integrated security groups, target groups, listeners, and optional Route53 DNS records.

## Required Inputs

| Input | Type | Description | Example Value |
|-------|------|-------------|---------------|
| `vpc_id` | string | VPC identifier where ALB will be created | `vpc-12345678` |
| `subnets` | list(string) | List of subnet IDs (minimum 2, different AZs) | `["subnet-abc", "subnet-def"]` |
| `listeners` | map(object) | Map of listener configurations | See listener config below |
| `target_groups` | map(object) | Map of target group configurations | See target group config below |

## Optional Inputs (Key)

| Input | Type | Description | Default |
|-------|------|-------------|---------|
| `name` | string | ALB name (max 32 chars) | `null` |
| `create_security_group` | bool | Create security group for ALB | `true` |
| `security_group_ingress_rules` | map(object) | Ingress rules for ALB security group | `null` |
| `security_group_egress_rules` | map(object) | Egress rules for ALB security group | `null` |
| `route53_records` | map(object) | Route53 records to create | `null` |
| `enable_deletion_protection` | bool | Prevent accidental deletion | `true` |

## Required Outputs

| Output | Type | Description | Used By |
|--------|------|-------------|---------|
| `id` / `arn` | string | ALB ARN identifier | Terraform state, monitoring |
| `dns_name` | string | ALB public DNS name | Route53 record, users |
| `zone_id` | string | ALB Route53 zone ID | Route53 alias records |
| `security_group_id` | string | ALB security group ID | EC2 security group rules |
| `target_groups` | map(object) | Created target groups | Target group attachments |

## Listener Configuration

### HTTP Listener (Port 80 - Redirect)

```hcl
listeners = {
  http = {
    port     = 80
    protocol = "HTTP"
    redirect = {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}
```

### HTTPS Listener (Port 443 - Forward)

```hcl
listeners = {
  https = {
    port            = 443
    protocol        = "HTTPS"
    certificate_arn = "<ACM_CERTIFICATE_ARN>"  # From ACM module output

    forward = {
      target_group_key = "web-server"  # References target group key
    }
  }
}
```

## Target Group Configuration

```hcl
target_groups = {
  web-server = {
    name_prefix = "web-"
    protocol    = "HTTP"
    port        = 80
    target_type = "instance"
    target_id   = "<EC2_INSTANCE_ID>"  # From EC2 module output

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
```

## Security Group Rules Configuration

### Ingress Rules (Allow HTTP and HTTPS from Internet)

```hcl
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
```

### Egress Rules (Allow Traffic to EC2)

```hcl
security_group_egress_rules = {
  to_ec2 = {
    from_port                    = 80
    to_port                      = 80
    ip_protocol                  = "tcp"
    description                  = "HTTP to EC2 instance"
    referenced_security_group_id = "<EC2_SECURITY_GROUP_ID>"  # From EC2 module output
  }
}
```

## Route53 Record Configuration (Optional)

```hcl
route53_records = {
  web4 = {
    zone_id = "Z07899313SJPPTNUG2L1E"
    name    = "web4.simon-lynch.sbx.hashidemos.io"
    type    = "A"  # Creates alias record automatically
  }
}
```

## Module Dependencies

### Requires

- VPC (data source)
- Subnets (data source - minimum 2)
- ACM Certificate ARN (from ACM module)
- EC2 Instance ID (from EC2 module for target group attachment)

### Provides

- ALB DNS name (for Route53 record)
- ALB security group ID (for EC2 security group rules)
- Target group ARN (for monitoring, autoscaling)

## Usage Example

```hcl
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
      cidr_ipv4   = "0.0.0.0/0"
    }
    https = {
      from_port   = 443
      to_port     = 443
      ip_protocol = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
    }
  }
  security_group_egress_rules = {
    to_ec2 = {
      from_port                    = 80
      to_port                      = 80
      ip_protocol                  = "tcp"
      referenced_security_group_id = module.ec2.security_group_id
    }
  }

  # Listeners
  listeners = {
    http = {
      port     = 80
      protocol = "HTTP"
      redirect = {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
    https = {
      port            = 443
      protocol        = "HTTPS"
      certificate_arn = module.acm.acm_certificate_arn
      forward = {
        target_group_key = "web-server"
      }
    }
  }

  # Target groups
  target_groups = {
    web-server = {
      name_prefix = "web-"
      protocol    = "HTTP"
      port        = 80
      target_type = "instance"
      target_id   = module.ec2.id
      health_check = {
        enabled  = true
        protocol = "HTTP"
        path     = "/"
        matcher  = "200-299"
      }
    }
  }

  # Optional: Route53 record
  route53_records = {
    web4 = {
      zone_id = "Z07899313SJPPTNUG2L1E"
      name    = "web4.simon-lynch.sbx.hashidemos.io"
      type    = "A"
    }
  }

  tags = {
    Name        = "web-server-alb"
    Environment = "dev"
    Terraform   = "true"
  }
}
```

## Validation Rules

1. **Subnet Requirements**: Minimum 2 subnets in different availability zones
2. **Certificate**: HTTPS listener requires valid ACM certificate ARN
3. **Target Group**: Must have at least one target registered
4. **Health Check**: Health check path must return 2xx status code
5. **Security Groups**: Ingress rules must allow HTTP/HTTPS from intended sources

## Error Scenarios

| Error | Cause | Resolution |
|-------|-------|------------|
| `InvalidSubnet` | Subnets in same AZ or <2 subnets | Provide subnets from different AZs |
| `CertificateNotFound` | Invalid certificate ARN | Ensure ACM certificate is created first |
| `UnhealthyTarget` | Target failing health checks | Check EC2 web server is running and responding |
| `InvalidSecurityGroups` | Referenced security group doesn't exist | Ensure EC2 module creates security group first |

## Performance Considerations

- ALB provisioning takes ~3-5 minutes
- DNS propagation for Route53 record: ~60 seconds
- Target health checks start immediately after registration
- Initial target health determination: ~1 minute

## Cost Implications

- ALB: ~$0.0225/hour + LCU charges
- Data transfer: Varies based on traffic
- Route53 queries: $0.40 per million queries
