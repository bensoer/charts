{{/*
Expand the name of the chart.
*/}}
{{- define "healthlog.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "healthlog.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "healthlog.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "healthlog.labels" -}}
helm.sh/chart: {{ include "healthlog.chart" . }}
{{ include "healthlog.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "healthlog.selectorLabels" -}}
app.kubernetes.io/name: {{ include "healthlog.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Web / primary Deployment name and selector labels
*/}}
{{- define "healthlog.webDeploymentName" -}}
{{- if eq .Values.mode "split" }}
{{- printf "%s-web" (include "healthlog.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- include "healthlog.fullname" . }}
{{- end }}
{{- end }}

{{- define "healthlog.webSelectorLabels" -}}
{{ include "healthlog.selectorLabels" . }}
{{- if eq .Values.mode "split" }}
app.kubernetes.io/component: web
{{- end }}
{{- end }}

{{/*
Worker Deployment name and selector labels (used when mode is "split")
*/}}
{{- define "healthlog.workerDeploymentName" -}}
{{- printf "%s-worker" (include "healthlog.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "healthlog.workerSelectorLabels" -}}
{{ include "healthlog.selectorLabels" . }}
app.kubernetes.io/component: worker
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "healthlog.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "healthlog.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Name of the ConfigMap holding non-sensitive HealthLog configuration
*/}}
{{- define "healthlog.configMapName" -}}
{{- if .Values.configMap.existingName }}
{{- .Values.configMap.existingName }}
{{- else }}
{{- printf "%s-config" (include "healthlog.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{/*
Name of the Secret holding sensitive HealthLog configuration
*/}}
{{- define "healthlog.secretName" -}}
{{- if .Values.secrets.existingSecret }}
{{- .Values.secrets.existingSecret }}
{{- else }}
{{- printf "%s-credentials" (include "healthlog.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{/*
Name of the CNPG PostgreSQL Cluster
*/}}
{{- define "healthlog.cnpgClusterName" -}}
{{- if .Values.cnpgDatabase.clusterName }}
{{- .Values.cnpgDatabase.clusterName | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-cluster" (include "healthlog.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{/*
Name of the PVC for database backups
*/}}
{{- define "healthlog.pvcName" -}}
{{- if .Values.persistence.existingClaim }}
{{- .Values.persistence.existingClaim }}
{{- else }}
{{- printf "%s-backups" (include "healthlog.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{/*
Name of the TLS Secret used by Traefik IngressRoute and cert-manager Certificate
*/}}
{{- define "healthlog.tlsSecretName" -}}
{{- if .Values.traefik.ingressRoute.tls.secretName }}
{{- .Values.traefik.ingressRoute.tls.secretName }}
{{- else }}
{{- printf "%s-cert" (include "healthlog.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{/*
Resolved container image reference (digest takes precedence over tag)
*/}}
{{- define "healthlog.image" -}}
{{- if .Values.image.digest }}
{{- printf "%s@%s" .Values.image.repository .Values.image.digest }}
{{- else }}
{{- printf "%s:%s" .Values.image.repository (.Values.image.tag | default .Chart.AppVersion) }}
{{- end }}
{{- end }}

{{/*
Name of the Traefik security-headers Middleware
*/}}
{{- define "healthlog.middlewareName" -}}
{{- printf "%s-security-headers" (include "healthlog.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Resolved public application URL for APP_URL and NEXT_PUBLIC_APP_URL
*/}}
{{- define "healthlog.appUrl" -}}
{{- if .Values.config.appUrl }}
{{- .Values.config.appUrl }}
{{- else if and .Values.traefik.ingressRoute.enabled .Values.traefik.ingressRoute.domain }}
{{- if .Values.traefik.ingressRoute.tls.enabled }}
{{- printf "https://%s" .Values.traefik.ingressRoute.domain }}
{{- else }}
{{- printf "http://%s" .Values.traefik.ingressRoute.domain }}
{{- end }}
{{- end }}
{{- end }}
