# ==============================================================================
# Required Variables
# ==============================================================================

variable "aws_region" {
  description = "AWS region for infrastructure deployment"
  type        = string
  default     = "us-east-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]{1}$", var.aws_region))
    error_message = "AWS region must be a valid region format (e.g., us-east-1)."
  }
}

variable "domain_name" {
  description = "Fully qualified domain name for the web server (e.g., web4.simon-lynch.sbx.hashidemos.io)"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-\\.]{1,61}[a-z0-9]\\.[a-z]{2,}$", var.domain_name))
    error_message = "Domain name must be a valid fully qualified domain name."
  }
}

variable "hosted_zone_id" {
  description = "Route53 hosted zone ID for DNS record creation (e.g., Z07899313SJPPTNUG2L1E)"
  type        = string

  validation {
    condition     = can(regex("^Z[A-Z0-9]+$", var.hosted_zone_id))
    error_message = "Hosted zone ID must start with 'Z' followed by alphanumeric characters."
  }
}

variable "instance_type" {
  description = "EC2 instance type for the web server"
  type        = string
  default     = "t3.micro"

  validation {
    condition     = can(regex("^[a-z][0-9][a-z]?\\.(nano|micro|small|medium|large|xlarge|[0-9]+xlarge)$", var.instance_type))
    error_message = "Instance type must be a valid EC2 instance type (e.g., t3.micro, t3.small)."
  }
}

# ==============================================================================
# Optional Variables
# ==============================================================================

variable "certificate_monitoring_threshold" {
  description = "Number of days before certificate expiration to trigger CloudWatch alarm"
  type        = number
  default     = 30

  validation {
    condition     = var.certificate_monitoring_threshold >= 7 && var.certificate_monitoring_threshold <= 90
    error_message = "Certificate monitoring threshold must be between 7 and 90 days."
  }
}

variable "enable_certificate_monitoring" {
  description = "Enable CloudWatch monitoring for ACM certificate expiration"
  type        = bool
  default     = true
}
