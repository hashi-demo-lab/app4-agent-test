# Data Model: AWS EC2 Web Server Infrastructure

**Feature**: 001-ec2-web-server
**Date**: 2025-11-03

## Overview

This document defines the infrastructure entities, their attributes, relationships, and state transitions for the AWS EC2 Web Server with SSL and DNS feature.

---

## Entity Definitions

### 1. VPC (Virtual Private Cloud)

**Type**: External Dependency (Pre-existing)

**Description**: Default AWS VPC providing network isolation and internet connectivity.

**Attributes**:
| Attribute | Type | Required | Description | Constraints |
|-----------|------|----------|-------------|-------------|
| `vpc_id` | string | Yes | VPC identifier | Format: `vpc-*`, must exist |
| `cidr_block` | string | No | IP address range | CIDR notation (e.g., `172.31.0.0/16`) |
| `enable_dns_hostnames` | boolean | Yes | DNS hostname support | Must be `true` for ALB |
| `enable_dns_support` | boolean | Yes | DNS resolution support | Must be `true` |

**Data Source**: `aws_vpc.default`

**Validation Rules**:
- VPC must exist in target region
- Must have internet gateway attached
- Must have DNS support enabled

---

### 2. Subnet

**Type**: External Dependency (Pre-existing)

**Description**: Public subnets across multiple availability zones within the default VPC.

**Attributes**:
| Attribute | Type | Required | Description | Constraints |
|-----------|------|----------|-------------|-------------|
| `subnet_id` | string | Yes | Subnet identifier | Format: `subnet-*`, must exist |
| `availability_zone` | string | Yes | Availability zone | Must be in target region |
| `cidr_block` | string | Yes | Subnet IP range | Within VPC CIDR range |
| `map_public_ip_on_launch` | boolean | No | Auto-assign public IP | Recommended `true` for public subnets |

**Data Source**: `aws_subnets.default`

**Validation Rules**:
- Minimum 2 subnets required across different AZs (ALB requirement)
- Must be public subnets (route to internet gateway)
- Must have available IP addresses

**Relationships**:
- `belongs_to`: VPC (one-to-many)
- `hosts`: EC2 Instance (one subnet per instance)
- `spans`: Application Load Balancer (ALB spans multiple subnets)

---

### 3. Application Load Balancer (ALB)

**Type**: Managed Resource (Created by module)

**Module**: `hashi-demos-apj/alb/aws` v10.1.0

**Description**: Layer 7 load balancer that terminates HTTPS connections and distributes traffic to EC2 instance.

**Attributes**:
| Attribute | Type | Required | Description | Constraints | Default |
|-----------|------|----------|-------------|-------------|---------|
| `name` | string | Yes | ALB name | Max 32 chars, alphanumeric and hyphens | `web-server-alb` |
| `load_balancer_type` | string | No | Load balancer type | Must be `application` | `application` |
| `internal` | boolean | No | Internal/public ALB | Must be `false` for internet-facing | `false` |
| `subnets` | list(string) | Yes | Subnet IDs | Minimum 2 subnets in different AZs | N/A |
| `vpc_id` | string | Yes | VPC identifier | Must match subnet VPC | N/A |
| `enable_deletion_protection` | boolean | No | Deletion protection | Recommended `false` for testing | `false` |
| `enable_http2` | boolean | No | HTTP/2 support | Recommended `true` | `true` |
| `idle_timeout` | number | No | Connection idle timeout | Seconds (1-4000) | `60` |

**Derived Attributes** (Outputs):
| Attribute | Type | Description |
|-----------|------|-------------|
| `id` | string | ALB ARN identifier |
| `arn` | string | ALB Amazon Resource Name |
| `dns_name` | string | Public DNS name (e.g., `*.elb.amazonaws.com`) |
| `zone_id` | string | Route53 zone ID for ALB (for alias records) |
| `security_group_id` | string | ALB security group ID |

