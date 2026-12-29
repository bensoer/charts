{{/*
Expand the name of the chart.
*/}}
{{- define "dawarich-wrapper.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name for wrapper resources.
*/}}
{{- define "dawarich-wrapper.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else if .Values.dawarich.fullnameOverride -}}
{{- .Values.dawarich.fullnameOverride | trunc 63 | trimSuffix "-" -}}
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
Fullname of the upstream dawarich subchart Deployment/Service.
Matches the subchart's dawarich.fullname helper.
*/}}
{{- define "dawarich-wrapper.subchartFullname" -}}
{{- if .Values.dawarich.fullnameOverride -}}
{{- .Values.dawarich.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default "dawarich" .Values.dawarich.nameOverride -}}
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
{{- define "dawarich-wrapper.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Common labels
*/}}
{{- define "dawarich-wrapper.labels" -}}
helm.sh/chart: {{ include "dawarich-wrapper.chart" . }}
app.kubernetes.io/name: {{ include "dawarich-wrapper.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/*
CNPG PostgreSQL Cluster name
*/}}
{{- define "dawarich-wrapper.cnpgClusterName" -}}
{{- if .Values.cnpgDatabase.clusterName -}}
{{- .Values.cnpgDatabase.clusterName | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-cluster" (include "dawarich-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
TLS Secret / Certificate name
*/}}
{{- define "dawarich-wrapper.tlsSecretName" -}}
{{- if .Values.traefik.ingressRoute.tls.secretName -}}
{{- .Values.traefik.ingressRoute.tls.secretName -}}
{{- else -}}
{{- printf "%s-cert" (include "dawarich-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Traefik security headers Middleware name
*/}}
{{- define "dawarich-wrapper.middlewareName" -}}
{{- printf "%s-security-headers" (include "dawarich-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Secret names for ESO-managed secrets
*/}}
{{- define "dawarich-wrapper.keyBaseSecretName" -}}
{{- if .Values.keyBaseSecret.existingSecret -}}
{{- .Values.keyBaseSecret.existingSecret -}}
{{- else -}}
{{- printf "%s-key-base" (include "dawarich-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "dawarich-wrapper.redisSecretName" -}}
{{- if .Values.redisSecret.existingSecret -}}
{{- .Values.redisSecret.existingSecret -}}
{{- else -}}
{{- printf "%s-redis" (include "dawarich-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "dawarich-wrapper.credentialsSecretName" -}}
{{- if .Values.credentialsSecret.existingSecret -}}
{{- .Values.credentialsSecret.existingSecret -}}
{{- else -}}
{{- printf "%s-credentials" (include "dawarich-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Primary host for health checks and IngressRoute
*/}}
{{- define "dawarich-wrapper.primaryHost" -}}
{{- if .Values.traefik.ingressRoute.enabled -}}
{{- .Values.traefik.ingressRoute.domain -}}
{{- else if .Values.dawarich.dawarich.hosts -}}
{{- first .Values.dawarich.dawarich.hosts -}}
{{- end -}}
{{- end -}}
