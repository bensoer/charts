{{/*
Chart-wide configuration and Security Hardening validation for Kaneo wrapper.
*/}}
{{- define "kaneo.validate" -}}

{{- if .Values.cnpgDatabase.enabled -}}
  {{- if and .Values.kaneo.postgresql .Values.kaneo.postgresql.enabled -}}
    {{- fail "kaneo.postgresql.enabled must be false when cnpgDatabase.enabled is true" -}}
  {{- end -}}
{{- end -}}

{{- $sensitiveRegex := "(^|_)(SECRET|PASSWORD|PASS|PRIVATE_KEY|ACCESS_KEY|SECRET_KEY|API_KEY|CLIENT_SECRET)$" -}}
{{- if and .Values.kaneo.kaneo .Values.kaneo.kaneo.extraEnv -}}
  {{- range .Values.kaneo.kaneo.extraEnv -}}
    {{- if and (hasKey . "value") .value (regexMatch $sensitiveRegex (upper .name)) -}}
      {{- fail (printf "Sensitive key %q must not be set inline in kaneo.kaneo.extraEnv; supply it via credentialsSecret.eso.data" .name) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{- if .Values.validation.validateSsmPaths -}}
  {{- if and .Values.authSecret.eso.enabled (not (hasPrefix "/" .Values.authSecret.eso.remoteRefKey)) -}}
    {{- fail (printf "authSecret.eso.remoteRefKey %q must start with '/'" .Values.authSecret.eso.remoteRefKey) -}}
  {{- end -}}
  {{- if .Values.credentialsSecret.eso.enabled -}}
    {{- range $k, $v := .Values.credentialsSecret.eso.data -}}
      {{- if not (hasPrefix "/" $v) -}}
        {{- fail (printf "credentialsSecret.eso.data.%s remoteRef key %q must start with '/'" $k $v) -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{- if .Values.validation.enforceHardening -}}
  {{- if and .Values.kaneo.kaneo .Values.kaneo.kaneo.env -}}
    {{- if eq (default "" .Values.kaneo.kaneo.env.disableRegistration) "false" -}}
      {{- fail "kaneo.kaneo.env.disableRegistration must be \"true\" when validation.enforceHardening is true" -}}
    {{- end -}}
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

{{- if and (eq (default "" .Values.tests.image.tag) "latest") (not .Values.validation.allowLatestTag) -}}
  {{- fail "Mutable image tag 'latest' is disallowed for tests.image.tag" -}}
{{- end -}}

{{- end -}}