**Validation Rules**:
- Name must be unique within AWS account/region
- Must span at least 2 availability zones
- Subnets must have available IP addresses
- Must have at least one listener configured

**Relationships**:
- `spans`: Multiple Subnets (many-to-many)
- `belongs_to`: VPC (many-to-one)
- `has_many`: Listeners (one-to-many)
- `has_many`: Target Groups (one-to-many)
- `protected_by`: ALB Security Group (one-to-one)
- `uses`: ACM Certificate (many-to-one)
- `resolves_to`: Route53 Record (one-to-one)

**State Transitions**:
```
[Creating] → [Provisioning] → [Active] → [Deleting] → [Deleted]
                      ↓
                [Failed]
```

---

### 4. ALB Listener

**Type**: Nested Resource (Part of ALB module)

**Description**: Defines how the ALB processes incoming connections on specific ports.

**Attributes**:
| Attribute | Type | Required | Description | Constraints |
|-----------|------|----------|-------------|-------------|
| `port` | number | Yes | Listening port | 1-65535 (80 for HTTP, 443 for HTTPS) |
| `protocol` | string | Yes | Protocol type | `HTTP`, `HTTPS` |
| `certificate_arn` | string | Conditional | ACM certificate ARN | Required if protocol is `HTTPS` |
| `ssl_policy` | string | Conditional | SSL/TLS policy | Required for HTTPS, default: `ELBSecurityPolicy-2016-08` |

**Listener Configurations**:

#### HTTP Listener (Port 80)
```hcl
{
  port     = 80
  protocol = "HTTP"
  redirect = {
    port        = "443"
    protocol    = "HTTPS"
    status_code = "HTTP_301"
  }
}
```

#### HTTPS Listener (Port 443)
```hcl
{
  port            = 443
  protocol        = "HTTPS"
  certificate_arn = module.acm.acm_certificate_arn
  forward = {
    target_group_key = "web-server"
  }
}
```

**Validation Rules**:
- Port 80 must redirect to port 443
- Port 443 must have valid ACM certificate attached
- Must have default action (forward or redirect)

**Relationships**:
- `belongs_to`: Application Load Balancer (many-to-one)
- `forwards_to`: Target Group (one-to-one)
- `uses`: ACM Certificate (many-to-one, HTTPS only)

---

### 5. Target Group

**Type**: Nested Resource (Part of ALB module)

**Description**: Defines routing targets and health check configuration for the ALB.

**Attributes**:
| Attribute | Type | Required | Description | Constraints | Default |
|-----------|------|----------|-------------|-------------|---------|
| `name_prefix` | string | No | Name prefix | Max 6 chars | `web-` |
| `protocol` | string | Yes | Target protocol | `HTTP`, `HTTPS` | `HTTP` |
| `port` | number | Yes | Target port | 1-65535 | `80` |
| `target_type` | string | Yes | Target type | `instance`, `ip`, `lambda` | `instance` |
| `vpc_id` | string | Yes | VPC identifier | Must match ALB VPC | N/A |

**Health Check Configuration**:
| Attribute | Type | Required | Description | Default |
|-----------|------|----------|-------------|---------|
| `enabled` | boolean | No | Enable health checks | `true` |
| `protocol` | string | No | Health check protocol | `HTTP` |
| `port` | string | No | Health check port | `traffic-port` |
| `path` | string | No | Health check path | `/` |
| `matcher` | string | No | Success codes | `200-299` |
| `interval` | number | No | Check interval (seconds) | `30` |
| `timeout` | number | No | Check timeout (seconds) | `5` |
| `healthy_threshold` | number | No | Healthy threshold count | `2` |
| `unhealthy_threshold` | number | No | Unhealthy threshold count | `2` |

**Derived Attributes**:
| Attribute | Type | Description |
|-----------|------|-------------|
| `arn` | string | Target group ARN |
| `id` | string | Target group identifier |

**Validation Rules**:
- Health check path must return 2xx status code
- Interval must be ≥ timeout
- Must have at least one registered target

