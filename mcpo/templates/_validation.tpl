{{/*
Chart-wide configuration and Security Hardening validation for MCPO.
*/}}
{{- define "mcpo.validate" -}}

{{- if and .Values.mcpo.apiKey.existingSecret .Values.mcpo.apiKey.eso.enabled -}}
  {{- fail "mcpo.apiKey.existingSecret and mcpo.apiKey.eso.enabled are mutually exclusive" -}}
{{- end -}}
{{- if and .Values.configSecret.existingName .Values.configSecret.eso.enabled -}}
  {{- fail "configSecret.existingName and configSecret.eso.enabled are mutually exclusive" -}}
{{- end -}}
{{- if and (or .Values.configSecret.existingName .Values.configSecret.eso.enabled) .Values.configMap.existingName -}}
  {{- fail "configMap.existingName cannot be combined with configSecret.existingName or configSecret.eso.enabled" -}}
{{- end -}}

{{- if .Values.validation.validateSsmPaths -}}
  {{- if and .Values.mcpo.apiKey.eso.enabled (not (hasPrefix "/" .Values.mcpo.apiKey.eso.remoteRefKey)) -}}
    {{- fail (printf "mcpo.apiKey.eso.remoteRefKey %q must start with '/'" .Values.mcpo.apiKey.eso.remoteRefKey) -}}
  {{- end -}}
  {{- if and .Values.configSecret.eso.enabled (not (hasPrefix "/" .Values.configSecret.eso.remoteRefKey)) -}}
    {{- fail (printf "configSecret.eso.remoteRefKey %q must start with '/'" .Values.configSecret.eso.remoteRefKey) -}}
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
