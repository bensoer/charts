{{/*
Chart-wide configuration and Security Hardening validation for speedtest-tracker.
*/}}
{{- define "speedtest-tracker.validate" -}}

{{- range .Values.env -}}
  {{- if and (eq .name "APP_KEY") (hasKey . "value") .value -}}
    {{- fail "APP_KEY must not be set inline in env; use appKeyFromESO instead" -}}
  {{- end -}}
{{- end -}}

{{- if and .Values.appKeyFromESO.enabled .Values.validation.validateSsmPaths -}}
  {{- if not (hasPrefix "/" .Values.appKeyFromESO.remoteRefKey) -}}
    {{- fail (printf "appKeyFromESO.remoteRefKey %q must start with '/'" .Values.appKeyFromESO.remoteRefKey) -}}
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
