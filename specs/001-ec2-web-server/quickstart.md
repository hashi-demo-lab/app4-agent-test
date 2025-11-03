# Quickstart: AWS EC2 Web Server Deployment

**Feature**: 001-ec2-web-server
**Date**: 2025-11-03

## Prerequisites

### Required Access
- ✅ HCP Terraform Organization: `hashi-demos-apj`
- ✅ HCP Terraform Project: `prj-L3wMGgv1MTDuLBW4`
- ✅ AWS Account with default VPC in us-east-1
- ✅ Route53 Hosted Zone: `Z07899313SJPPTNUG2L1E` (simon-lynch.sbx.hashidemos.io)

### Tools Required
- Git
- Terraform CLI (>= 1.0)
- AWS CLI (optional, for verification)
- `TFE_TOKEN` environment variable configured

---

## Deployment Steps

### Phase 1: Implementation (via `/speckit.implement`)

**Timeline**: ~15-20 minutes

1. **Generate Terraform Code**:
   ```bash
   /speckit.implement
   ```
   This creates:
   - `main.tf`: Module declarations
   - `variables.tf`: Input variables
   - `outputs.tf`: Output exports
   - `versions.tf`: Version constraints
   - `providers.tf`: Provider configuration
   - `.pre-commit-config.yaml`: Pre-commit hooks
   - `.gitignore`: Terraform-specific ignores

### Phase 2: Testing in Ephemeral Workspace

**Timeline**: ~10-15 minutes

2. **Commit and Push Feature Branch**:
   ```bash
   git add .
   git commit -m "Add EC2 web server infrastructure

   - Configure ALB with HTTPS termination
   - Deploy EC2 instance with Session Manager
   - Create ACM certificate with DNS validation
   - Set up Route53 DNS record

   🤖 Generated with Claude Code

   Co-Authored-By: Claude <noreply@anthropic.com>"
   git push origin 001-ec2-web-server
   ```

3. **Ephemeral Workspace Creation**:
   - Agent automatically creates ephemeral workspace named `sandbox-web-server-<timestamp>`
   - Workspace connected to `feature/001-ec2-web-server` branch
   - Auto-apply and auto-destroy (2 hours) enabled

4. **Variable Configuration**:
   Agent prompts for required variable values:
   - `aws_region`: `us-east-1`
   - `domain_name`: `web4.simon-lynch.sbx.hashidemos.io`
   - `hosted_zone_id`: `Z07899313SJPPTNUG2L1E`
   - `instance_type`: `t3.micro`

5. **Automated Testing**:
   - `terraform validate`: Syntax check
   - `terraform plan`: Infrastructure plan
   - `terraform apply`: Auto-applied (due to auto-apply setting)
   - Deployment takes ~10-15 minutes

6. **Validation**:
   - Verify ACM certificate status: `ISSUED`
   - Check ALB target health: `healthy`
   - Test HTTPS access: `curl https://web4.simon-lynch.sbx.hashidemos.io`
   - Verify HTTP redirect: `curl -I http://web4.simon-lynch.sbx.hashidemos.io` → 301
   - Test Session Manager: `aws ssm start-session --target <instance-id>`

7. **Variable Promotion**:
   - After successful testing, agent creates identical variables in dev workspace
   - Ephemeral workspace deleted (manual trigger or auto-destroy after 2 hours)

### Phase 3: Dev Environment Deployment

**Timeline**: ~10-15 minutes

8. **Merge to Dev Branch**:
   ```bash
   # Create pull request from feature/001-ec2-web-server to dev
   gh pr create --base dev --head 001-ec2-web-server \
     --title "Add EC2 web server infrastructure" \
     --body "$(cat <<'EOF'
   ## Summary
   - Deploy Application Load Balancer with HTTPS termination
   - Configure EC2 instance with web server and Session Manager
   - Create ACM certificate with automated DNS validation
   - Set up Route53 DNS record for web4.simon-lynch.sbx.hashidemos.io

   ## Test Plan
   - ✅ Ephemeral workspace testing completed
   - ✅ HTTPS connectivity verified
   - ✅ HTTP to HTTPS redirect working
   - ✅ Session Manager access confirmed
   - ✅ ALB health checks passing

   🤖 Generated with Claude Code
   EOF
   )"
   ```

9. **Human Review & Approval**:
   - Platform team reviews PR
   - Verifies ephemeral workspace test results
   - Approves merge to dev

10. **Automatic Dev Deployment**:
    - HCP Terraform VCS workflow triggers on merge
    - Runs in dev workspace (pre-configured)
    - Variables already configured from ephemeral testing
    - Auto-apply runs terraform plan and apply

---

## Post-Deployment Verification

### 1. DNS Resolution

```bash
# Verify DNS resolves to ALB
dig web4.simon-lynch.sbx.hashidemos.io

# Expected output: ANSWER section shows ALB IP address
```

### 2. HTTPS Connectivity

```bash
# Test HTTPS access
curl -I https://web4.simon-lynch.sbx.hashidemos.io

# Expected: HTTP/1.1 200 OK
# Certificate should be valid (no warnings)
```

### 3. HTTP to HTTPS Redirect

```bash
# Test HTTP redirect
curl -I http://web4.simon-lynch.sbx.hashidemos.io

# Expected: HTTP/1.1 301 Moved Permanently
# Location: https://web4.simon-lynch.sbx.hashidemos.io
```

### 4. Certificate Validation