**Relationships**:
- `belongs_to`: Application Load Balancer (many-to-one)
- `contains`: EC2 Instance attachments (many-to-many)
- `monitored_by`: Health Checks (one-to-one)

**State Transitions**:
```
[Initial] → [Healthy] ⇄ [Unhealthy]
                ↓
          [Draining] → [Unused]
```

---

### 6. EC2 Instance

**Type**: Managed Resource (Created by module)

**Module**: `hashi-demos-apj/ec2-instance/aws` v6.1.4

**Description**: Virtual machine hosting the web server application.

**Attributes**:
| Attribute | Type | Required | Description | Constraints | Default |
|-----------|------|----------|-------------|-------------|---------|
| `name` | string | Yes | Instance name tag | Alphanumeric, hyphens, underscores | `web-server` |
| `instance_type` | string | Yes | Instance size | Valid EC2 instance type | `t3.micro` |
| `ami` | string | Conditional | AMI identifier | Valid AMI ID or use `ami_ssm_parameter` | Auto-selected |
| `ami_ssm_parameter` | string | No | SSM parameter for AMI | SSM parameter path | `/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64` |
| `subnet_id` | string | Yes | Subnet placement | Valid subnet ID in target VPC | N/A |
| `vpc_security_group_ids` | list(string) | Conditional | Security group IDs | If not using module's security group creation | N/A |
| `user_data` | string | No | Initialization script | Base64-encoded or plain text | N/A |
| `monitoring` | boolean | No | Detailed monitoring | Enable CloudWatch detailed monitoring | `false` |
| `associate_public_ip_address` | boolean | No | Public IP assignment | Must be `false` (ALB provides public access) | `null` |

**IAM Instance Profile Configuration**:
| Attribute | Type | Required | Description | Default |
|-----------|------|----------|-------------|---------|
| `create_iam_instance_profile` | boolean | Yes | Create IAM instance profile | `true` |
| `iam_role_policies` | map(string) | Yes | IAM role policies | `{ ssm = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore" }` |

**Derived Attributes**:
| Attribute | Type | Description |
|-----------|------|-------------|
| `id` | string | EC2 instance ID |
| `arn` | string | Instance ARN |
| `private_ip` | string | Private IP address (VPC-internal) |
| `private_dns` | string | Private DNS name |
| `availability_zone` | string | Actual placement AZ |
| `security_group_id` | string | Created security group ID |
| `iam_instance_profile_arn` | string | Instance profile ARN |

**Validation Rules**:
- Instance must be placed in public subnet (for package downloads)
- User data must install and start web server
- IAM instance profile must have SSM permissions
- No public IP association (traffic via ALB only)

**Relationships**:
- `belongs_to`: Subnet (many-to-one)
- `belongs_to`: VPC (many-to-one)
- `protected_by`: EC2 Security Group (one-to-one)
- `assumes`: IAM Instance Profile (one-to-one)
- `member_of`: Target Group (many-to-many)
- `serves_traffic_from`: Application Load Balancer (many-to-one)

**State Transitions**:
```
[Pending] → [Running] ⇄ [Stopping] → [Stopped]
                ↓
          [Shutting Down] → [Terminated]
```

---

### 7. ACM Certificate

**Type**: Managed Resource (Created by module)

**Module**: `hashi-demos-apj/acm/aws` v6.1.1

**Description**: SSL/TLS certificate for HTTPS connections to the domain.

**Attributes**:
| Attribute | Type | Required | Description | Constraints |
|-----------|------|----------|-------------|-------------|
| `domain_name` | string | Yes | Primary domain | Fully qualified domain name | `web4.simon-lynch.sbx.hashidemos.io` |
| `subject_alternative_names` | list(string) | No | Additional domains | SANs for certificate | `[]` |
| `validation_method` | string | Yes | Validation method | `DNS` or `EMAIL` | `DNS` |
| `zone_id` | string | Conditional | Route53 zone ID | Required for DNS validation | `Z07899313SJPPTNUG2L1E` |
| `create_route53_records` | boolean | No | Auto-create validation records | Recommended `true` | `true` |
| `wait_for_validation` | boolean | No | Wait for validation | Recommended `true` | `true` |

