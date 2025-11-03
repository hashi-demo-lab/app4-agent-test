# ACM Certificate Module Contract

**Module**: `hashi-demos-apj/acm/aws`
**Version**: `6.1.1`
**Source**: `app.terraform.io/hashi-demos-apj/acm/aws`

## Purpose

Requests and validates an ACM SSL/TLS certificate using DNS validation with automated Route53 record creation.

## Required Inputs

| Input | Type | Description | Example Value |
|-------|------|-------------|---------------|
| `domain_name` | string | Primary domain for certificate | `web4.simon-lynch.sbx.hashidemos.io` |
| `zone_id` | string | Route53 hosted zone ID | `Z07899313SJPPTNUG2L1E` |
| `validation_method` | string | Validation method (DNS/EMAIL) | `DNS` |

## Key Optional Inputs

| Input | Type | Description | Default |
|-------|------|-------------|---------|
| `subject_alternative_names` | list(string) | Additional domains (SANs) | `[]` |
| `create_route53_records` | bool | Auto-create validation records | `true` |
| `wait_for_validation` | bool | Wait for validation to complete | `true` |

## Required Outputs

| Output | Type | Description | Used By |
|--------|------|-------------|---------|
| `acm_certificate_arn` | string | Certificate ARN | ALB HTTPS listener |
| `acm_certificate_status` | string | Certificate status | Validation verification |

## Usage Example

```hcl
module "acm" {
  source  = "app.terraform.io/hashi-demos-apj/acm/aws"
  version = "~> 6.1.0"

  domain_name       = "web4.simon-lynch.sbx.hashidemos.io"
  zone_id           = "Z07899313SJPPTNUG2L1E"
  validation_method = "DNS"

  # Automated DNS validation
  create_route53_records = true
  wait_for_validation    = true

  tags = {
    Name        = "web4-cert"
    Environment = "dev"
  }
}
```

## Module Dependencies

### Requires
- Route53 hosted zone (must exist)
- Domain must match hosted zone

### Provides
- Certificate ARN (for ALB listener)
- Validation status (for monitoring)

## Validation Rules

1. **Domain**: Must match Route53 hosted zone authority
2. **Zone**: Must be public zone (not private VPC zone)
3. **DNS Records**: Validation records must be creatable in zone
4. **Status**: Certificate must reach `ISSUED` status
