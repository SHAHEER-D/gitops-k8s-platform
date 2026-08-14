output "cluster_name" {
  value = module.cluster.cluster_name
}

output "kubeconfig_path" {
  description = "Run `export KUBECONFIG=$(terraform output -raw kubeconfig_path)` after apply, or `kubectl --kubeconfig $(terraform output -raw kubeconfig_path) get nodes` to talk to the cluster."
  value       = module.cluster.kubeconfig_path
}
