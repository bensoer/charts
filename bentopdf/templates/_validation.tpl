{{/*
Chart-wide configuration and Security Hardening validation for BentoPDF.
*/}}
{{- define "bentopdf.validate" -}}

{{- if .Values.autoscaling.enabled -}}
  {{- if gt (int .Values.autoscaling.minReplicas) (int .Values.autoscaling.maxReplicas) -}}
    {{- fail "autoscaling.minReplicas must be <= autoscaling.maxReplicas" -}}
  {{- end -}}
{{- end -}}

{{- if .Values.traefik.ingressRoute.enabled -}}
  {{- if not .Values.traefik.ingressRoute.domain -}}
    {{- fail "traefik.ingressRoute.domain is required when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
  {{- if not .Values.traefik.ingressRoute.issuer -}}
    {{- fail "traefik.ingressRoute.issuer is required when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
{{- end -}}

{{- if .Values.validation.enforceHardening -}}
  {{- if not .Values.podSecurityContext.runAsNonRoot -}}
    {{- fail "podSecurityContext.runAsNonRoot must be true when validation.enforceHardening is true" -}}
  {{- end -}}
  {{- if .Values.securityContext.allowPrivilegeEscalation -}}
    {{- fail "securityContext.allowPrivilegeEscalation must be false when validation.enforceHardening is true" -}}
  {{- end -}}
  {{- if .Values.serviceAccount.automount -}}
    {{- fail "serviceAccount.automount must be false when validation.enforceHardening is true" -}}
  {{- end -}}
{{- end -}}

{{- $tag := .Values.image.tag | default .Chart.AppVersion -}}
{{- if and (eq $tag "latest") (not .Values.validation.allowLatestTag) -}}
  {{- fail "Mutable image tag 'latest' is disallowed by default; pin an explicit release tag or set validation.allowLatestTag=true" -}}
{{- end -}}

{{- end -}}
