# Outputs are how a module hands information back to whatever called it
# (or, at the root, to you on the command line / other tooling).
# The root module needs the kubeconfig path so it can, in turn, hand it
# to the Helm/kubectl provider that installs ArgoCD.

output "cluster_name" {
  description = "Name of the created kind cluster."
  value       = kind_cluster.this.name
}

output "kubeconfig_path" {
  description = "Path to the kubeconfig file kind wrote for this cluster (same value you passed in via var.kubeconfig_path)."
  value       = var.kubeconfig_path
}

output "kubeconfig" {
  description = "Full kubeconfig file contents, in case you need to hand it to another tool programmatically instead of reading it from disk."
  value       = kind_cluster.this.kubeconfig
  sensitive   = true
}

output "client_certificate" {
  value     = kind_cluster.this.client_certificate
  sensitive = true
}

output "client_key" {
  value     = kind_cluster.this.client_key
  sensitive = true
}

output "cluster_ca_certificate" {
  value     = kind_cluster.this.cluster_ca_certificate
  sensitive = true
}

output "endpoint" {
  description = "Kubernetes API server endpoint for this cluster."
  value       = kind_cluster.this.endpoint
}
