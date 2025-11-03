# Research: AWS EC2 Web Server with SSL and DNS

**Feature**: 001-ec2-web-server
**Date**: 2025-11-03
**Organization**: hashi-demos-apj
**Project**: prj-L3wMGgv1MTDuLBW4

## Executive Summary

All required infrastructure components are available in the HCP Terraform private registry. The architecture will use Application Load Balancer for HTTPS termination, EC2 instance for compute, ACM for SSL certificate management, and Route53 for DNS resolution. All modules are well-maintained, follow organizational standards, and support the required features.

---

## Module Research

### 1. Application Load Balancer (ALB)

**Decision**: Use `hashi-demos-apj/alb/aws` module (version 10.1.0)

**Module Source**: `app.terraform.io/hashi-demos-apj/alb/aws`

**Rationale**:
- Comprehensive ALB support with integrated security group creation
- Built-in support for HTTPS listeners with ACM certificate attachment
- Native HTTP-to-HTTPS redirect capability
- Integrated target group and health check configuration
- Route53 DNS record creation support (can create records directly)
- Supports ALB across multiple availability zones (high availability)

**Key Capabilities for Our Requirements**:
- ✅ ALB deployment across multiple AZs (`subnets` parameter)
- ✅ HTTPS listener with ACM certificate (`listeners.certificate_arn`)
- ✅ HTTP to HTTPS redirect (`listeners.redirect` configuration)
- ✅ Security group creation with ingress rules (`create_security_group`, `security_group_ingress_rules`)
- ✅ Target group with health checks (`target_groups` with `health_check` object)
- ✅ Route53 record creation (`route53_records` parameter)
- ✅ Outputs: ALB DNS name, ARN, security group ID, target groups

**Critical Inputs Required**:
- `vpc_id`: VPC where ALB will be created (default VPC)
- `subnets`: List of subnet IDs across multiple AZs
- `listeners`: Map of listener configurations (HTTP port 80 redirect, HTTPS port 443)
- `target_groups`: Map of target group configurations (EC2 instance attachment)
- `security_group_ingress_rules`: Allow HTTP (80) and HTTPS (443) from internet
- `security_group_egress_rules`: Allow traffic to EC2 instance

**Alternatives Considered**:
- Raw `aws_lb` resource: Rejected because module provides integrated security group, target group, and health check management
- Public registry `terraform-aws-modules/alb/aws`: Not permitted per constitution (must use private registry)

**Version Constraint**: `~> 10.1.0` (allows patch updates while preventing breaking changes)

---

### 2. EC2 Instance

**Decision**: Use `hashi-demos-apj/ec2-instance/aws` module (version 6.1.4)

**Module Source**: `app.terraform.io/hashi-demos-apj/ec2-instance/aws`

**Rationale**:
- Comprehensive EC2 instance provisioning with IAM instance profile support
- Integrated security group creation and management
- Built-in support for Systems Manager Session Manager via IAM roles
- User data script support for web server installation
- Automated AMI selection via SSM parameter

**Key Capabilities for Our Requirements**:
- ✅ EC2 instance creation with configurable instance type (`instance_type`)
- ✅ Security group creation (`create_security_group`, `security_group_ingress_rules`)
- ✅ IAM instance profile for Session Manager (`create_iam_instance_profile`, `iam_role_policies`)
- ✅ User data for web server installation (`user_data` parameter)
- ✅ Automated AMI selection (`ami_ssm_parameter` defaulting to Amazon Linux 2023)
- ✅ Subnet placement (`subnet_id`)
- ✅ Outputs: Instance ID, private IP, security group ID

**Critical Inputs Required**:
- `vpc_id` or `security_group_vpc_id`: VPC where security group will be created (default VPC)
- `subnet_id`: Subnet ID for instance placement (public subnet in default VPC)
- `instance_type`: Instance size (t3.micro per requirements)
- `create_iam_instance_profile`: Enable IAM instance profile creation (`true`)
- `iam_role_policies`: Attach SSM managed policies for Session Manager
- `user_data`: Script to install and configure web server (Apache or Nginx)
- `security_group_ingress_rules`: Allow traffic only from ALB security group
- `security_group_egress_rules`: Allow outbound internet for package installation

**Session Manager Configuration**:
- IAM role policy: `arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore`
- No SSH port 22 access required (constitutional requirement)

**Alternatives Considered**:
- Raw `aws_instance` resource with separate IAM resources: Rejected because module provides integrated IAM instance profile management
- Launch template approach: Not required for single instance deployment

