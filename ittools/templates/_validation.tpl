{{/*
Chart-wide configuration and type validation for IT-Tools wrapper.
Also enforces type checks in templates because the upstream bjw-s/common 3.3.2
subchart contains an external $ref that may cause callers to pass --skip-schema-validation.
*/}}
{{- define "ittools.validate" -}}

{{- if not (kindIs "string" .Values.ittools.fullnameOverride) -}}
  {{- fail "ittools.fullnameOverride must be a string" -}}
{{- end -}}
{{- if not .Values.ittools.fullnameOverride -}}
  {{- fail "ittools.fullnameOverride must not be empty" -}}
{{- end -}}

{{- if not (kindIs "bool" .Values.traefik.ingressRoute.enabled) -}}
  {{- fail "traefik.ingressRoute.enabled must be a boolean" -}}
{{- end -}}
{{- if .Values.traefik.ingressRoute.enabled -}}
  {{- if not (and (kindIs "string" .Values.traefik.ingressRoute.domain) .Values.traefik.ingressRoute.domain) -}}
    {{- fail "traefik.ingressRoute.domain must be a non-empty string when enabled" -}}
  {{- end -}}
  {{- if not (and (kindIs "string" .Values.traefik.ingressRoute.issuer) .Values.traefik.ingressRoute.issuer) -}}
    {{- fail "traefik.ingressRoute.issuer must be a non-empty string when enabled" -}}
  {{- end -}}
  {{- if not (has .Values.traefik.ingressRoute.issuerKind (list "ClusterIssuer" "Issuer")) -}}
    {{- fail (printf "traefik.ingressRoute.issuerKind (%v) must be 'ClusterIssuer' or 'Issuer'" .Values.traefik.ingressRoute.issuerKind) -}}
  {{- end -}}
{{- end -}}

{{- if not (kindIs "bool" .Values.networkPolicy.enabled) -}}
  {{- fail "networkPolicy.enabled must be a boolean" -}}
{{- end -}}
{{- if not (kindIs "bool" .Values.tests.enabled) -}}
  {{- fail "tests.enabled must be a boolean" -}}
{{- end -}}
{{- if not (kindIs "bool" .Values.validation.enforceHardening) -}}
  {{- fail "validation.enforceHardening must be a boolean" -}}
{{- end -}}
{{- if not (kindIs "bool" .Values.validation.allowLatestTag) -}}
  {{- fail "validation.allowLatestTag must be a boolean" -}}
{{- end -}}

{{- if not (has .Values.tests.image.pullPolicy (list "Always" "IfNotPresent" "Never")) -}}
  {{- fail (printf "tests.image.pullPolicy (%v) must be one of Always, IfNotPresent, Never" .Values.tests.image.pullPolicy) -}}
{{- end -}}

{{- if and (eq (default "" .Values.tests.image.tag) "latest") (not .Values.validation.allowLatestTag) -}}
  {{- fail "Mutable image tag 'latest' is disallowed for tests.image.tag" -}}
{{- end -}}

{{- end -}}