**Derived Attributes**:
| Attribute | Type | Description |
|-----------|------|-------------|
| `acm_certificate_arn` | string | Certificate ARN (used by ALB listener) |
| `acm_certificate_status` | string | Validation status (`ISSUED`, `PENDING_VALIDATION`, `FAILED`) |
| `acm_certificate_domain_validation_options` | list(object) | DNS validation record details |

**Validation Rules**:
- Domain name must match Route53 hosted zone
- Validation records must be created in Route53 zone
- Certificate must reach `ISSUED` status before ALB creation

**Relationships**:
- `validated_by`: Route53 Records (one-to-many, validation records)
- `used_by`: ALB Listeners (one-to-many)
- `monitored_by`: CloudWatch Alarm (one-to-one)

**State Transitions**:
```
[Pending Validation] → [Issued] → [Expired/Renewed]
         ↓
   [Validation Failed]
```

**Lifecycle**:
- ACM automatically renews certificates 60 days before expiration
- Renewal requires domain validation records to be present
- Certificates valid for 13 months from issue date

---

### 8. Route53 Hosted Zone

**Type**: External Dependency (Pre-existing)

**Description**: Existing DNS hosted zone for the domain.

**Attributes**:
| Attribute | Type | Required | Description | Constraints |
|-----------|------|----------|-------------|-------------|
| `zone_id` | string | Yes | Hosted zone ID | Format: `Z*` | `Z07899313SJPPTNUG2L1E` |
| `name` | string | Yes | Domain name | Fully qualified domain name | `simon-lynch.sbx.hashidemos.io` |
| `private_zone` | boolean | Yes | Public/private zone | Must be `false` (public zone) | `false` |

**Data Source**: Looked up by name or provided zone ID

**Validation Rules**:
- Zone must be public (not private VPC zone)
- Zone must be authoritative for the domain
- NS records must be correctly delegated

**Relationships**:
- `contains`: Route53 Records (one-to-many)
- `validates`: ACM Certificates (one-to-many, via validation records)

---

### 9. Route53 Record

**Type**: Managed Resource (Created by ALB module or Route53 module)

**Description**: DNS A/ALIAS record mapping domain to ALB.

**Attributes**:
| Attribute | Type | Required | Description | Constraints |
|-----------|------|----------|-------------|-------------|
| `zone_id` | string | Yes | Hosted zone ID | Must match existing zone | `Z07899313SJPPTNUG2L1E` |
| `name` | string | Yes | Record name | Subdomain or full domain | `web4` or `web4.simon-lynch.sbx.hashidemos.io` |
| `type` | string | Yes | Record type | `A` for IPv4 alias | `A` |
| `alias` | object | Yes | Alias configuration | See alias object schema below | N/A |

**Alias Object Schema**:
| Attribute | Type | Required | Description |
|-----------|------|----------|-------------|
| `name` | string | Yes | Target DNS name (ALB DNS) |
| `zone_id` | string | Yes | Target zone ID (ALB zone ID) |
| `evaluate_target_health` | boolean | No | Health check evaluation | `true` |

**Derived Attributes**:
| Attribute | Type | Description |
|-----------|------|-------------|
| `fqdn` | string | Fully qualified domain name | `web4.simon-lynch.sbx.hashidemos.io` |

**Validation Rules**:
- Record name must not conflict with existing records
- Alias target must be valid ALB DNS name
- Zone ID must match ALB's Route53 zone ID

**Relationships**:
- `belongs_to`: Hosted Zone (many-to-one)
- `points_to`: Application Load Balancer (one-to-one)

---

### 10. Security Group (ALB)

