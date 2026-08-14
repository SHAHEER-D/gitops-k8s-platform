# Every value the module needs is declared here, with no defaults baked
# from "our" environment — the caller (environments/local/main.tf)
# decides these. That's what makes this module reusable.

variable "cluster_name" {
  description = "Name of the kind cluster (also becomes the kubeconfig context name)."
  type        = string
  default     = "gitops-platform"
}

variable "kubernetes_version" {
  description = "Node image tag pinning the Kubernetes version. Keeping this explicit (rather than 'latest') is what makes the cluster reproducible."
  type        = string
  default     = "v1.29.2"
}

variable "worker_node_count" {
  description = "Number of worker nodes in addition to the control-plane node."
  type        = number
  default     = 2
}

variable "expose_http_ports" {
  description = "Whether to map host ports 80/443 into the cluster's ingress controller node, so ArgoCD/Grafana/apps are reachable at localhost without kubectl port-forward."
  type        = bool
  default     = true
}

variable "kubeconfig_path" {
  description = "Where kind should write the kubeconfig file for this cluster. Relative paths resolve relative to the directory you run `terraform apply` from."
  type        = string
  default     = "./kubeconfig"
}
