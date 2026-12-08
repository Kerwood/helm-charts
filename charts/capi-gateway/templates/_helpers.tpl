{{- define "capi-gateway.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{/* The Secret with the Gateway's certificate. */}}
{{- define "capi-gateway.tlsSecret" -}}
{{ .Values.gateway.name }}-tls
{{- end -}}

{{/* The Issuer of the Gateway's certificate. */}}
{{- define "capi-gateway.issuer" -}}
{{ .Values.gateway.name }}-letsencrypt
{{- end -}}
