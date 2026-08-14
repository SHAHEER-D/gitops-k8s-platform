# Layer 3: Helm — Packaging the App

## The problem Helm solves

Without Helm, deploying to three environments means three (or more)
near-duplicate sets of raw YAML — a Deployment, Service, Ingress, etc.
per environment — that inevitably drift out of sync as people patch one
without updating the others. Helm's answer: write the *structure* once
as a template, and let small `values.yaml` files control what varies.

## Chart anatomy — what each file does

- **Chart.yaml** — the chart's own identity: name, chart version (bump
  when *templates* change), appVersion (informational default for the
  app version).
- **values.yaml** — the chart's default values. Think of this as "what
  a sane, minimal deployment looks like" if nothing is overridden.
- **templates/** — Go-template files that render into real Kubernetes
  YAML at `helm template`/`helm install` time. `{{ .Values.x }}` pulls
  from values.yaml (or whatever values file was layered on top).
- **templates/_helpers.tpl** — reusable named templates (`{{ include
  "sample-app.fullname" . }}`), so resource naming and labels are
  computed in exactly one place instead of copy-pasted into every
  template file and inevitably drifting apart.
- **environments/*.yaml** — NOT part of the chart itself; these are
  values *overrides*, one per environment, each only listing what
  differs from values.yaml's defaults. This is what ArgoCD's
  Application manifests point at (Layer 4).

## The two label sets, and why they're separate

`selectorLabels` (just `app.kubernetes.io/name` + `/instance`) are the
*minimum* labels a Deployment uses to find its Pods and a Service uses
to find its Deployment. Kubernetes selectors are immutable once a
Deployment exists — if you add a random label to the selector later,
you can't update it in place, you have to delete and recreate. Keeping
selector labels minimal and never touching them again is what avoids
that trap. `labels` (the full set, including `helm.sh/chart` and
`managed-by`) go on every resource for humans and tooling (`kubectl get
-l`, Grafana dashboards) to filter by, and can grow freely since
nothing selects on them.

## Try it yourself (once you have Helm installed locally)

```bash
cd charts/sample-app

# Lint: checks the chart is well-formed
helm lint . -f environments/dev.yaml

# Render: shows you the ACTUAL Kubernetes YAML this chart + these
# values would produce, without installing anything. This is the
# single best way to understand what a chart does — read the output.
helm template sample-app . -f environments/dev.yaml

# Diff dev vs prod rendered output, to see exactly what changes:
diff <(helm template sample-app . -f environments/dev.yaml) \
     <(helm template sample-app . -f environments/prod.yaml)
```

I verified this chart's structure carefully — the pure-YAML files
(`Chart.yaml`, `values.yaml`, `environments/*.yaml`) all parse as valid
YAML, and I structurally checked every template file's indentation
after stripping the Go-template control flow. I could not run the real
`helm lint`/`helm template` in this sandbox (its network policy blocks
`get.helm.sh` and GitHub release downloads), so **please run the
commands above yourself once you have this on your machine** — it's
good practice to `helm template` any chart before trusting it anyway,
and it's the fastest way to actually see what you built.

## What's next

Right now, nothing deploys this chart automatically. Layer 4 (ArgoCD)
is what watches this chart in Git and keeps the cluster in sync with
whatever's in `environments/*.yaml` — no `helm install` run by hand,
ever, after the initial ArgoCD bootstrap.
