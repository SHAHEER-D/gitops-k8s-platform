# Layer 4: ArgoCD — GitOps Continuous Delivery

## The core idea, one more time, because it's the whole thesis of this project

Nobody ever runs `kubectl apply` or `helm install` against this cluster
for an application. Ever. After the one-time bootstrap below, the only
way anything changes in the cluster is: change a YAML file in Git,
push, and ArgoCD notices and reconciles. That's what makes this
"GitOps" rather than "automated deployment scripts" — the distinction
matters because GitOps gives you a full audit trail (every change is a
git commit), a rollback mechanism (git revert), and drift correction
(selfHeal) for free, none of which a bash deploy script gives you.

## Bootstrap (the one manual step, ever)

```bash
cd gitops/argocd/bootstrap
./install.sh
```

This does three things: installs ArgoCD's own CRDs/controllers into
the `argocd` namespace, waits for it to come up, then applies exactly
one `Application` (`root-app.yaml`) — the "app of apps." From that
point on, ArgoCD is watching `gitops/argocd/apps/` in your Git repo and
will register/sync anything it finds there completely on its own.

**Before running this**, make sure `gitops/argocd/bootstrap/root-app.yaml`
and `gitops/argocd/apps/sample-app.yaml` point at your actual GitHub
repo URL — ArgoCD can't sync from a repo that doesn't exist. This copy
already points at `github.com/SHAHEER-D/gitops-k8s-platform`; only
change it if you fork to a different account.

## Why "app of apps" instead of registering each app by hand

Without it, adding a new app to this platform means: write the Helm
chart, *then* remember to separately run `argocd app create` (or
`kubectl apply`) to register it. That's a manual step that's easy to
forget, and it's imperative — the opposite of what this whole project
is trying to demonstrate. With app-of-apps, the registration itself is
a file in Git (`gitops/argocd/apps/whatever.yaml`), so it goes through
the same review/audit trail as everything else. You'll see this exact
pattern used for the observability stack next (Layer 5): no special
install step, just another file in this same folder.

## What `syncPolicy.automated` actually does

- `prune: true` — if a resource's manifest is deleted from Git, ArgoCD
  deletes it from the cluster too. Without this, deleting a file from
  Git doesn't clean anything up — you'd accumulate orphaned resources
  forever.
- `selfHeal: true` — if someone (or something) changes a live resource
  out-of-band (`kubectl edit`, a different tool, a fat-fingered
  `kubectl scale`), ArgoCD reverts it back to match Git on the next
  reconciliation pass, usually within a few minutes. This is the
  property that makes "Git is the source of truth" actually true
  instead of just a policy nobody enforces.

## A design choice worth being able to explain in an interview

I installed ArgoCD via a plain script (`kubectl apply` of the official
manifest), not via Terraform. The alternative — a `helm_release`
resource for ArgoCD inside Terraform — is common, but it runs into a
real, well-documented chicken-and-egg problem: applying the *root
Application CRD instance* via Terraform's Kubernetes provider
typically needs that CRD to already exist at `terraform plan` time,
which it doesn't on a fresh cluster in the same apply. Teams solve this
with two-stage applies, `null_resource`+`local-exec`, or a separate
bootstrap module — all more moving parts than this project needs.
Keeping cluster creation (Terraform) and GitOps handoff (one script)
as two clearly separate steps is simpler, easier to debug, and honestly
closer to how a lot of real platform teams actually bootstrap new
clusters.

## Verifying it worked

```bash
export KUBECONFIG=terraform/environments/local/kubeconfig
kubectl -n argocd get applications
# should show: root-app-of-apps, sample-app-dev — both eventually "Synced / Healthy"

kubectl -n sample-app get pods
# the actual app pods ArgoCD deployed, with zero kubectl/helm commands
# run against them directly
```

## What's next

Layer 5 (GitHub Actions) is what will *change* `environments/dev.yaml`'s
`image.tag` automatically whenever you push app code — which is the
trigger that makes ArgoCD roll out a new version, closing the loop:
code push → CI builds & tests & scans → CI edits Git → ArgoCD deploys.
