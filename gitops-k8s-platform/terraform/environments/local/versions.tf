terraform {
  required_version = ">= 1.5.0"

  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.11"
    }
  }

  # No remote backend here on purpose: this is a local learning/demo
  # environment, so state lives on disk at terraform.tfstate (which is
  # gitignored — state can contain sensitive data and should never be
  # committed). For a real team/cloud environment you'd point this at
  # an S3 bucket + DynamoDB lock table, or Terraform Cloud.
}
