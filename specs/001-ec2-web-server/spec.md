# Feature Specification: AWS EC2 Web Server with SSL and DNS

**Feature Branch**: `001-ec2-web-server`
**Created**: 2025-11-03
**Status**: Draft
**Input**: User description: "I want to create infrastructure for a web server using AWS EC2, acm, and a route53 existing zone, the record will need to be created, I want to test using HCP terraform organisation hashi-demos-apj and project prj-L3wMGgv1MTDuLBW4"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Deploy Secure Web Server (Priority: P1)

An infrastructure operator needs to provision a secure web server that is accessible over HTTPS with a valid SSL certificate.

**Why this priority**: This is the core infrastructure component that provides the foundation for hosting web applications securely. Without this, no web services can be deployed.

**Independent Test**: Can be fully tested by deploying the EC2 instance with SSL certificate and verifying HTTPS connectivity delivers a secure, accessible web server.

**Acceptance Scenarios**:

1. **Given** AWS credentials and network access, **When** infrastructure is deployed, **Then** an EC2 instance is running and accessible
2. **Given** the EC2 instance is running, **When** accessing via HTTPS, **Then** a valid SSL certificate is presented
3. **Given** the web server is deployed, **When** making HTTPS requests, **Then** encrypted connections are established successfully
4. **Given** the web server is deployed, **When** accessing via HTTP, **Then** traffic is automatically redirected to HTTPS with 301 status code

---

### User Story 2 - Configure DNS Resolution (Priority: P2)

An infrastructure operator needs to create a DNS record that maps a domain name to the web server's IP address.

**Why this priority**: DNS enables user-friendly access to the web server. While the server can function without it (via IP), DNS is essential for production use.

**Independent Test**: Can be fully tested by creating the Route53 record and verifying DNS resolution returns the correct IP address.

**Acceptance Scenarios**:

1. **Given** an existing Route53 hosted zone (Z07899313SJPPTNUG2L1E), **When** a DNS record is created, **Then** the domain resolves to the web server IP
2. **Given** the DNS record exists, **When** querying DNS, **Then** resolution completes within 5 seconds
3. **Given** DNS propagation completes, **When** accessing the domain via browser, **Then** the web server responds

---

### User Story 3 - Validate SSL Certificate (Priority: P3)

An infrastructure operator needs to ensure the ACM certificate is automatically validated and trusted by web browsers.

**Why this priority**: Certificate validation ensures secure communication. This is automated after initial setup, making it lower priority than core deployment.

**Independent Test**: Can be fully tested by checking ACM certificate status and verifying browser trust indicators.

**Acceptance Scenarios**:

1. **Given** an ACM certificate is requested, **When** DNS validation records are created, **Then** certificate validation completes automatically
2. **Given** a validated certificate, **When** browsers connect via HTTPS, **Then** no certificate warnings appear
3. **Given** the certificate is attached to the web server, **When** checking certificate details, **Then** domain name matches and validity period is shown

---

### Edge Cases

- What happens when the Route53 hosted zone doesn't exist or is in a different AWS account?
- How does the system handle ACM certificate validation failures?
- What happens if the security group rules are too restrictive and block web traffic?
- How does the infrastructure handle EC2 instance failures or termination?
- What happens when the DNS record already exists with a different IP address?
- How does the system handle SSL certificate renewal before expiration?
- What happens when certificate expiration alerts are triggered but not addressed?
- How does the system behave when ACM automatic renewal fails?
- What happens when ALB health checks fail (EC2 instance becomes unhealthy)?
- How does the system handle insufficient availability zones for ALB deployment?
- What happens if the default VPC doesn't have subnets in multiple availability zones?
- How does the ALB behave when the EC2 instance is being replaced or updated?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST provision an AWS EC2 instance in the default VPC's public subnet for web server hosting
- **FR-002**: System MUST create an Application Load Balancer in the default VPC across multiple availability zones
- **FR-003**: System MUST create an ACM SSL/TLS certificate for domain web4.simon-lynch.sbx.hashidemos.io
- **FR-004**: System MUST attach the ACM certificate to the Application Load Balancer HTTPS listener
- **FR-005**: System MUST create DNS A/ALIAS record for subdomain web4.simon-lynch.sbx.hashidemos.io in Route53 hosted zone (ID: Z07899313SJPPTNUG2L1E) pointing to the Application Load Balancer
- **FR-006**: System MUST configure ALB security group to allow inbound HTTP (port 80) and HTTPS (port 443) traffic from internet
- **FR-007**: System MUST configure ALB HTTP listener to automatically redirect all HTTP traffic to HTTPS
- **FR-008**: System MUST configure EC2 security group to allow traffic only from the Application Load Balancer
- **FR-009**: System MUST enable automatic DNS validation for the ACM certificate
- **FR-010**: System MUST configure ALB health checks to monitor EC2 instance availability
- **FR-011**: System MUST output the web server's public DNS name (ALB DNS) and domain name
- **FR-012**: ~~DNS record MUST be created for subdomain web4.simon-lynch.sbx.hashidemos.io pointing to the Application Load Balancer~~ (CONSOLIDATED with FR-005)
- **FR-013**: System MUST enable AWS Systems Manager Session Manager for secure server management without SSH access
- **FR-014**: System MUST install and configure web server software on the EC2 instance
- **FR-015**: System MUST configure automated monitoring infrastructure to track ACM certificate expiration (30-day threshold)
- **FR-016**: System MUST enable ACM automatic certificate renewal for eligible certificates

### Key Entities *(include if feature involves data)*

