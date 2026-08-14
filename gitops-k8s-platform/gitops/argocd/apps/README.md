# gitops/argocd/apps/

Every file here is an ArgoCD `Application`. The root app-of-apps
(`gitops/argocd/bootstrap/root-app.yaml`) watches this whole directory,
so adding a new app to the platform is: add one file here, commit,
push. Nothing else to run.

To add a staging or prod deployment of the sample app, copy
`sample-app.yaml`, rename it (e.g. `sample-app-staging.yaml`), change
`metadata.name`, `spec.source.helm.valueFiles` to
`environments/staging.yaml`, and `spec.destination.namespace`.

The observability stack (Prometheus/Grafana/Loki) will also live here
as its own Application files — same mechanism, no special-casing.
