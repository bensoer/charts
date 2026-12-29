{{/*
Expand the name of the chart.
*/}}
{{- define "trek-wrapper.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "trek-wrapper.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else if .Values.trek.fullnameOverride -}}
{{- .Values.trek.fullnameOverride | trunc 63 | trimSuffix "-" -}}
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
Subchart fullname (matches upstream trek.fullname).
*/}}
{{- define "trek-wrapper.subchartFullname" -}}
{{- if .Values.trek.fullnameOverride -}}
{{- .Values.trek.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default "trek" .Values.trek.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Subchart app label (matches upstream trek.name on Deployment/Service).
*/}}
{{- define "trek-wrapper.subchartName" -}}
{{- default "trek" .Values.trek.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Chart label.
*/}}
{{- define "trek-wrapper.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Common labels.
*/}}
{{- define "trek-wrapper.labels" -}}
helm.sh/chart: {{ include "trek-wrapper.chart" . }}
app.kubernetes.io/name: {{ include "trek-wrapper.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/*
CNPG PostgreSQL Cluster name.
*/}}
{{- define "trek-wrapper.cnpgClusterName" -}}
{{- if .Values.cnpgDatabase.clusterName -}}
{{- .Values.cnpgDatabase.clusterName | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-cluster" (include "trek-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
TLS Secret / Certificate name.
*/}}
{{- define "trek-wrapper.tlsSecretName" -}}
{{- if .Values.traefik.ingressRoute.tls.secretName -}}
{{- .Values.traefik.ingressRoute.tls.secretName -}}
{{- else -}}
{{- printf "%s-cert" (include "trek-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Traefik security headers Middleware name.
*/}}
{{- define "trek-wrapper.middlewareName" -}}
{{- printf "%s-security-headers" (include "trek-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Secret name for ESO-managed credentials.
*/}}
{{- define "trek-wrapper.credentialsSecretName" -}}
{{- if .Values.credentialsSecret.existingSecret -}}
{{- .Values.credentialsSecret.existingSecret -}}
{{- else -}}
{{- printf "%s-credentials" (include "trek-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
