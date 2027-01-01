{{/*
Chart-wide configuration and Security Hardening validation for keycloak-26.3.2.
*/}}
{{- define "keycloak.validate" -}}

{{- $modes := 0 -}}
{{- if .Values.adminCredentials.explicite.enabled -}}{{- $modes = add $modes 1 -}}{{- end -}}
{{- if .Values.adminCredentials.existingSecret.enabled -}}{{- $modes = add $modes 1 -}}{{- end -}}
{{- if .Values.adminCredentials.eso.enabled -}}{{- $modes = add $modes 1 -}}{{- end -}}
{{- if ne $modes 1 -}}
  {{- fail (printf "Exactly one of adminCredentials.{explicite,existingSecret,eso}.enabled must be true (got %d)" $modes) -}}
{{- end -}}

{{- if and .Values.validation.enforceHardening .Values.adminCredentials.explicite.enabled -}}
  {{- fail "adminCredentials.explicite.enabled is disallowed when validation.enforceHardening is true; use eso or existingSecret" -}}
{{- end -}}

{{- if and .Values.adminCredentials.eso.enabled .Values.validation.validateSsmPaths -}}
  {{- if not (hasPrefix "/" .Values.adminCredentials.eso.usernameRemoteRefKey) -}}
    {{- fail (printf "adminCredentials.eso.usernameRemoteRefKey %q must start with '/'" .Values.adminCredentials.eso.usernameRemoteRefKey) -}}
  {{- end -}}
  {{- if not (hasPrefix "/" .Values.adminCredentials.eso.passwordRemoteRefKey) -}}
    {{- fail (printf "adminCredentials.eso.passwordRemoteRefKey %q must start with '/'" .Values.adminCredentials.eso.passwordRemoteRefKey) -}}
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
