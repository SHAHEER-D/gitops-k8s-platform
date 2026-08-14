# Layer 1: Terraform — Provisioning the Cluster

## What you need installed locally (not in this chat — on your own machine)

- Docker Desktop (or Docker Engine on Linux) — running
- Terraform CLI >= 1.5 — `terraform -version` to check
- kubectl — to talk to the cluster once it exists

You do **not** need to separately install the `kind` CLI — the
`tehcyx/kind` Terraform provider drives kind's underlying Go library
itself and just needs Docker running.

## How to run it

```bash
cd terraform/environments/local
terraform init      # downloads the kind provider plugin
terraform plan       # shows exactly what will be created — read this,
                      # it's the single most useful GitOps/IaC habit:
                      # never apply something you haven't planned
terraform apply      # actually creates the cluster (takes ~1-2 min)
```

After `apply` succeeds:

```bash
export KUBECONFIG=$(terraform output -raw kubeconfig_path)
kubectl get nodes
# should show 1 control-plane + 2 worker nodes, all "Ready"
```

To tear it down completely (useful when demoing "infrastructure as
*disposable*" code — this is the thing that's genuinely hard to do with
manually-clicked cloud consoles):

```bash
terraform destroy
```

## What just happened, conceptually

1. `terraform init` read `versions.tf`, saw we need the `tehcyx/kind`
   provider, and downloaded it into `.terraform/`.
2. `terraform plan` built a dependency graph of every resource in
   `main.tf` (here, just one: `module.cluster` → `kind_cluster.this`)
   and diffed it against current state (nothing yet, so everything is
   "to be created").
3. `terraform apply` executed that plan: it called the kind provider,
   which told Docker to start 3 containers (1 control-plane, 2
   workers) each running a full kubelet/containerd/K8s control-plane
   stack, wired them into a Docker network together, and wrote a
   kubeconfig file so `kubectl` can reach the new API server.
4. Terraform recorded everything it created in `terraform.tfstate`. If
   you ran `terraform apply` again right now, it would see nothing
   changed and do nothing — that's *idempotency*, another core IaC
   property.

## Why the module/environment split matters (and what to say about it)

`modules/kind-cluster` never hardcodes anything — cluster name,
version, node count are all variables. `environments/local/main.tf` is
the only place that says "for **this** environment, use these real
values." If you added a second environment that called an
`eks-cluster` module instead, ArgoCD, Helm charts, and CI/CD wouldn't
need to change at all — they only care that *a* kubeconfig exists at
the end, not what created it. That's the same pattern real
infra-as-code teams use to manage dev/staging/prod without copy-pasting
entire configs.

## What's next

Once the cluster exists, the very next and only manual step is
installing ArgoCD into it — after that, ArgoCD takes over and nothing
else ever gets installed by a human running a command again. That's
Layer 2.
