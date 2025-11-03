# EC2 Instance Module Contract

**Module**: `hashi-demos-apj/ec2-instance/aws`
**Version**: `6.1.4`
**Source**: `app.terraform.io/hashi-demos-apj/ec2-instance/aws`

## Purpose

Provisions an EC2 instance with integrated security group and IAM instance profile for Systems Manager Session Manager access.

## Required Inputs

| Input | Type | Description | Example Value |
|-------|------|-------------|---------------|
| `instance_type` | string | EC2 instance type | `t3.micro` |
| `subnet_id` | string | Subnet ID for instance placement | `subnet-abc123` |

## Key Optional Inputs

| Input | Type | Description | Default |
|-------|------|-------------|---------|
| `name` | string | Instance name tag | `""` |
| `ami_ssm_parameter` | string | SSM parameter for AMI ID | `/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64` |
| `user_data` | string | Initialization script | `null` |
| `create_security_group` | bool | Create security group | `true` |
| `security_group_vpc_id` | string | VPC ID for security group | `null` |
| `security_group_ingress_rules` | map(object) | Ingress rules | `null` |
| `create_iam_instance_profile` | bool | Create IAM instance profile | `false` |
| `iam_role_policies` | map(string) | IAM role policies to attach | `{}` |

## Required Outputs

| Output | Type | Description | Used By |
|--------|------|-------------|---------|
| `id` | string | EC2 instance ID | ALB target group attachment |
| `private_ip` | string | Private IP address | Monitoring, documentation |
| `security_group_id` | string | Security group ID | ALB security group egress rules |

## Usage Example

```hcl
module "ec2" {
  source  = "app.terraform.io/hashi-demos-apj/ec2-instance/aws"
  version = "~> 6.1.0"

  name          = "web-server"
  instance_type = "t3.micro"
  subnet_id     = data.aws_subnets.default.ids[0]

  # AMI selection via SSM parameter
  ami_ssm_parameter = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"

  # Web server installation user data
  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y nginx
    systemctl start nginx
    systemctl enable nginx
  EOF

  # Security group configuration
  create_security_group  = true
  security_group_vpc_id  = data.aws_vpc.default.id
  security_group_ingress_rules = {
    from_alb = {
      from_port                    = 80
      to_port                      = 80
      ip_protocol                  = "tcp"
      description                  = "HTTP from ALB"
      referenced_security_group_id = module.alb.security_group_id
    }
  }

  # IAM instance profile for Session Manager
  create_iam_instance_profile = true
  iam_role_policies = {
    ssm = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  }

  tags = {
    Name        = "web-server"
    Environment = "dev"
  }
}
```

## Module Dependencies

### Requires
- Subnet (data source)
- VPC (for security group creation)
- ALB security group ID (for ingress rules)

### Provides
- Instance ID (for ALB target group)
- Security group ID (for ALB egress rules)
- Private IP (for monitoring)

## Validation Rules

1. **Instance Type**: Must be valid EC2 instance type in region
2. **Subnet**: Must exist in target VPC
3. **User Data**: Must be valid bash script
4. **IAM Policies**: Policy ARNs must be valid and attachable
5. **Security Group**: Ingress from ALB security group only (no SSH port 22)