**Type**: Managed Resource (Created by ALB module)

**Description**: Virtual firewall controlling inbound/outbound traffic to ALB.

**Attributes**:
| Attribute | Type | Required | Description | Constraints |
|-----------|------|----------|-------------|-------------|
| `name` | string | Yes | Security group name | Alphanumeric, hyphens | `alb-security-group` |
| `description` | string | No | Security group description | N/A | `Security group for ALB` |
| `vpc_id` | string | Yes | VPC identifier | Must match ALB VPC | N/A |

**Ingress Rules**:
| Rule Name | Protocol | From Port | To Port | Source | Description |
|-----------|----------|-----------|---------|--------|-------------|
| `http` | TCP | 80 | 80 | `0.0.0.0/0` | HTTP from internet |
| `https` | TCP | 443 | 443 | `0.0.0.0/0` | HTTPS from internet |

**Egress Rules**:
| Rule Name | Protocol | From Port | To Port | Destination | Description |
|-----------|----------|-----------|---------|-------------|-------------|
| `to_ec2` | TCP | 80 | 80 | EC2 security group | HTTP to EC2 instance |

**Validation Rules**:
- Must allow inbound HTTP (80) and HTTPS (443) from internet
- Must allow outbound HTTP (80) to EC2 security group
- Must be associated with ALB

**Relationships**:
- `protects`: Application Load Balancer (one-to-one)
- `allows_traffic_to`: EC2 Security Group (one-to-one)
- `belongs_to`: VPC (many-to-one)

---

### 11. Security Group (EC2)

**Type**: Managed Resource (Created by EC2 module)

**Description**: Virtual firewall controlling inbound/outbound traffic to EC2 instance.

**Attributes**:
| Attribute | Type | Required | Description | Constraints |
|-----------|------|----------|-------------|-------------|
| `name` | string | Yes | Security group name | Alphanumeric, hyphens | `ec2-security-group` |
| `description` | string | No | Security group description | N/A | `Security group for EC2 web server` |
| `vpc_id` | string | Yes | VPC identifier | Must match instance VPC | N/A |

**Ingress Rules**:
| Rule Name | Protocol | From Port | To Port | Source | Description |
|-----------|----------|-----------|---------|--------|-------------|
| `from_alb` | TCP | 80 | 80 | ALB security group | HTTP from ALB only |

**Egress Rules**:
| Rule Name | Protocol | From Port | To Port | Destination | Description |
|-----------|----------|-----------|---------|-------------|-------------|
| `all_outbound` | All | 0 | 65535 | `0.0.0.0/0` | All outbound traffic (for package installation) |

**Validation Rules**:
- Must allow inbound HTTP (80) from ALB security group ONLY
- Must NOT allow inbound SSH (port 22)
- Must allow outbound internet access for package installation

**Relationships**:
- `protects`: EC2 Instance (one-to-one)
- `receives_traffic_from`: ALB Security Group (one-to-one)
- `belongs_to`: VPC (many-to-one)

---

### 12. IAM Instance Profile

**Type**: Managed Resource (Created by EC2 module)

**Description**: IAM role attached to EC2 instance for AWS Systems Manager access.

**Attributes**:
| Attribute | Type | Required | Description | Constraints |
|-----------|------|----------|-------------|-------------|
| `name` | string | Yes | Instance profile name | Alphanumeric, hyphens | `ec2-ssm-instance-profile` |
| `role` | string | Yes | IAM role name | Must have SSM policy attached | N/A |

**IAM Role Policies**:
| Policy Name | Policy ARN | Purpose |
|-------------|------------|---------|
| `AmazonSSMManagedInstanceCore` | `arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore` | Session Manager access |

**Derived Attributes**:
| Attribute | Type | Description |
|-----------|------|-------------|
| `arn` | string | Instance profile ARN |
| `id` | string | Instance profile ID |

**Validation Rules**:
- Must have SSM managed policy attached
- Must be assumable by EC2 service principal

