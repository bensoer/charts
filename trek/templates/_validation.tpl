{{/*
Chart-wide configuration and Security Hardening validation.
Included from validate.yaml so all checks run on helm template / lint / install / unittest.
*/}}
{{- define "trek-wrapper.validate" -}}

{{/* 1. Forbid inline secrets in values.yaml */}}
{{- if .Values.trek.generateEncryptionKey -}}
{{- fail "trek.generateEncryptionKey must be false in GitOps/ESO setups; provide ENCRYPTION_KEY via credentialsSecret.eso" -}}
{{- end -}}
{{- if and .Values.trek.database.url (ne .Values.trek.database.url "") -}}
{{- fail "trek.database.url must not be set in values.yaml; use cnpgDatabase or trek.database.existingSecret instead" -}}
{{- end -}}
{{- range $k, $v := .Values.trek.secretEnv -}}
  {{- if and $v (ne $v "") -}}
    {{- fail (printf "trek.secretEnv.%s must not be set in values.yaml; supply it via credentialsSecret.eso.data instead" $k) -}}
  {{- end -}}
{{- end -}}

{{/* 2. Forbid sensitive keys in ConfigMaps (trek.env and extraConfigMap.data) */}}
{{- $sensitiveExact := list
  "ENCRYPTION_KEY"
  "JWT_SECRET"
  "TREK_DB_URL"
  "POSTGRES_PASSWORD"
  "ADMIN_PASSWORD"
  "OIDC_CLIENT_SECRET"
  "SMTP_PASS"
  "SMTP_PASSWORD"
  "UNSPLASH_ACCESS_KEY"
  "PLACES_API_KEY"
  "VAPID_PRIVATE_KEY"
-}}
{{- $sensitiveRegex := "(^|_)(SECRET|PASSWORD|PASS|PRIVATE_KEY|ACCESS_KEY|SECRET_KEY|API_KEY|CLIENT_SECRET)$" -}}
{{- range $k, $_ := .Values.trek.env -}}
  {{- $upper := upper $k -}}
  {{- if or (has $upper $sensitiveExact) (regexMatch $sensitiveRegex $upper) -}}
    {{- fail (printf "Sensitive key %q cannot be set in trek.env (ConfigMap); supply it via credentialsSecret.eso.data instead" $k) -}}
  {{- end -}}
{{- end -}}
{{- range $k, $_ := .Values.extraConfigMap.data -}}
  {{- $upper := upper $k -}}
  {{- if or (has $upper $sensitiveExact) (regexMatch $sensitiveRegex $upper) -}}
    {{- fail (printf "Sensitive key %q cannot be set in extraConfigMap.data; supply it via credentialsSecret.eso.data instead" $k) -}}
  {{- end -}}
{{- end -}}

{{/* 3. Validate credentialsSecret (ESO vs pre-existing Secret) */}}
{{- if and .Values.credentialsSecret.existingSecret .Values.credentialsSecret.eso.enabled -}}
{{- fail "credentialsSecret.existingSecret and credentialsSecret.eso.enabled are mutually exclusive; set only one" -}}
{{- end -}}
{{- if and (not .Values.credentialsSecret.existingSecret) (not .Values.credentialsSecret.eso.enabled) -}}
{{- fail "Sensitive configuration is required: set credentialsSecret.eso.enabled=true or credentialsSecret.existingSecret=<secret-name>" -}}
{{- end -}}
{{- if .Values.credentialsSecret.eso.enabled -}}
  {{- if not .Values.credentialsSecret.eso.secretStore.name -}}
    {{- fail "credentialsSecret.eso.secretStore.name is required when credentialsSecret.eso.enabled is true" -}}
  {{- end -}}
  {{- if not (hasKey .Values.credentialsSecret.eso.data "ENCRYPTION_KEY") -}}
    {{- fail "credentialsSecret.eso.data must include ENCRYPTION_KEY (required by TREK Security Hardening)" -}}
  {{- end -}}
  {{- if .Values.validation.validateSsmPaths -}}
    {{- range $k, $v := .Values.credentialsSecret.eso.data -}}
      {{- if not (hasPrefix "/" $v) -}}
        {{- fail (printf "credentialsSecret.eso.data.%s remoteRef key %q must start with '/' when validation.validateSsmPaths is true" $k $v) -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 4. Validate CNPG Postgres wiring & non-superuser requirement */}}
{{- if .Values.cnpgDatabase.enabled -}}
  {{- if .Values.cnpgDatabase.enableSuperuserAccess -}}
    {{- fail "cnpgDatabase.enableSuperuserAccess must be false (TREK requires a non-superuser database role)" -}}
  {{- end -}}
  {{- $expectedSecret := printf "%s-app" (include "trek-wrapper.cnpgClusterName" .) -}}
  {{- if ne .Values.trek.database.existingSecret $expectedSecret -}}
    {{- fail (printf "trek.database.existingSecret (%q) must match CNPG app secret %q" .Values.trek.database.existingSecret $expectedSecret) -}}
  {{- end -}}
{{- else -}}
  {{- if not .Values.trek.database.existingSecret -}}
    {{- fail "trek.database.existingSecret is required when cnpgDatabase.enabled is false" -}}
  {{- end -}}
{{- end -}}