**Version Constraint**: `~> 6.1.0`

---

### 3. ACM Certificate

**Decision**: Use `hashi-demos-apj/acm/aws` module (version 6.1.1)

**Module Source**: `app.terraform.io/hashi-demos-apj/acm/aws`

**Rationale**:
- Automated ACM certificate request and DNS validation
- Integrated Route53 DNS validation record creation
- Built-in validation waiting mechanism
- Automatic certificate renewal support (AWS ACM feature)

**Key Capabilities for Our Requirements**:
- ✅ Certificate creation with domain and SANs (`domain_name`, `subject_alternative_names`)
- ✅ DNS validation method (`validation_method = "DNS"`)
- ✅ Automatic Route53 validation record creation (`create_route53_records`, `zone_id`)
- ✅ Wait for validation completion (`wait_for_validation`)
- ✅ Outputs: Certificate ARN, validation status, domain validation options

**Critical Inputs Required**:
- `domain_name`: `web4.simon-lynch.sbx.hashidemos.io`
- `zone_id`: `Z07899313SJPPTNUG2L1E` (existing hosted zone)
- `validation_method`: `"DNS"`
- `create_route53_records`: `true` (automatic DNS validation records)
- `wait_for_validation`: `true` (ensure certificate is validated before use)

**Certificate Lifecycle**:
- ACM automatically renews certificates before expiration
- CloudWatch monitoring will track certificate expiration (30-day threshold)
- SNS topic for monitoring infrastructure (no notification subscribers)

**Alternatives Considered**:
- Email validation: Rejected per specification (DNS validation required)
- Manual DNS validation: Rejected because module supports automated Route53 record creation

**Version Constraint**: `~> 6.1.0`

---

### 4. Route53 DNS Records

**Decision**: Use `hashi-demos-apj/route53/aws` module (version 6.1.1)

**Module Source**: `app.terraform.io/hashi-demos-apj/route53/aws`

**Rationale**:
- Zone creation and record management in single module
- Support for alias records (required for ALB DNS)
- Can use existing hosted zone (lookup mode)

**Key Capabilities for Our Requirements**:
- ✅ Use existing hosted zone (`create_zone = false`)
- ✅ Alias record creation for ALB (`records.alias` configuration)
- ✅ Automatic health check evaluation (`alias.evaluate_target_health`)
- ✅ Outputs: Record FQDNs, zone name servers

**Critical Inputs Required**:
- `create_zone`: `false` (use existing zone)
- `name`: `simon-lynch.sbx.hashidemos.io` (existing zone name for lookup)
- `records`: Map with ALB alias record
  - Key: `web4` (subdomain)
  - Type: `A` or `ALIAS`
  - Alias target: ALB DNS name and zone ID

**DNS Record Configuration**:
```hcl
records = {
  web4 = {
    name = "web4"
    type = "A"
    alias = {
      name                   = module.alb.dns_name
      zone_id                = module.alb.zone_id
      evaluate_target_health = true
    }
  }
}
```

**Note**: ALB module also supports Route53 record creation via `route53_records` parameter. We can choose either approach:
- **Option A**: Use ALB module's built-in Route53 record creation (simpler, fewer modules)
- **Option B**: Use separate Route53 module (more explicit, better separation of concerns)

**Recommendation**: Use ALB module's built-in Route53 record creation to reduce complexity.

**Alternatives Considered**:
- Separate Route53 module: Valid alternative but adds unnecessary complexity
- Raw `aws_route53_record` resource: Not permitted per constitution

**Version Constraint**: `~> 6.1.0`

---

### 5. Security Groups

**Decision**: Use `hashi-demos-apj/security-group/aws` module (version 5.3.1)

**Module Source**: `app.terraform.io/hashi-demos-apj/security-group/aws`

**Rationale**:
- Comprehensive security group rule management
- Support for named rules (predefined ports like HTTP, HTTPS)
- Support for source security group references
- Can be used standalone or via ALB/EC2 module integrations

**Key Capabilities for Our Requirements**:
- ✅ Security group creation with ingress/egress rules
- ✅ Named rules support (`ingress_rules`, `egress_rules`)
- ✅ Source security group references (`ingress_with_source_security_group_id`)
- ✅ CIDR block support (`ingress_cidr_blocks`, `egress_cidr_blocks`)
- ✅ Outputs: Security group ID, ARN

**Integration Note**: ALB and EC2 modules have integrated security group creation. We will use their built-in capabilities rather than standalone security group modules.

