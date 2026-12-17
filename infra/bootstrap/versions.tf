terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }

  # State local de propósito: esta camada cria o bucket que guarda o state dos ambientes (ADR 004).
}

provider "aws" {
  region = var.region

  default_tags {
    tags = local.tags
  }
}
