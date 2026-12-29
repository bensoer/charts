{{/*
Expand the name of the chart.
*/}}
{{- define "immich-wrapper.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "immich-wrapper.fullname" -}}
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
Chart label.
*/}}
{{- define "immich-wrapper.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Common labels.
*/}}
{{- define "immich-wrapper.labels" -}}
helm.sh/chart: {{ include "immich-wrapper.chart" . }}
app.kubernetes.io/name: {{ include "immich-wrapper.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/*
Upstream Immich Server Service name (matches bjw-s common with global.nameOverride=server).
*/}}
{{- define "immich-wrapper.serverServiceName" -}}
{{- printf "%s-server" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Upstream Immich Machine Learning Service name.
*/}}
{{- define "immich-wrapper.mlServiceName" -}}
{{- printf "%s-machine-learning" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Upstream Valkey Service name.
*/}}
{{- define "immich-wrapper.valkeyServiceName" -}}
{{- printf "%s-valkey" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Library SMB PVC name.
*/}}
{{- define "immich-wrapper.libraryPvcName" -}}
{{- if .Values.libraryPersistence.name -}}
{{- .Values.libraryPersistence.name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-library" (include "immich-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
CNPG PostgreSQL Cluster name.
*/}}
{{- define "immich-wrapper.cnpgClusterName" -}}
{{- if .Values.cnpgDatabase.clusterName -}}
{{- .Values.cnpgDatabase.clusterName | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-cluster" (include "immich-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
TLS Secret / Certificate name.
*/}}
{{- define "immich-wrapper.tlsSecretName" -}}
{{- if .Values.traefik.ingressRoute.tls.secretName -}}
{{- .Values.traefik.ingressRoute.tls.secretName -}}
{{- else -}}
{{- printf "%s-cert" (include "immich-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{/*
Traefik security headers Middleware name.
*/}}
{{- define "immich-wrapper.middlewareName" -}}
{{- printf "%s-security-headers" (include "immich-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Secret name for ESO-managed credentials.
*/}}
{{- define "immich-wrapper.credentialsSecretName" -}}
{{- if .Values.credentialsSecret.existingSecret -}}
{{- .Values.credentialsSecret.existingSecret -}}
{{- else -}}
{{- printf "%s-credentials" (include "immich-wrapper.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
