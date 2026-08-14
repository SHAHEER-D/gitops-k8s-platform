# This is the ROOT MODULE for the "local" environment: the file you
# actually run `terraform apply` against. It doesn't define any
# resources of its own yet — it just calls the reusable module and
# supplies real values for this specific environment.
#
# Why separate this from the module? Because later, adding a
# `terraform/environments/staging` (pointed at a real `eks-cluster`
# module instead) is a new folder with a few lines like this one —
# nothing in `modules/kind-cluster` has to change.

module "cluster" {
  source = "../../modules/kind-cluster"

  cluster_name       = "gitops-platform"
  kubernetes_version = "v1.29.2"
  worker_node_count  = 2
  expose_http_ports  = true
  kubeconfig_path    = "${path.module}/kubeconfig"
}
