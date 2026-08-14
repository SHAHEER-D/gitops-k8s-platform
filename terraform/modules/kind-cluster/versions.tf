terraform {
  required_version = ">= 1.5.0"

  required_providers {
    # tehcyx/kind wraps the `kind` CLI's Go library so Terraform can
    # manage a kind cluster as a first-class resource, with the same
    # create/plan/destroy lifecycle as any cloud resource.
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.11"
    }
  }
}
