{{- define "capi-netbird.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{/* The values of the netbird-operator chart. */}}
{{- define "capi-netbird.operator" -}}
{{- toYaml (index .Values "netbird-operator") -}}
{{- end -}}
