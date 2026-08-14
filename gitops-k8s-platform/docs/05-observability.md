# Layer 6: Prometheus + Grafana + Loki — Observability

## Deployed exactly like everything else — that's the point

There's no separate "how to install monitoring" process here. These
are three more files under `gitops/argocd/apps/`, discovered by the
same app-of-apps root Application from Layer 4. That's deliberate: it
proves the GitOps pattern generalizes, rather than being something
special-cased for "your app" while monitoring gets installed by hand.

## Why these three tools specifically

- **Prometheus** — pulls (scrapes) metrics from your app and the
  cluster itself at regular intervals and stores them as time series.
  "Is the app up, how much CPU is it using, how many requests/sec" —
  the *numbers*.
- **Grafana** — the dashboard/query layer on top of Prometheus (and, as
  wired up here, Loki too). One pane of glass for both metrics and logs.
- **Loki** — like Prometheus, but for logs instead of metrics. Deliberately
  designed to index only metadata (labels), not full text, which is why
  it's much cheaper to run than something like Elasticsearch for the same
  log volume — the tradeoff is you query logs by label first (namespace,
  pod, app), then grep within that result, rather than full-text search
  across everything at once.
- **kube-prometheus-stack**, the chart actually deployed, bundles
  Prometheus + Grafana + Alertmanager + a set of sensible default
  scrape configs and alert rules for the cluster itself (node health,
  API server, etc.) — it's the de facto standard way to stand up
  "real" Kubernetes monitoring rather than wiring each piece up from
  scratch.

## The pattern worth understanding: multi-source Applications

Each of these three Applications pulls its chart from someone else's
Helm repo (`sources[0]`) but its values file from *our* Git repo
(`sources[1]`, aliased `values` and referenced as `$values/...` in
`sources[0].helm.valueFiles`). This is what lets you run an upstream
chart, completely un-forked, while still keeping your specific
configuration under version control and code review — you never copy
someone else's chart into your repo just to change a few values.

```yaml
sources:
  - repoURL: https://prometheus-community.github.io/helm-charts
    chart: kube-prometheus-stack
    targetRevision: 86.1.0
    helm:
      valueFiles:
        - $values/gitops/observability/kube-prometheus-stack/values.yaml
  - repoURL: <this repo>
    targetRevision: main
    ref: values
```

## A deliberate, explainable tradeoff: Promtail over Alloy

Grafana now recommends **Alloy** as the log-shipping agent, and
officially marks the **Promtail** chart deprecated (still functional,
just no longer actively developed). I used Promtail here anyway,
because: its config is plain, well-documented YAML that's been stable
for years, versus Alloy's newer River-based config language which is a
meaningfully bigger surface to get right without a live cluster to test
against. Promtail is also still what a large fraction of real existing
infrastructure runs today, so understanding it isn't wasted effort.
`docs/` calling this out explicitly, rather than silently picking the
easier option, is itself the kind of tradeoff-awareness worth
demonstrating in an interview. Migrating this project to Alloy later
is a legitimate, well-scoped "next improvement" you could describe.

## What I verified vs. what needs a live cluster

I confirmed every chart name, current version number, and the
multi-source `$values` syntax against the actual upstream chart source
and ArgoCD's own documentation (not from memory) — see the version
comments in each Application file for exactly what to re-check as
these charts inevitably release new versions. What I could **not**
verify without a running cluster: that `loki-gateway`'s exact service
name/port matches promtail's default client URL in practice, and that
kube-prometheus-stack's CRDs apply cleanly even with `ServerSideApply`.
Both are called out in comments in the relevant files — if `kubectl -n
observability get pods` shows promtail's pods failing to ship logs,
`kubectl -n observability get svc` to confirm the actual Loki gateway
service name/port is the first thing to check.

## Verifying it worked

```bash
kubectl -n argocd get applications
# kube-prometheus-stack, loki, promtail should all reach Synced/Healthy

kubectl -n observability get pods

# Grafana (admin / admin — change this immediately for anything beyond
# a local demo):
kubectl -n observability port-forward svc/kube-prometheus-stack-grafana 3000:80
# open http://localhost:3000, check Explore -> Loki, search for
# {namespace="sample-app"} to see the app's logs
```

## The full loop, now closed

Push code → GitHub Actions tests/builds/scans/pushes an image → CI
edits `charts/sample-app/environments/dev.yaml` → ArgoCD notices and
deploys it → Prometheus scrapes it, Promtail ships its logs, Grafana
lets you watch all of it happen. Every step after "push code" happened
with zero commands run against the cluster by a human.
