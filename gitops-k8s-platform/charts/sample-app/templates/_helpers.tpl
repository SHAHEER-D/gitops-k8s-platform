{{/*
_helpers.tpl defines named templates ("partials") other templates can
call with `include`. This exists so things like resource naming and
label sets are computed in exactly ONE place — every other template
just calls these helpers instead of re-deriving names/labels itself,
which is what keeps a Deployment's labels and its Service's selector
from silently drifting apart as the chart grows.
*/}}

{{- define "sample-app.name" -}}
{{- .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Full resource name: <release-name>-<chart-name>, unless the chart name
is already contained in the release name (avoids "myapp-myapp-myapp").
Truncated to 63 chars because that's the Kubernetes object-name limit.
*/}}
{{- define "sample-app.fullname" -}}
{{- if contains .Chart.Name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Standard labels applied to every resource. app.kubernetes.io/* is the
convention Kubernetes tooling (dashboards, `kubectl get -l`, Prometheus
relabeling) expects — using it means this chart plays nicely with
tooling you didn't write, including the Grafana dashboards we add later.
*/}}
{{- define "sample-app.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" }}
{{ include "sample-app.selectorLabels" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/*
Selector labels are the SUBSET of labels used to match a Deployment to
its Pods and a Service to its Deployment. Deliberately kept separate
from the full label set above: selector labels must never change on an
existing resource (Kubernetes selectors are immutable on Deployments),
so keeping this list minimal and stable avoids ever accidentally
breaking that by adding an unrelated label later.
*/}}
{{- define "sample-app.selectorLabels" -}}
app.kubernetes.io/name: {{ include "sample-app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{/*
Which ServiceAccount name to use: the one the user explicitly set in
values, or the chart-generated default name if they left it blank.
*/}}
{{- define "sample-app.serviceAccountName" -}}
{{- if .Values.serviceAccount.create -}}
{{- default (include "sample-app.fullname" .) .Values.serviceAccount.name -}}
{{- else -}}
{{- default "default" .Values.serviceAccount.name -}}
{{- end -}}
{{- end -}}