**Relationships**:
- `assumed_by`: EC2 Instance (one-to-one)
- `grants_access_to`: AWS Systems Manager (many-to-one)

---

### 13. CloudWatch Alarm (Certificate Expiration)

**Type**: Managed Resource (Optional)

**Description**: Monitors ACM certificate expiration and triggers alerts.

**Attributes**:
| Attribute | Type | Required | Description | Constraints | Default |
|-----------|------|----------|-------------|-------------|---------|
| `alarm_name` | string | Yes | Alarm name | Alphanumeric, hyphens | `acm-certificate-expiration` |
| `comparison_operator` | string | Yes | Comparison operator | `LessThanThreshold` | N/A |
| `evaluation_periods` | number | Yes | Evaluation periods | ≥ 1 | `1` |
| `metric_name` | string | Yes | Metric name | `DaysToExpiry` | N/A |
| `namespace` | string | Yes | Metric namespace | `AWS/CertificateManager` | N/A |
| `period` | number | Yes | Period (seconds) | ≥ 60 | `86400` (1 day) |
| `statistic` | string | Yes | Statistic type | `Minimum` | N/A |
| `threshold` | number | Yes | Alarm threshold | Days before expiration | `30` |
| `alarm_actions` | list(string) | No | SNS topic ARNs | Valid SNS topic ARN | N/A |

**Dimensions**:
| Name | Value |
|------|-------|
| `CertificateArn` | ACM certificate ARN |

**Derived Attributes**:
| Attribute | Type | Description |
|-----------|------|-------------|
| `arn` | string | CloudWatch alarm ARN |
| `id` | string | Alarm identifier |

**Validation Rules**:
- Threshold should be ≥ 30 days for adequate renewal time
- Must monitor the correct certificate ARN

**Relationships**:
- `monitors`: ACM Certificate (many-to-one)
- `notifies`: SNS Topic (many-to-one, optional)

**State Transitions**:
```
[Insufficient Data] ⇄ [OK] ⇄ [ALARM]
```

---

### 14. SNS Topic (Certificate Expiration Monitoring)

**Type**: Managed Resource (Optional)

**Description**: SNS topic for certificate expiration monitoring infrastructure (no subscribers).

**Attributes**:
| Attribute | Type | Required | Description | Constraints |
|-----------|------|----------|-------------|-------------|
| `name` | string | Yes | Topic name | Alphanumeric, hyphens, underscores | `acm-certificate-expiration-topic` |
| `display_name` | string | No | Display name | Human-readable name | N/A |

**Derived Attributes**:
| Attribute | Type | Description |
|-----------|------|-------------|
| `arn` | string | SNS topic ARN |
| `id` | string | Topic identifier |

**Validation Rules**:
- No subscriptions required (monitoring infrastructure only)

**Relationships**:
- `receives_from`: CloudWatch Alarm (one-to-many)

---

## Entity Relationship Diagram

```
┌─────────────────┐
│      VPC        │
│   (Default)     │
└────────┬────────┘
         │ contains
         ↓
┌─────────────────┐
│    Subnets      │
│  (Multiple AZs) │
└────┬────────┬───┘
     │        │
     │        └──────────────────┐
     │                           │
     ↓                           ↓
┌────────────────────┐   ┌──────────────┐
│       ALB          │   │ EC2 Instance │
│ (Load Balancer)    │   │ (Web Server) │
└─────┬──────┬───────┘   └──────┬───────┘
      │      │                   │
      │      │                   │ protected by
      │      │                   ↓
      │      │            ┌────────────────┐
      │      │            │ EC2 Security   │
      │      │            │     Group      │
      │      │            └────────────────┘
      │      │                   ↑
      │      │                   │ receives from
      │      │                   │
      │      │ protected by      │
      │      ↓                   │
      │  ┌────────────────┐     │
      │  │ ALB Security   │─────┘
      │  │     Group      │
      │  └────────────────┘
      │
      │ uses
      ↓
┌──────────────────┐
│ ACM Certificate  │
└─────┬────────────┘
      │ validated by
      ↓
┌──────────────────┐       ┌──────────────────┐
│ Route53 Zone     │───────│  Route53 Record  │
│   (Existing)     │ contains   (web4.*)     │
└──────────────────┘       └────────┬─────────┘
                                    │ points to
                                    │
                                    └──────→ ALB
```

