terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project = var.project_name
      Phase   = var.enable_phase4 ? "phase-4" : (var.enable_phase3 ? "phase-3" : "phase-2")
    }
  }
}
