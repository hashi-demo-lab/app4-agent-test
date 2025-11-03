# Route53 Module Contract

**Module**: `hashi-demos-apj/route53/aws`
**Version**: `6.1.1`
**Source**: `app.terraform.io/hashi-demos-apj/route53/aws`

## Purpose

Creates DNS records in existing Route53 hosted zone (optional - ALB module can create records directly).

## Required Inputs

| Input | Type | Description | Example Value |
|-------|------|-------------|---------------|
| `name` | string | Hosted zone name (for lookup) | `simon-lynch.sbx.hashidemos.io` |
| `create_zone` | bool | Create zone or use existing | `false` |
| `records` | map(object) | DNS records to create | See example below |

## Usage Example (Alias Record for ALB)

```hcl
module "route53" {
  source  = "app.terraform.io/hashi-demos-apj/route53/aws"
  version = "~> 6.1.0"

  name        = "simon-lynch.sbx.hashidemos.io"
  create_zone = false  # Use existing zone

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
}
```

## Alternative: Use ALB Module's Built-in Route53 Support

```hcl
# In ALB module configuration
route53_records = {
  web4 = {
    zone_id = "Z07899313SJPPTNUG2L1E"
    name    = "web4.simon-lynch.sbx.hashidemos.io"
    type    = "A"  # ALB module creates alias record automatically
  }
}
```

## Recommendation

**Use ALB module's built-in Route53 record creation** to reduce complexity and number of modules.
