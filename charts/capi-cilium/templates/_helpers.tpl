{{- define "capi-cilium.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{/* The label that links the CiliumBGPPeerConfig to the CiliumBGPAdvertisement. */}}
{{- define "capi-cilium.advertiseLabel" -}}
advertise: {{ printf "%s-lb-ips" .Release.Name }}
{{- end -}}