**Security Architecture**:
1. **ALB Security Group** (created by ALB module):
   - Ingress: HTTP (80) and HTTPS (443) from `0.0.0.0/0`
   - Egress: All traffic to EC2 security group

2. **EC2 Security Group** (created by EC2 module):
   - Ingress: HTTP (80) from ALB security group only
   - Egress: All traffic (for package installation and updates)
   - No SSH port 22 (Session Manager used instead)

**Alternatives Considered**:
- Standalone security group modules: Not necessary due to ALB/EC2 module integrations
- Raw `aws_security_group` resources: Not permitted per constitution

**Version Constraint**: `~> 5.3.0`

---

## Architecture Decisions

### High Availability Strategy

**Decision**: Deploy ALB across multiple availability zones in default VPC

**Rationale**:
- ALB requires minimum 2 AZs for high availability
- Default VPC has subnets across multiple AZs
- Provides automatic failover if one AZ fails
- Meets production-ready requirements

**Implementation**:
- Query default VPC subnets across multiple AZs using data source
- Pass subnet list to ALB module `subnets` parameter
- ALB automatically distributes traffic across AZs

---

### HTTPS Termination Strategy

**Decision**: Terminate HTTPS at ALB, forward HTTP to EC2 instance

**Rationale**:
- Offloads SSL/TLS processing from EC2 instance
- Centralized certificate management at ALB
- Simplifies EC2 instance web server configuration
- Standard AWS best practice for web applications

**Implementation**:
- ACM certificate attached to ALB HTTPS listener (port 443)
- ALB listener forwards decrypted traffic to EC2 on HTTP port 80
- EC2 web server listens on port 80 (no SSL configuration needed)
- HTTP listener (port 80) redirects to HTTPS with 301 status

---

### Certificate Validation Strategy

**Decision**: Use DNS validation with automated Route53 record creation

**Rationale**:
- Fully automated (no manual DNS record creation)
- Faster than email validation
- Works seamlessly with existing Route53 hosted zone
- Enables automatic renewal

**Implementation**:
- ACM module creates validation records in Route53
- Module waits for validation to complete
- Certificate ready for immediate use

---

### Access Control Strategy

**Decision**: AWS Systems Manager Session Manager (no SSH)

**Rationale**:
- Eliminates need to expose SSH port 22
- Centralized access logging and auditing
- No need to manage SSH keys
- Constitutional requirement for secure access

**Implementation**:
- IAM instance profile with `AmazonSSMManagedInstanceCore` policy
- EC2 security group allows no inbound SSH
- Access via AWS Console or AWS CLI Session Manager commands

---

### Certificate Monitoring Strategy

**Decision**: CloudWatch alarm on ACM certificate expiration metric

**Rationale**:
- Proactive monitoring of certificate expiration
- 30-day advance warning threshold
- SNS topic for monitoring infrastructure
- No notification subscribers required (monitoring only)

**Implementation**:
- CloudWatch alarm on `DaysToExpiry` metric
- Threshold: < 30 days
- SNS topic created but not subscribed (per requirements)
- ACM automatic renewal handles renewals

---

## Technology Stack Summary

| Component | Module | Version | Purpose |
|-----------|--------|---------|---------|
| **Load Balancer** | `hashi-demos-apj/alb/aws` | 10.1.0 | HTTPS termination, traffic distribution, health checks |
| **Compute** | `hashi-demos-apj/ec2-instance/aws` | 6.1.4 | Web server hosting (Apache/Nginx) |
| **SSL Certificate** | `hashi-demos-apj/acm/aws` | 6.1.1 | SSL/TLS certificate for HTTPS |
| **DNS** | `hashi-demos-apj/route53/aws` | 6.1.1 | DNS record management (optional - can use ALB module) |
| **Security** | Built-in to ALB/EC2 modules | N/A | Security group management |

---

## Implementation Dependencies

### Module Dependency Order

1. **Phase 1**: ACM Certificate (longest to provision due to validation)
   - Create certificate request
   - Wait for DNS validation
   - Output: Certificate ARN

2. **Phase 2**: EC2 Instance
   - Create IAM instance profile
   - Launch instance with web server user data
   - Output: Instance ID, private IP, security group ID

3. **Phase 3**: Application Load Balancer
   - Requires: ACM certificate ARN, EC2 instance ID, subnet IDs
   - Create ALB with HTTPS listener
   - Create target group with EC2 instance
   - Create Route53 record (optional)
   - Output: ALB DNS name

4. **Phase 4**: Monitoring (optional)
   - CloudWatch alarm for certificate expiration
   - SNS topic (no subscribers)

