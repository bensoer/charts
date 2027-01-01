{{/*
Chart-wide configuration and Security Hardening validation for agent-substrate.
*/}}
{{- define "agent-substrate.validate" -}}

{{- if and .Values.credentialsSecret.eso.enabled .Values.validation.validateSsmPaths -}}
  {{- range $k, $v := .Values.credentialsSecret.eso.data -}}
    {{- if not (hasPrefix "/" $v) -}}
      {{- fail (printf "credentialsSecret.eso.data.%s remoteRef key %q must start with '/'" $k $v) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{- if .Values.validation.enforceHardening -}}
  {{- if not .Values.credentialsSecret.eso.enabled -}}
    {{- fail "credentialsSecret.eso.enabled must be true when validation.enforceHardening is true" -}}
  {{- end -}}
{{- end -}}

{{- if and (eq (default "" .Values.tests.image.tag) "latest") (not .Values.validation.allowLatestTag) -}}
  {{- fail "Mutable image tag 'latest' is disallowed for tests.image.tag" -}}
{{- end -}}

{{- end -}}