- **VPC**: Default AWS VPC providing network isolation and internet connectivity via internet gateway
- **Subnet**: Public subnets across multiple availability zones within the default VPC where ALB and EC2 instance will be deployed
- **Application Load Balancer (ALB)**: Layer 7 load balancer that terminates HTTPS connections using ACM certificate and forwards traffic to EC2 instance
- **Target Group**: ALB target group containing the EC2 instance with health check configuration
- **EC2 Instance**: Virtual machine hosting the web server application, receives traffic only from ALB
- **ACM Certificate**: SSL/TLS certificate bound to web4.simon-lynch.sbx.hashidemos.io, validated via DNS, attached to ALB HTTPS listener
- **Route53 Record**: DNS A/ALIAS record mapping web4.simon-lynch.sbx.hashidemos.io to the Application Load Balancer
- **ALB Security Group**: Virtual firewall allowing inbound HTTP (80) and HTTPS (443) traffic from internet (0.0.0.0/0)
- **EC2 Security Group**: Virtual firewall allowing inbound traffic only from ALB security group (no direct internet access, no SSH port 22)
- **Hosted Zone**: Existing Route53 DNS zone (Z07899313SJPPTNUG2L1E) for simon-lynch.sbx.hashidemos.io where the record will be created
- **IAM Instance Profile**: Role attached to EC2 instance enabling AWS Systems Manager Session Manager access
- **CloudWatch Alarm**: Monitoring alarm tracking ACM certificate expiration with 30-day advance warning threshold
- **SNS Topic**: Notification infrastructure for certificate expiration monitoring (no subscribers configured)

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Web server is accessible via HTTPS within 10 minutes of infrastructure deployment completion
- **SC-002**: SSL certificate is valid and trusted by modern web browsers without warnings
- **SC-003**: DNS resolution for the domain name completes in under 5 seconds globally
- **SC-004**: Infrastructure can be deployed and destroyed repeatably without manual intervention
- **SC-005**: Web server responds to HTTP requests with successful status codes (200-299)
- **SC-006**: Certificate expiration monitoring infrastructure is deployed and CloudWatch alarm is configured with 30-day threshold

## Assumptions

- AWS credentials with sufficient permissions are available for EC2, Elastic Load Balancing, ACM, Route53, IAM, Systems Manager, CloudWatch, and SNS operations
- The Route53 hosted zone (Z07899313SJPPTNUG2L1E) for simon-lynch.sbx.hashidemos.io already exists and is managed within the same AWS account
- Default AWS region will be us-east-1 unless specified otherwise
- Default VPC exists in the target AWS region with at least two public subnets across different availability zones and internet gateway configured
- Application Load Balancer will be deployed across multiple availability zones for high availability
- EC2 instance type will be t3.micro (suitable for basic web server workloads)
- Operating system will be Amazon Linux 2023 (latest stable AMI)
- Web server software (Apache or Nginx) will be installed and configured automatically via user data script to listen on port 80
- ALB will terminate HTTPS connections and forward traffic to EC2 instance on HTTP port 80
- ALB HTTP listener will redirect all HTTP requests to HTTPS using 301 permanent redirect
- ALB security group will allow inbound traffic from anywhere (0.0.0.0/0) for HTTP/HTTPS
- EC2 security group will allow inbound traffic only from ALB security group (no direct internet access)
- Server management will use AWS Systems Manager Session Manager (no SSH port 22 inbound access)
- IAM instance profile will be configured with SSM managed policies for Session Manager connectivity
- ACM certificate validation will use DNS method (not email)
- ACM automatic renewal is enabled and will handle certificate renewal when domain validation is accessible
- CloudWatch alarm will monitor ACM certificate DaysToExpiry metric with 30-day threshold
- SNS topic will be created as monitoring infrastructure but will not have notification subscribers configured
- Certificate expiration monitoring infrastructure will be deployed but notification delivery is not required
- ALB health checks will use AWS default parameters (interval, timeout, healthy/unhealthy thresholds, path, success codes)
- The infrastructure will be tested in HCP Terraform organization "hashi-demos-apj" and project "prj-L3wMGgv1MTDuLBW4"
- The domain simon-lynch.sbx.hashidemos.io is already registered and the Route53 hosted zone is authoritative for it

## Testing Environment

- **HCP Terraform Organization**: hashi-demos-apj
- **HCP Terraform Project**: prj-L3wMGgv1MTDuLBW4
- **Route53 Hosted Zone ID**: Z07899313SJPPTNUG2L1E
- **Domain Name**: web4.simon-lynch.sbx.hashidemos.io
- **Testing Approach**: Ephemeral workspace with auto-destroy after validation

## Clarifications

### Session 2025-11-03

- Q: What source IP range should be allowed for SSH access to the EC2 instance? → A: No SSH access - Use AWS Systems Manager Session Manager instead
- Q: What VPC and subnet configuration should be used for the EC2 instance? → A: Use default VPC with public subnet
- Q: How should HTTPS be configured for the web server? → A: Use Application Load Balancer with ACM certificate
- Q: Should HTTP traffic be automatically redirected to HTTPS? → A: Redirect all HTTP traffic to HTTPS
- Q: Is certificate lifecycle management (expiration monitoring, renewal processes) in scope for this specification? → A: In scope - Require automated certificate renewal monitoring and alerting
- Q: Should ALB health check parameters be explicitly specified? → A: Use all AWS defaults
- Q: Who should receive certificate expiration alert notifications? → A: No notification configuration required - Monitoring only
