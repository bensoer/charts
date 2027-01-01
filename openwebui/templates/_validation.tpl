{{/*
Chart-wide configuration and Security Hardening validation for OpenWebUI wrapper.
*/}}
{{- define "openwebui.validate" -}}

{{- if .Values.validation.validateSsmPaths -}}
  {{- if .Values.s3Secret.eso.enabled -}}
    {{- range $k := list "s3AccessKeyIdRemoteRefKey" "s3SecretAccessKeyIdRemoteRefKey" "s3RegionNameRemoteRefKey" "s3BucketNameRemoteRefKey" "s3EndpointUrlRemoteRefKey" -}}
      {{- $v := index $.Values.s3Secret.eso $k -}}
      {{- if and $v (not (hasPrefix "/" $v)) -}}
        {{- fail (printf "s3Secret.eso.%s %q must start with '/'" $k $v) -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
  {{- if and .Values.openRouterSecret.eso.enabled (not (hasPrefix "/" .Values.openRouterSecret.eso.apiKeyRemoteRefKey)) -}}
    {{- fail (printf "openRouterSecret.eso.apiKeyRemoteRefKey %q must start with '/'" .Values.openRouterSecret.eso.apiKeyRemoteRefKey) -}}
  {{- end -}}
  {{- if and .Values.webUISecret.eso.enabled (not (hasPrefix "/" .Values.webUISecret.eso.webUISecretRemoteRefKey)) -}}
    {{- fail (printf "webUISecret.eso.webUISecretRemoteRefKey %q must start with '/'" .Values.webUISecret.eso.webUISecretRemoteRefKey) -}}
  {{- end -}}
  {{- if and .Values.terminalsSecret.eso.enabled (not (hasPrefix "/" .Values.terminalsSecret.eso.terminalsSecretRemoteRefKey)) -}}
    {{- fail (printf "terminalsSecret.eso.terminalsSecretRemoteRefKey %q must start with '/'" .Values.terminalsSecret.eso.terminalsSecretRemoteRefKey) -}}
  {{- end -}}
{{- end -}}

{{- if .Values.traefik.ingressRoute.enabled -}}
  {{- if not .Values.traefik.ingressRoute.domain -}}
    {{- fail "traefik.ingressRoute.domain is required when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
  {{- if not .Values.traefik.ingressRoute.issuer -}}
    {{- fail "traefik.ingressRoute.issuer is required when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
  {{- $ow := index .Values "open-webui" -}}
  {{- if and $ow $ow.ingress $ow.ingress.enabled -}}
    {{- fail "open-webui.ingress.enabled must be false when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
{{- end -}}

{{- if and (eq (default "" .Values.tests.image.tag) "latest") (not .Values.validation.allowLatestTag) -}}
  {{- fail "Mutable image tag 'latest' is disallowed for tests.image.tag" -}}
{{- end -}}

{{- end -}}
