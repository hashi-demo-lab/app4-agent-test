terraform {
  required_version = ">= 1.0"

  cloud {
    organization = "hashi-demos-apj"
    project      = "prj-L3wMGgv1MTDuLBW4"
    workspaces {
      name = "dev-web-server"
    }
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