{{/* 5. Enforce TREK Security Hardening recommendations */}}
{{- if .Values.validation.enforceHardening -}}
  {{- if ne (default "" .Values.trek.env.NODE_ENV) "production" -}}
    {{- fail "trek.env.NODE_ENV must be 'production' when validation.enforceHardening is true" -}}
  {{- end -}}
  {{- if not .Values.trek.podSecurityContext.runAsNonRoot -}}
    {{- fail "trek.podSecurityContext.runAsNonRoot must be true when validation.enforceHardening is true" -}}
  {{- end -}}
  {{- if ne (default "" .Values.trek.env.COOKIE_SECURE) "" -}}
    {{- if eq .Values.trek.env.COOKIE_SECURE "false" -}}
      {{- fail "trek.env.COOKIE_SECURE=false is disallowed when validation.enforceHardening is true" -}}
    {{- end -}}
  {{- end -}}
  {{- if and .Values.traefik.ingressRoute.enabled .Values.traefik.ingressRoute.tls.enabled -}}
    {{- if ne (default "" .Values.trek.env.FORCE_HTTPS) "true" -}}
      {{- fail "trek.env.FORCE_HTTPS must be 'true' when TLS is enabled and validation.enforceHardening is true" -}}
    {{- end -}}
  {{- end -}}
  {{- if eq (default "" (index .Values.extraConfigMap.data "TREK_PLUGIN_PERMISSIONS")) "off" -}}
    {{- fail "TREK_PLUGIN_PERMISSIONS=off is disallowed when validation.enforceHardening is true" -}}
  {{- end -}}
{{- end -}}

{{/* 6. Validate Traefik IngressRoute & Cert-Manager Certificate */}}
{{- if .Values.traefik.ingressRoute.enabled -}}
  {{- if not .Values.traefik.ingressRoute.domain -}}
    {{- fail "traefik.ingressRoute.domain is required when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
  {{- if and .Values.traefik.ingressRoute.tls.enabled .Values.traefik.ingressRoute.tls.createCertificate -}}
    {{- if not .Values.traefik.ingressRoute.issuer -}}
      {{- fail "traefik.ingressRoute.issuer is required when traefik.ingressRoute.tls.createCertificate is true" -}}
    {{- end -}}
  {{- end -}}
  {{- if or .Values.trek.ingress.enabled .Values.trek.httpRoute.enabled -}}
    {{- fail "trek.ingress.enabled and trek.httpRoute.enabled must be false when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
{{- end -}}

{{/* 7. Validate image tag pinning */}}
{{- $tag := .Values.trek.image.tag | default .Chart.AppVersion -}}
{{- if and (eq $tag "latest") (not .Values.validation.allowLatestTag) -}}
{{- fail "Mutable image tag 'latest' is disallowed by default; pin an explicit release tag or set validation.allowLatestTag=true" -}}
{{- end -}}

{{- end -}}
