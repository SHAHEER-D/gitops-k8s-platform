# GitOps Kubernetes Platform

A single repo demonstrating Infrastructure as Code, GitOps continuous
delivery, CI/CD, and observability working together as one system:

```
Terraform  →  provisions a local Kubernetes cluster (kind)
ArgoCD     →  continuously syncs the cluster to match this Git repo
Helm       →  packages the app, one chart + per-environment values
GitHub Actions → builds/tests/scans the app, then edits Git (never the cluster)
Prometheus/Grafana/Loki → metrics + logs + dashboards, deployed the same GitOps way
```

The one rule tying everything together: **nothing is ever deployed by
a human running `kubectl`/`helm` against this cluster.** Terraform
creates the cluster once; a one-time script installs ArgoCD; after
that, every change to what's running is a Git commit that ArgoCD
notices and reconciles.

Read `docs/00-architecture.md` first — it explains every design
decision below in more depth than this file does.

## Repo structure

```
terraform/                 Layer 1 — cluster provisioning (docs/01-terraform.md)
  modules/kind-cluster/     reusable module
  environments/local/       root module you actually `terraform apply`

charts/sample-app/          Layer 3 — Helm chart (docs/02-helm.md)
  templates/                 Deployment, Service, Ingress, HPA, ServiceMonitor
  environments/               dev.yaml / staging.yaml / prod.yaml value overrides

gitops/argocd/               Layer 4 — GitOps (docs/03-argocd.md)
  bootstrap/                   one-time install script + root "app of apps"
  apps/                         one Application manifest per deployed thing

gitops/observability/        Layer 6 — values for the upstream Helm charts
                              (docs/05-observability.md)

apps/sample-app/             the actual app CI builds — Flask + Dockerfile

.github/workflows/           Layer 5 — CI/CD (docs/04-cicd.md)
  ci.yaml                      test → build → scan → push → update dev manifest
  release.yaml                  tag-triggered promotion to prod (via PR)

docs/                        the running explanation, written alongside the build
```

## Quick start

1. **Provision the cluster** (needs Docker + Terraform installed locally):
   ```bash
   cd terraform/environments/local
   terraform init && terraform apply
   export KUBECONFIG=$(terraform output -raw kubeconfig_path)
   kubectl get nodes
   ```

2. **Push this repo to GitHub.** This copy already has every
   `repoURL` (in `gitops/argocd/bootstrap/root-app.yaml` and
   `gitops/argocd/apps/*.yaml`) and `charts/sample-app/values.yaml`'s
   `image.repository` pointed at `github.com/SHAHEER-D/gitops-k8s-platform`
   / `ghcr.io/shaheer-d/sample-app`. If you fork this to a different
   account, replace those with your own repo URL and GHCR path first.

3. **Bootstrap ArgoCD** — the one manual step, ever:
   ```bash
   cd gitops/argocd/bootstrap
   ./install.sh
   ```

4. **Check GitHub repo settings** (see `docs/04-cicd.md`): Actions →
   General → "Read and write permissions", and allow Actions to create
   pull requests.

5. **Push app code** → GitHub Actions builds/tests/scans/pushes an
   image and updates `charts/sample-app/environments/dev.yaml` → ArgoCD
   deploys it automatically. Watch it happen:
   ```bash
   kubectl -n argocd get applications
   kubectl -n sample-app get pods
   ```

6. **Look at the dashboards**:
   ```bash
   kubectl -n observability port-forward svc/kube-prometheus-stack-grafana 3000:80
   # http://localhost:3000 — admin / admin (change this)
   ```

## Reading order

If you're going through this to actually understand it (not just run
it), read in this order — each doc explains the "why," not just the
"how," and ends with what depends on it next:

1. `docs/00-architecture.md` — the whole system, why it's shaped this way
2. `docs/01-terraform.md` — the cluster
3. `docs/02-helm.md` — packaging the app
4. `docs/03-argocd.md` — GitOps sync
5. `docs/04-cicd.md` — the pipeline that closes the loop
6. `docs/05-observability.md` — metrics, logs, dashboards

## What was verified vs. what needs your machine

This was built in a cloud sandbox without Docker Hub, Terraform, Helm,
or GitHub Actions runners reachable — so here's exactly what was and
wasn't tested, honestly:

- **Verified**: the sample app's code, tests, and lint all actually run
  and pass; the app runs correctly under gunicorn (the same command the
  Dockerfile uses) and its `/healthz`, `/`, and `/metrics` endpoints
  were hit and confirmed working; every Terraform attribute and Helm
  chart syntax choice was cross-checked against real upstream provider
  docs/source rather than assumed; every YAML file in the repo was
  parsed and confirmed structurally valid.
- **Not verified here, worth doing first**: `terraform apply` actually
  creating the cluster, `docker build` actually building the image,
  `helm template`/`helm lint` on the chart, and the GitHub Actions
  workflows actually running. None of these are exotic — they're the
  natural next steps once this is on your machine and pushed to
  GitHub — but I want to be direct that a sandbox limitation, not
  confidence, is why they weren't run.

## Adapting this to a real cloud cluster later

`terraform/modules/kind-cluster` is the only piece that's specific to
"local demo." Swapping it for an `eks-cluster` (or `gke-cluster`)
module with the same `kubeconfig_path`-style outputs, and adding a
`terraform/environments/prod` that calls it, is the entire change —
ArgoCD, the Helm charts, and the CI/CD pipelines don't know or care
what created the cluster they're pointed at.