**Note**: Terraform will automatically manage dependency ordering based on resource references.

---

## Web Server Configuration

### Web Server Software Choice

**Decision**: Use Nginx (can alternatively use Apache HTTP Server)

**Rationale**:
- Lightweight and efficient for basic web serving
- Easy to install via package manager
- Minimal configuration for basic HTTP hosting
- Alternative: Apache HTTP Server (also widely supported)

### User Data Script

```bash
#!/bin/bash
# Update system packages
dnf update -y

# Install Nginx
dnf install -y nginx

# Create simple index page
cat > /usr/share/nginx/html/index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Web Server - web4.simon-lynch.sbx.hashidemos.io</title>
</head>
<body>
    <h1>Welcome to the Web Server</h1>
    <p>Server is running successfully on AWS EC2 behind Application Load Balancer.</p>
</body>
</html>
EOF

# Start and enable Nginx
systemctl start nginx
systemctl enable nginx
```

---

## Cost Considerations

### Ephemeral Testing Costs

**Estimated Hourly Cost**:
- EC2 t3.micro: ~$0.0104/hour (us-east-1)
- Application Load Balancer: ~$0.0225/hour + $0.008/LCU-hour
- Route53 queries: Minimal for testing
- **Total**: ~$0.03-0.05/hour

**2-Hour Test Window**: ~$0.06-0.10 total cost

### Production Deployment Costs

**Monthly Estimate** (730 hours):
- EC2 t3.micro: ~$7.59/month
- ALB: ~$16.43/month (base) + LCU charges
- Route53 hosted zone: $0.50/month
- ACM certificate: Free
- Data transfer: Variable (depends on traffic)
- **Estimated Total**: ~$25-30/month baseline

---

## Risk Assessment

### Identified Risks

| Risk | Impact | Mitigation |
|------|--------|-----------|
| Default VPC missing or incomplete | High | Validate default VPC exists with subnets in ≥2 AZs before deployment |
| ACM validation failure | High | Ensure Route53 zone is authoritative for domain, verify NS records |
| Health check failures | Medium | Configure proper health check path and success codes, verify web server responds |
| Session Manager connectivity | Low | Verify VPC has internet gateway or VPC endpoints for Systems Manager |

---

## Testing Strategy

### Validation Checks

1. **ACM Certificate Validation**:
   - Verify certificate status is "ISSUED"
   - Confirm validation method is DNS
   - Check certificate domain matches requirements

2. **ALB Health Checks**:
   - Verify target group shows healthy targets
   - Check ALB listener rules configured correctly
   - Confirm HTTP redirects to HTTPS

3. **DNS Resolution**:
   - `dig web4.simon-lynch.sbx.hashidemos.io` resolves to ALB IP
   - Resolution completes within 5 seconds

4. **HTTPS Connectivity**:
   - `curl https://web4.simon-lynch.sbx.hashidemos.io` returns 200 status
   - Browser shows valid certificate (no warnings)
   - HTTP requests redirect to HTTPS with 301 status

5. **Security Validation**:
   - EC2 instance not directly accessible from internet
   - EC2 security group allows traffic only from ALB
   - No SSH port 22 exposed
   - Session Manager connectivity verified

---

## Next Steps

1. ✅ **Phase 0 Complete**: Module research and architecture decisions documented
2. ⏭️ **Phase 1**: Generate data-model.md with infrastructure entity definitions
3. ⏭️ **Phase 1**: Generate contracts/ directory with module input/output contracts
4. ⏭️ **Phase 1**: Generate quickstart.md with deployment instructions
5. ⏭️ **Phase 1**: Update agent context with technology stack
6. ⏭️ **Phase 2**: Generate tasks.md with implementation task breakdown (via `/speckit.tasks`)
7. ⏭️ **Phase 3**: Execute implementation (via `/speckit.implement`)

---

## References

- [AWS ALB Module Documentation](https://github.com/hashi-demo-lab/terraform-aws-alb)
- [AWS EC2 Instance Module Documentation](https://github.com/hashi-demo-lab/terraform-aws-ec2-instance)
- [AWS ACM Module Documentation](https://github.com/hashi-demo-lab/terraform-aws-acm)
- [AWS Route53 Module Documentation](https://github.com/hashi-demo-lab/terraform-aws-route53)
- [AWS Security Group Module Documentation](https://github.com/hashi-demo-lab/terraform-aws-security-group)
- [HCP Terraform Organization: hashi-demos-apj](https://app.terraform.io/app/hashi-demos-apj)
