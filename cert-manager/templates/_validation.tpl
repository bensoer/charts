{{/*
Chart-wide configuration and validation for cert-manager wrapper.
*/}}
{{- define "cert-manager.validate" -}}

{{- if and .Values.cloudflareCredentialsFromESO.enabled .Values.validation.validateSsmPaths -}}
  {{- if not (hasPrefix "/" .Values.cloudflareCredentialsFromESO.remoteRefKey) -}}
    {{- fail (printf "cloudflareCredentialsFromESO.remoteRefKey %q must start with '/'" .Values.cloudflareCredentialsFromESO.remoteRefKey) -}}
  {{- end -}}
{{- end -}}

{{- if or .Values.issuers.letsEncryptDevWithCloudflareDns01.enabled .Values.issuers.letsEncryptProdWithCloudflareDns01.enabled -}}
  {{- if and .Values.validation.enforceHardening (not .Values.cloudflareCredentialsFromESO.enabled) -}}
    {{- fail "cloudflareCredentialsFromESO.enabled should be true when Cloudflare DNS-01 issuers are enabled and validation.enforceHardening is true" -}}
  {{- end -}}
{{- end -}}

{{- end -}}