---

## Data Flow

### 1. HTTPS Request Flow

```
User Browser
    │
    │ HTTPS (443)
    ↓
web4.simon-lynch.sbx.hashidemos.io (Route53)
    │
    │ DNS Resolution
    ↓
Application Load Balancer (ALB)
    │
    │ SSL/TLS Termination (ACM Certificate)
    │ Decrypts HTTPS → HTTP
    ↓
Target Group
    │
    │ Health Check: OK
    │ HTTP (80)
    ↓
EC2 Instance (Web Server)
    │
    │ Nginx/Apache processes request
    ↓
HTTP Response (200 OK)
    │
    │ HTML content
    ↓
ALB
    │
    │ Encrypts HTTP → HTTPS
    ↓
User Browser
```

### 2. HTTP to HTTPS Redirect Flow

```
User Browser
    │
    │ HTTP (80)
    ↓
web4.simon-lynch.sbx.hashidemos.io (Route53)
    │
    │ DNS Resolution
    ↓
Application Load Balancer (ALB)
    │
    │ HTTP Listener Rule
    │ Redirect: 301 Permanent
    ↓
HTTPS://web4.simon-lynch.sbx.hashidemos.io
    │
    │ Browser follows redirect
    ↓
(Continues with HTTPS flow above)
```

### 3. Health Check Flow

```
ALB Target Group
    │
    │ Every 30s
    │ GET / HTTP/1.1
    ↓
EC2 Instance (Web Server)
    │
    │ Nginx/Apache responds
    ↓
HTTP 200 OK
    │
    │ Response time < 5s
    ↓
Target Health: HEALTHY
```

### 4. ACM Certificate Validation Flow

```
ACM Certificate Request
    │
    │ Domain: web4.simon-lynch.sbx.hashidemos.io
    │ Validation: DNS
    ↓
ACM Module creates validation records
    │
    │ CNAME record with validation token
    ↓
Route53 Hosted Zone
    │
    │ ACM checks for validation record
    ↓
Validation Success
    │
    │ Certificate Status: ISSUED
    ↓
Certificate ARN available for ALB
```

---

## State Management

### Terraform State Structure

```
terraform.tfstate
├── module.vpc_data (data source)
├── module.subnets_data (data source)
├── module.acm
│   ├── aws_acm_certificate.this
│   ├── aws_route53_record.validation
│   └── aws_acm_certificate_validation.this
├── module.ec2
│   ├── aws_instance.this
│   ├── aws_security_group.this
│   ├── aws_iam_role.this
│   ├── aws_iam_instance_profile.this
│   └── aws_iam_role_policy_attachment.ssm
├── module.alb
│   ├── aws_lb.this
│   ├── aws_security_group.this
│   ├── aws_lb_listener.http
│   ├── aws_lb_listener.https
│   ├── aws_lb_target_group.this
│   ├── aws_lb_target_group_attachment.this
│   └── aws_route53_record.this (optional)
├── module.cloudwatch_alarm (optional)
│   └── aws_cloudwatch_metric_alarm.certificate_expiration
└── module.sns_topic (optional)
    └── aws_sns_topic.certificate_expiration
```

---

## Constraints and Dependencies

### Creation Order (Dependency Graph)

```
1. VPC (data source lookup)
2. Subnets (data source lookup)
3. ACM Certificate (independent, can start immediately)
4. EC2 Instance (depends on subnet, requires web server user data)
5. ALB (depends on ACM certificate ARN, EC2 instance ID, subnets)
6. Route53 Record (depends on ALB DNS name)
7. CloudWatch Alarm (depends on ACM certificate ARN)
8. SNS Topic (independent, can start immediately)
```

