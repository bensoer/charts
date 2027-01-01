{{/*
Chart-wide configuration and Security Hardening validation for price-buddy.
*/}}
{{- define "price-buddy.validate" -}}

{{- if and .Values.configEnvFromSecret.enabled .Values.configEnvFromESO.enabled -}}
  {{- fail "configEnvFromSecret.enabled and configEnvFromESO.enabled are mutually exclusive" -}}
{{- end -}}

{{- if and .Values.configEnvFromESO.enabled .Values.validation.validateSsmPaths -}}
  {{- if not (hasPrefix "/" .Values.configEnvFromESO.remoteRefKey) -}}
    {{- fail (printf "configEnvFromESO.remoteRefKey %q must start with '/'" .Values.configEnvFromESO.remoteRefKey) -}}
  {{- end -}}
{{- end -}}

{{- range .Values.env -}}
  {{- if and (has .name (list "APP_KEY" "DB_PASSWORD")) (hasKey . "value") .value -}}
    {{- fail (printf "Sensitive env key %q must not be set inline; use configEnvFromESO or configEnvFromSecret" .name) -}}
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
  {{- if .Values.serviceAccount.automount -}}
    {{- fail "serviceAccount.automount must be false when validation.enforceHardening is true" -}}
  {{- end -}}
{{- end -}}

{{- $tag := .Values.image.tag | default .Chart.AppVersion -}}
{{- if and (eq $tag "latest") (not .Values.validation.allowLatestTag) -}}
  {{- fail "Mutable image tag 'latest' is disallowed by default; pin an explicit release tag or set validation.allowLatestTag=true" -}}
{{- end -}}

{{- end -}}
