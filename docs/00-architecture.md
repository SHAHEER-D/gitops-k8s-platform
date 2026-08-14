# Architecture & Design Decisions

## Why this project exists

Any single piece of this repo (a Terraform module, a Helm chart, a CI
pipeline) is a small, common exercise. What makes this project worth
putting on a resume is that it demonstrates all four disciplines working
together as **one system**, the way they actually do in production:

```
Terraform  →  provisions the cluster
ArgoCD     →  continuously reconciles the cluster to match Git
Helm       →  packages what "correct" looks like for an app
GitHub Actions → builds the app, then edits Git (never the cluster)
Prometheus/Grafana/Loki → tells you if any of the above is actually working
```

The one rule that ties it together: **nothing is ever applied to the
cluster by a human running a command.** Terraform creates the cluster once.
After that, the only way anything changes in the cluster is by changing a
file in Git and letting ArgoCD notice. This is what "GitOps" means in
practice, and it's the opposite of "SSH in and fix it" or "run kubectl
apply from my laptop."

## Repo layout and why it's split this way

```
terraform/
  modules/kind-cluster/   # reusable, parameterized cluster definition
  environments/local/     # the "root module" — calls the module with
                           # real values for one specific environment
                           # (mirrors how you'd later add environments/prod
                           # pointing at an EKS module instead)

charts/
  sample-app/              # one Helm chart = one reusable definition of
    templates/             # "what this app's K8s resources look like"
    environments/           # per-environment values.yaml (dev/staging/prod)
                             # override only what differs — replica count,
                             # image tag, resource limits

gitops/
  argocd/
    bootstrap/              # the ONE thing installed manually (or via
                             # Terraform) — ArgoCD itself, plus the root
                             # "app of apps" Application
    apps/                   # one ArgoCD Application manifest per thing
                             # ArgoCD should manage. Adding a new app to
                             # the platform = adding one file here.
  observability/            # Prometheus/Grafana/Loki are themselves just
                             # ArgoCD-managed apps — monitoring is not
                             # special-cased, it's deployed the same way
                             # as everything else

apps/
  sample-app/src/           # actual application source + Dockerfile —
                             # the thing CI builds into a container image

.github/workflows/          # CI: build, test, scan, push image, then
                             # commit the new image tag back into
                             # charts/sample-app/environments/*.yaml
                             # (CI edits Git; it never touches the cluster)

docs/                       # this folder — running explanation of every
                             # decision, written alongside the build
```

## Why Terraform + kind instead of straight to a cloud provider

`kind` (Kubernetes IN Docker) runs a real, spec-compliant Kubernetes
cluster inside Docker containers, entirely on your own machine, for
free. The Terraform code that provisions it is structurally identical
to what you'd write for EKS or GKE — same `terraform init/plan/apply`
workflow, same module/environment split, same state file concept. That
means:

- You can demo the *entire* pipeline (cluster up → GitOps → CI/CD →
  dashboards) any time, offline, for $0.
- The `terraform/modules/kind-cluster` module can later be swapped for
  an `eks-cluster` module without changing anything else in the repo —
  ArgoCD, Helm charts, and CI/CD don't care what created the cluster,
  only that a kubeconfig exists.
- In an interview, you can honestly say "this runs locally against kind
  by default, and the Terraform is written so swapping in an EKS module
  is a contained change" — which is a *better* answer than a stalled
  cloud cluster you can't afford to keep running.

## Where things run

Important distinction: **the Kubernetes cluster and all the tooling
(Terraform, kind, Docker, kubectl, ArgoCD CLI) need to run on your own
machine**, not in this cloud chat session. This session is a sandbox
without Docker-in-Docker support and it's ephemeral — it's the wrong
place to host a cluster you want to keep using. What I'm doing here is
writing and explaining every file; you'll `terraform apply` and
`kubectl`/`argocd` commands locally, on your computer, using the files
I hand you.
