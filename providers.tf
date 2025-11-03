provider "aws" {
  region = var.aws_region

  # Short-lived dynamic credentials provided automatically
  # via pre-configured workspace variable sets
  # No static credentials configured per constitution
}
