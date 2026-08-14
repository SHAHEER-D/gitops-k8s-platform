# This is the one resource in this module: a kind cluster.
#
# The `kind_config` block below is HCL that mirrors kind's own YAML config
# format (https://kind.sigs.k8s.io/docs/user/configs/). We're describing:
#   - 1 control-plane node (runs the K8s API server, scheduler, etcd)
#   - N worker nodes (where your actual app pods get scheduled)
#   - the control-plane node also labeled so an ingress controller
#     (installed later, via ArgoCD) can bind to it and expose 80/443
#     on your host machine

resource "kind_cluster" "this" {
  name            = var.cluster_name
  node_image      = "kindest/node:${var.kubernetes_version}"
  wait_for_ready  = true
  kubeconfig_path = var.kubeconfig_path

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role = "control-plane"

      # kubeadm_config_patches injects raw kubeadm YAML into this node's
      # init config. Here we label the node "ingress-ready=true", which
      # is the exact convention kind's own ingress guide uses so an
      # nginx-ingress controller (installed later via Helm/ArgoCD) knows
      # it's allowed to schedule on this node and bind host ports.
      kubeadm_config_patches = [
        "kind: InitConfiguration\nnodeRegistration:\n  kubeletExtraArgs:\n    node-labels: \"ingress-ready=true\"\n"
      ]

      dynamic "extra_port_mappings" {
        for_each = var.expose_http_ports ? [80, 443] : []
        content {
          container_port = extra_port_mappings.value
          host_port      = extra_port_mappings.value
        }
      }
    }

    dynamic "node" {
      for_each = range(var.worker_node_count)
      content {
        role = "worker"
      }
    }
  }
}