```bash
# Check certificate details
openssl s_client -connect web4.simon-lynch.sbx.hashidemos.io:443 -servername web4.simon-lynch.sbx.hashidemos.io </dev/null 2>/dev/null | openssl x509 -noout -dates -subject

# Expected:
# subject=CN = web4.simon-lynch.sbx.hashidemos.io
# notBefore and notAfter dates
```

### 5. Session Manager Access

```bash
# Connect to EC2 instance via Session Manager (no SSH)
aws ssm start-session --target <instance-id> --region us-east-1

# Expected: Session manager connection established
# No SSH port 22 required
```

### 6. ALB Health Checks

```bash
# Check target health
aws elbv2 describe-target-health \
  --target-group-arn <target-group-arn> \
  --region us-east-1

# Expected: TargetHealth.State = "healthy"
```

---

## Troubleshooting

### Issue: ACM Certificate Stuck in "Pending Validation"

**Symptoms**: Certificate status remains `PENDING_VALIDATION` for >10 minutes

**Diagnosis**:
```bash
aws acm describe-certificate \
  --certificate-arn <cert-arn> \
  --region us-east-1 \
  --query 'Certificate.DomainValidationOptions'
```

**Resolution**:
- Verify Route53 zone ID is correct
- Confirm validation CNAME records created in Route53
- Check zone is authoritative (NS records correct)
- Wait up to 30 minutes for DNS propagation

### Issue: ALB Target Unhealthy

**Symptoms**: Target group shows "unhealthy" status

**Diagnosis**:
```bash
aws elbv2 describe-target-health \
  --target-group-arn <target-group-arn> \
  --region us-east-1

# Check health check configuration
aws elbv2 describe-target-groups \
  --target-group-arns <target-group-arn> \
  --region us-east-1 \
  --query 'TargetGroups[0].HealthCheckPath'
```

**Resolution**:
- Verify web server is running: `systemctl status nginx`
- Check security group allows traffic from ALB
- Verify health check path returns 200 status
- Review EC2 instance user data logs: `/var/log/cloud-init-output.log`

### Issue: DNS Not Resolving

**Symptoms**: `dig` returns NXDOMAIN or no answer

**Diagnosis**:
```bash
dig web4.simon-lynch.sbx.hashidemos.io
dig NS simon-lynch.sbx.hashidemos.io
```

**Resolution**:
- Verify Route53 record created correctly
- Check ALB DNS name in record matches actual ALB
- Confirm zone delegation (NS records)
- Wait 60 seconds for DNS propagation

### Issue: Session Manager Connection Fails

**Symptoms**: `aws ssm start-session` returns error

**Diagnosis**:
```bash
# Check instance has SSM agent installed and running
aws ssm describe-instance-information \
  --filters "Key=InstanceIds,Values=<instance-id>" \
  --region us-east-1

# Check IAM instance profile
aws ec2 describe-instances \
  --instance-ids <instance-id> \
  --region us-east-1 \
  --query 'Reservations[0].Instances[0].IamInstanceProfile'
```

**Resolution**:
- Verify EC2 instance has IAM instance profile attached
- Confirm IAM role has `AmazonSSMManagedInstanceCore` policy
- Check VPC has internet gateway or VPC endpoints for SSM
- Verify SSM agent is running on instance

---

## Cost Estimation

### Ephemeral Testing (2 hours)
- EC2 t3.micro: ~$0.02
- ALB: ~$0.05
- **Total**: ~$0.07

### Monthly Production (730 hours)
- EC2 t3.micro: ~$7.59
- ALB: ~$16.43 (base) + LCU charges
- Route53 hosted zone: $0.50
- ACM certificate: Free
- Data transfer: Variable
- **Estimated Total**: ~$25-30/month baseline

---

## Cleanup

### Ephemeral Workspace

**Automatic**: Auto-destroy after 2 hours (configured at workspace creation)

**Manual** (immediate cleanup):
```bash
# Destroy infrastructure
terraform destroy

# Or delete workspace via HCP Terraform
```

### Dev Environment

**Not recommended** - Dev environment should persist for ongoing development

To clean up if absolutely necessary:
1. Create PR to remove infrastructure code
2. Review and approve
3. HCP Terraform runs destroy plan
4. Manual confirmation required for destroy

---

## Security Checklist

- ✅ EC2 instance has no public IP address
- ✅ EC2 security group allows traffic only from ALB
- ✅ No SSH port 22 exposed (Session Manager used)
- ✅ HTTPS enforced (HTTP redirects to HTTPS)
- ✅ ALB uses valid ACM certificate
- ✅ IAM instance profile follows least privilege
- ✅ All traffic encrypted in transit
- ✅ Security group rules follow least privilege

---

## Next Steps

### Staging Promotion

1. Create PR from `dev` to `staging` branch
2. Human review and approval
3. HCP Terraform applies to staging workspace
4. Validation testing in staging environment

### Production Promotion

1. Create PR from `staging` to `main` branch
2. Platform team review and approval
3. HCP Terraform applies to production workspace
4. Manual approval required for production apply
5. Post-deployment monitoring and validation

---

## Support Resources

- **HCP Terraform UI**: https://app.terraform.io/app/hashi-demos-apj
- **AWS Console**: EC2, ALB, Route53, ACM dashboards
- **Documentation**: /workspace/specs/001-ec2-web-server/
- **Module Contracts**: /workspace/specs/001-ec2-web-server/contracts/
