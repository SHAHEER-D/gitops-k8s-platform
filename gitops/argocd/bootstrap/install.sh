#!/usr/bin/env bash
# One-time bootstrap: install ArgoCD, then hand control over to it via
# the single "app of apps" Application below. Run this once, right
# after `terraform apply` in terraform/environments/local. After this,
# you should never run `kubectl apply`/`helm install` against this
# cluster by hand again for anything ArgoCD manages.
set -euo pipefail

export KUBECONFIG="${KUBECONFIG:-../../../terraform/environments/local/kubeconfig}"

echo "==> Creating argocd namespace"
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

echo "==> Installing ArgoCD (official stable manifest)"
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

echo "==> Waiting for the ArgoCD API server to be ready (this can take a minute or two)"
kubectl -n argocd rollout status deployment/argocd-server --timeout=180s

echo "==> Applying the root 'app of apps' Application"
echo "    (this is the ONLY Application you ever apply by hand — everything"
echo "     under gitops/argocd/apps/ is picked up automatically from here on)"
kubectl apply -f "$(dirname "$0")/root-app.yaml"

echo
echo "Bootstrap complete. Get the initial admin password with:"
echo '  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo'
echo
echo "Then port-forward the UI:"
echo "  kubectl -n argocd port-forward svc/argocd-server 8080:443"
echo "  open https://localhost:8080  (user: admin)"