### Resource Dependencies

| Resource | Depends On | Reason |
|----------|------------|--------|
| EC2 Instance | Subnet | Instance placement |
| EC2 Security Group | VPC | Security group must belong to VPC |
| ALB | Subnets (≥2), VPC | ALB must span multiple AZs |
| ALB Security Group | VPC | Security group must belong to VPC |
| Target Group | VPC | Target group must belong to VPC |
| Target Group Attachment | EC2 Instance, Target Group | Must attach running instance to target group |
| HTTPS Listener | ACM Certificate | Must have valid certificate ARN |
| Route53 Record | ALB | Must have ALB DNS name |
| ACM Validation | Route53 Zone | Must create validation records in zone |
| CloudWatch Alarm | ACM Certificate | Must monitor specific certificate |

---

## Validation Rules Summary

### Infrastructure-Wide Validations

1. **Region Consistency**: All resources must be in the same AWS region (us-east-1)
2. **VPC Consistency**: All resources must belong to the same VPC
3. **Naming Consistency**: Resource names must follow organizational naming conventions
4. **Tagging Requirements**: All resources must have required tags (Environment, Project)

### Security Validations

1. **No Public EC2 Access**: EC2 instance must not have public IP
2. **No SSH Port**: EC2 security group must not allow port 22 inbound
3. **ALB HTTPS Only**: Production traffic must use HTTPS
4. **Certificate Validation**: ACM certificate must be validated before ALB creation
5. **IAM Least Privilege**: IAM instance profile must have only SSM permissions

### High Availability Validations

1. **Multi-AZ ALB**: ALB must span at least 2 availability zones
2. **Health Checks**: Target group must have health checks enabled
3. **Target Health**: At least one healthy target required for ALB to serve traffic

---

## Testing Validation Criteria

### Entity State Validation

| Entity | Expected State | Validation Method |
|--------|---------------|-------------------|
| ACM Certificate | `ISSUED` | AWS Console or `aws acm describe-certificate` |
| EC2 Instance | `running` | AWS Console or `aws ec2 describe-instances` |
| ALB | `active` | AWS Console or `aws elbv2 describe-load-balancers` |
| Target Group | `healthy` (≥1 target) | AWS Console or `aws elbv2 describe-target-health` |
| Route53 Record | Resolves to ALB | `dig` or `nslookup` command |

### Functional Validation

1. **HTTPS Access**: `curl -I https://web4.simon-lynch.sbx.hashidemos.io` returns 200
2. **HTTP Redirect**: `curl -I http://web4.simon-lynch.sbx.hashidemos.io` returns 301 → HTTPS
3. **Certificate Valid**: Browser shows no certificate warnings
4. **Session Manager**: `aws ssm start-session --target <instance-id>` connects successfully
5. **No Direct EC2 Access**: Direct connection to EC2 private IP fails from internet

---

## Change Management

### Adding New Entities

When adding new infrastructure entities:
1. Define entity attributes and validation rules
2. Document relationships with existing entities
3. Update entity relationship diagram
4. Add to dependency graph
5. Update state management section

### Modifying Existing Entities

When modifying entity attributes:
1. Check for breaking changes to dependent entities
2. Update validation rules if constraints change
3. Document migration path for existing resources
4. Update contract definitions

---

## References

- [AWS VPC Documentation](https://docs.aws.amazon.com/vpc/)
- [AWS ALB Documentation](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/)
- [AWS EC2 Documentation](https://docs.aws.amazon.com/ec2/)
- [AWS ACM Documentation](https://docs.aws.amazon.com/acm/)
- [AWS Route53 Documentation](https://docs.aws.amazon.com/route53/)
- [AWS Systems Manager Documentation](https://docs.aws.amazon.com/systems-manager/)
