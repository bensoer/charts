{{/*
Chart-wide configuration and Security Hardening validation for Planka wrapper.
*/}}
{{- define "planka.validate" -}}

{{- if .Values.cnpgDatabase.enabled -}}
  {{- if and .Values.planka.postgresql .Values.planka.postgresql.enabled -}}
    {{- fail "planka.postgresql.enabled must be false when cnpgDatabase.enabled is true" -}}
  {{- end -}}
{{- end -}}

{{- $sensitiveRegex := "(^|_)(SECRET|PASSWORD|PASS|PRIVATE_KEY|SECRET_KEY)$" -}}
{{- range .Values.planka.extraEnv -}}
  {{- if and (hasKey . "value") .value (regexMatch $sensitiveRegex (upper .name)) -}}
    {{- fail (printf "Sensitive key %q must not be set inline in planka.extraEnv; use credentialsFromESO" .name) -}}
  {{- end -}}
{{- end -}}

{{- if and .Values.credentialsFromESO.enabled .Values.validation.validateSsmPaths -}}
  {{- range $k := list "keyRemoteRefKey" "adminUsernameRemoteRefKey" "adminPasswordRemoteRefKey" -}}
    {{- $val := index $.Values.credentialsFromESO $k -}}
    {{- if not (hasPrefix "/" $val) -}}
      {{- fail (printf "credentialsFromESO.%s %q must start with '/'" $k $val) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{- if .Values.traefik.ingressRoute.enabled -}}
  {{- if not .Values.traefik.ingressRoute.domain -}}
    {{- fail "traefik.ingressRoute.domain is required when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
{{- end -}}

{{- $tag := "" -}}
{{- if .Values.planka.image -}}
  {{- $tag = .Values.planka.image.tag | default .Chart.AppVersion -}}
{{- else -}}
  {{- $tag = .Chart.AppVersion -}}
{{- end -}}
{{- if and (eq $tag "latest") (not .Values.validation.allowLatestTag) -}}
  {{- fail "Mutable image tag 'latest' is disallowed by default; pin an explicit release tag or set validation.allowLatestTag=true" -}}
{{- end -}}

{{- end -}}
