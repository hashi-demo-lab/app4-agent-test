# ==============================================================================
# Infrastructure Outputs
# ==============================================================================

# ------------------------------------------------------------------------------
# ACM Certificate Outputs
# ------------------------------------------------------------------------------

output "acm_certificate_arn" {
  description = "ARN of the ACM certificate for HTTPS"
  value       = module.acm.acm_certificate_arn
}

output "acm_certificate_status" {
  description = "Validation status of the ACM certificate"
  value       = module.acm.acm_certificate_status
}

# ------------------------------------------------------------------------------
# EC2 Instance Outputs
# ------------------------------------------------------------------------------

output "ec2_instance_id" {
  description = "ID of the EC2 web server instance"
  value       = module.ec2.id
}

output "ec2_private_ip" {
  description = "Private IP address of the EC2 instance"
  value       = module.ec2.private_ip
}

output "ec2_security_group_id" {
  description = "Security group ID of the EC2 instance"
  value       = module.ec2.security_group_id
}

# ------------------------------------------------------------------------------
# Application Load Balancer Outputs
# ------------------------------------------------------------------------------

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.alb.dns_name
}

output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = module.alb.arn
}

output "alb_security_group_id" {
  description = "Security group ID of the ALB"
  value       = module.alb.security_group_id
}

output "alb_zone_id" {
  description = "Route53 zone ID of the ALB"
  value       = module.alb.zone_id
}

# ------------------------------------------------------------------------------
# DNS Outputs
# ------------------------------------------------------------------------------

output "domain_name" {
  description = "Fully qualified domain name for the web server"
  value       = var.domain_name
}

output "web_server_url" {
  description = "HTTPS URL to access the web server"
  value       = "https://${var.domain_name}"
}

# ------------------------------------------------------------------------------
# Certificate Monitoring Outputs
# ------------------------------------------------------------------------------

output "cloudwatch_alarm_arn" {
  description = "ARN of the CloudWatch alarm for certificate expiration monitoring"
  value       = var.enable_certificate_monitoring ? aws_cloudwatch_metric_alarm.certificate_expiration[0].arn : null
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic for certificate expiration notifications"
  value       = var.enable_certificate_monitoring ? aws_sns_topic.certificate_expiration[0].arn : null
}
