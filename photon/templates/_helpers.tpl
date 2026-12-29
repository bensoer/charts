{{/*
Expand the name of the chart.
*/}}
{{- define "photon.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "photon.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "photon.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Common labels
*/}}
{{- define "photon.labels" -}}
helm.sh/chart: {{ include "photon.chart" . }}
{{ include "photon.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/*
Selector labels
*/}}
{{- define "photon.selectorLabels" -}}
app.kubernetes.io/name: {{ include "photon.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{/*
ServiceAccount name
*/}}
{{- define "photon.serviceAccountName" -}}
{{- if .Values.serviceAccount.create -}}
{{- default (include "photon.fullname" .) .Values.serviceAccount.name -}}
{{- else -}}
{{- default "default" .Values.serviceAccount.name -}}
{{- end -}}
{{- end -}}

{{/*
ConfigMap name
*/}}
{{- define "photon.configMapName" -}}
{{- if .Values.configMap.existingName -}}
{{- .Values.configMap.existingName -}}
{{- else -}}
{{- printf "%s-config" (include "photon.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Secret name (for optional ESO or pre-existing Secret)
*/}}
{{- define "photon.secretName" -}}
{{- if .Values.secrets.existingSecret -}}
{{- .Values.secrets.existingSecret -}}
{{- else -}}
{{- printf "%s-credentials" (include "photon.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
PVC name
*/}}
{{- define "photon.pvcName" -}}
{{- if .Values.persistence.existingClaim -}}
{{- .Values.persistence.existingClaim -}}
{{- else -}}
{{- printf "%s-data" (include "photon.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
TLS Secret / Certificate name
*/}}
{{- define "photon.tlsSecretName" -}}
{{- if .Values.traefik.ingressRoute.tls.secretName -}}
{{- .Values.traefik.ingressRoute.tls.secretName -}}
{{- else -}}
{{- printf "%s-cert" (include "photon.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Traefik security headers Middleware name
*/}}
{{- define "photon.middlewareName" -}}
{{- printf "%s-security-headers" (include "photon.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Probe path: /reverse when REVERSE_ONLY=TRUE, otherwise /api?q=test
*/}}
{{- define "photon.probePath" -}}
{{- $rev := upper (default "FALSE" (index .Values.configMap.data "REVERSE_ONLY")) -}}
{{- if eq $rev "TRUE" -}}
/reverse?lat=52.52&lon=13.405
{{- else -}}
/api?q=test
{{- end -}}
{{- end -}}
