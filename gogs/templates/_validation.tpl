{{/*
Chart-wide configuration and Security Hardening validation for Gogs.
*/}}
{{- define "gogs.validate" -}}

{{- if .Values.validation.validateSsmPaths -}}
  {{- if not (hasPrefix "/" .Values.secretKey.eso.remoteRefKey) -}}
    {{- fail (printf "secretKey.eso.remoteRefKey %q must start with '/'" .Values.secretKey.eso.remoteRefKey) -}}
  {{- end -}}
{{- end -}}

{{- if .Values.autoscaling.enabled -}}
  {{- if gt (int .Values.autoscaling.minReplicas) (int .Values.autoscaling.maxReplicas) -}}
    {{- fail "autoscaling.minReplicas must be <= autoscaling.maxReplicas" -}}
  {{- end -}}
{{- end -}}

{{- if .Values.validation.enforceHardening -}}
  {{- if .Values.serviceAccount.automount -}}
    {{- fail "serviceAccount.automount must be false when validation.enforceHardening is true" -}}
  {{- end -}}
{{- end -}}

{{- $tag := .Values.image.tag | default .Chart.AppVersion -}}
{{- if and (eq $tag "latest") (not .Values.validation.allowLatestTag) -}}
  {{- fail "Mutable image tag 'latest' is disallowed by default; pin an explicit release tag or set validation.allowLatestTag=true" -}}
{{- end -}}

{{- end -}}
