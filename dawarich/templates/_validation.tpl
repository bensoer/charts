{{/*
Chart-wide configuration validation.
Included from validate.yaml so all checks run on helm template / lint / install / unittest.
*/}}
{{- define "dawarich-wrapper.validate" -}}

{{/* 1. Forbid sensitive values from being stored directly in values.yaml */}}
{{- if and .Values.dawarich.keyBase.value (ne .Values.dawarich.keyBase.value "") -}}
{{- fail "dawarich.keyBase.value must not be set in values.yaml; use keyBaseSecret.eso or keyBaseSecret.existingSecret instead" -}}
{{- end -}}
{{- if and .Values.dawarich.postgresql.auth.password (ne .Values.dawarich.postgresql.auth.password "") -}}
{{- fail "dawarich.postgresql.auth.password must not be set in values.yaml; use cnpgDatabase or postgresql.auth.existingSecret instead" -}}
{{- end -}}
{{- if and .Values.dawarich.postgresql.auth.postgresPassword (ne .Values.dawarich.postgresql.auth.postgresPassword "") -}}
{{- fail "dawarich.postgresql.auth.postgresPassword must not be set in values.yaml; use cnpgDatabase or postgresql.auth.existingSecret instead" -}}
{{- end -}}
{{- if and .Values.dawarich.redis.redisPassword (ne .Values.dawarich.redis.redisPassword "") -}}
{{- fail "dawarich.redis.redisPassword must not be set in values.yaml; use redisSecret.eso or redisSecret.existingSecret instead" -}}
{{- end -}}
{{- if and .Values.dawarich.photonApiKey.value (ne .Values.dawarich.photonApiKey.value "") -}}
{{- fail "dawarich.photonApiKey.value must not be set in values.yaml; pass PHOTON_API_KEY via credentialsSecret.eso.data instead" -}}
{{- end -}}
{{- if and .Values.dawarich.geoapifyApiKey.value (ne .Values.dawarich.geoapifyApiKey.value "") -}}
{{- fail "dawarich.geoapifyApiKey.value must not be set in values.yaml; pass GEOAPIFY_API_KEY via credentialsSecret.eso.data instead" -}}
{{- end -}}
{{- if and .Values.dawarich.oidc.clientId.value (ne .Values.dawarich.oidc.clientId.value "") -}}
{{- fail "dawarich.oidc.clientId.value must not be set in values.yaml; pass OIDC_CLIENT_ID via credentialsSecret.eso.data or oidc.clientId.existingSecret instead" -}}
{{- end -}}
{{- if and .Values.dawarich.oidc.clientSecret.value (ne .Values.dawarich.oidc.clientSecret.value "") -}}
{{- fail "dawarich.oidc.clientSecret.value must not be set in values.yaml; pass OIDC_CLIENT_SECRET via credentialsSecret.eso.data or oidc.clientSecret.existingSecret instead" -}}
{{- end -}}

{{/* 2. Forbid sensitive keys in non-sensitive ConfigMap (dawarich.env) */}}
{{- $sensitiveExact := list
  "SECRET_KEY_BASE"
  "DATABASE_PASSWORD"
  "POSTGRES_PASSWORD"
  "REDIS_PASSWORD"
  "A_REDIS_PASSWORD"
  "OTP_ENCRYPTION_PRIMARY_KEY"
  "OTP_ENCRYPTION_DETERMINISTIC_KEY"
  "OTP_ENCRYPTION_KEY_DERIVATION_SALT"
  "SMTP_USERNAME"
  "SMTP_PASSWORD"
  "OIDC_CLIENT_ID"
  "OIDC_CLIENT_SECRET"
  "PHOTON_API_KEY"
  "GEOAPIFY_API_KEY"
  "NOMINATIM_API_KEY"
  "SIDEKIQ_PASSWORD"
-}}
{{- $sensitiveRegex := "(^|_)(SECRET|PASSWORD|PASS|PRIVATE_KEY|ACCESS_KEY|SECRET_KEY|PRIMARY_KEY|DETERMINISTIC_KEY|DERIVATION_SALT|API_KEY|CLIENT_SECRET)$" -}}
{{- range $k, $_ := .Values.dawarich.env -}}
  {{- $upper := $k | snakecase | upper -}}
  {{- if or (has $upper $sensitiveExact) (regexMatch $sensitiveRegex $upper) -}}
    {{- fail (printf "Sensitive key %q (%s) cannot be set in dawarich.env (ConfigMap); supply it via credentialsSecret.eso.data instead" $k $upper) -}}
  {{- end -}}
{{- end -}}

{{/* 3. Validate keyBaseSecret (ESO vs pre-existing Secret) */}}
{{- if and .Values.keyBaseSecret.existingSecret .Values.keyBaseSecret.eso.enabled -}}
{{- fail "keyBaseSecret.existingSecret and keyBaseSecret.eso.enabled are mutually exclusive; set only one" -}}
{{- end -}}
{{- if and (not .Values.keyBaseSecret.existingSecret) (not .Values.keyBaseSecret.eso.enabled) -}}
{{- fail "SECRET_KEY_BASE source is required: set keyBaseSecret.eso.enabled=true or keyBaseSecret.existingSecret=<secret-name>" -}}
{{- end -}}
{{- if .Values.keyBaseSecret.eso.enabled -}}
  {{- if not .Values.keyBaseSecret.eso.secretStore.name -}}
    {{- fail "keyBaseSecret.eso.secretStore.name is required when keyBaseSecret.eso.enabled is true" -}}
  {{- end -}}
  {{- if not .Values.keyBaseSecret.eso.remoteRefKey -}}
    {{- fail "keyBaseSecret.eso.remoteRefKey is required when keyBaseSecret.eso.enabled is true" -}}
  {{- end -}}
  {{- if and .Values.validation.validateSsmPaths (not (hasPrefix "/" .Values.keyBaseSecret.eso.remoteRefKey)) -}}
    {{- fail (printf "keyBaseSecret.eso.remoteRefKey %q must start with '/' when validation.validateSsmPaths is true" .Values.keyBaseSecret.eso.remoteRefKey) -}}
  {{- end -}}
  {{- if ne .Values.dawarich.keyBase.existingSecret (include "dawarich-wrapper.keyBaseSecretName" .) -}}
    {{- fail (printf "dawarich.keyBase.existingSecret (%q) must match %q" .Values.dawarich.keyBase.existingSecret (include "dawarich-wrapper.keyBaseSecretName" .)) -}}
  {{- end -}}
{{- end -}}

{{/* 4. Validate redisSecret when Redis auth is enabled */}}
{{- if and .Values.dawarich.redis.enabled .Values.dawarich.redis.auth -}}
  {{- if and .Values.redisSecret.existingSecret .Values.redisSecret.eso.enabled -}}
    {{- fail "redisSecret.existingSecret and redisSecret.eso.enabled are mutually exclusive; set only one" -}}
  {{- end -}}
  {{- if and (not .Values.redisSecret.existingSecret) (not .Values.redisSecret.eso.enabled) -}}
    {{- fail "Redis auth secret source is required when dawarich.redis.auth is true: set redisSecret.eso.enabled=true or redisSecret.existingSecret=<secret-name>" -}}
  {{- end -}}
  {{- if .Values.redisSecret.eso.enabled -}}
    {{- if not .Values.redisSecret.eso.secretStore.name -}}
      {{- fail "redisSecret.eso.secretStore.name is required when redisSecret.eso.enabled is true" -}}
    {{- end -}}
    {{- if not .Values.redisSecret.eso.remoteRefKey -}}
      {{- fail "redisSecret.eso.remoteRefKey is required when redisSecret.eso.enabled is true" -}}
    {{- end -}}
    {{- if and .Values.validation.validateSsmPaths (not (hasPrefix "/" .Values.redisSecret.eso.remoteRefKey)) -}}
      {{- fail (printf "redisSecret.eso.remoteRefKey %q must start with '/' when validation.validateSsmPaths is true" .Values.redisSecret.eso.remoteRefKey) -}}
    {{- end -}}
    {{- if ne .Values.dawarich.redis.existingSecret (include "dawarich-wrapper.redisSecretName" .) -}}
      {{- fail (printf "dawarich.redis.existingSecret (%q) must match %q" .Values.dawarich.redis.existingSecret (include "dawarich-wrapper.redisSecretName" .)) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 5. Validate credentialsSecret (ESO vs pre-existing Secret) */}}
{{- if and .Values.credentialsSecret.existingSecret .Values.credentialsSecret.eso.enabled -}}
{{- fail "credentialsSecret.existingSecret and credentialsSecret.eso.enabled are mutually exclusive; set only one" -}}
{{- end -}}
{{- if .Values.credentialsSecret.eso.enabled -}}
  {{- if not .Values.credentialsSecret.eso.secretStore.name -}}
    {{- fail "credentialsSecret.eso.secretStore.name is required when credentialsSecret.eso.enabled is true" -}}
  {{- end -}}
  {{- if not .Values.credentialsSecret.eso.data -}}
    {{- fail "credentialsSecret.eso.data must map at least one secret key when credentialsSecret.eso.enabled is true" -}}
  {{- end -}}
  {{- if .Values.validation.validateSsmPaths -}}
    {{- range $k, $v := .Values.credentialsSecret.eso.data -}}
      {{- if not (hasPrefix "/" $v) -}}
        {{- fail (printf "credentialsSecret.eso.data.%s remoteRef key %q must start with '/' when validation.validateSsmPaths is true" $k $v) -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
  {{- if ne .Values.dawarich.existingEnvSecret (include "dawarich-wrapper.credentialsSecretName" .) -}}
    {{- fail (printf "dawarich.existingEnvSecret (%q) must match %q" .Values.dawarich.existingEnvSecret (include "dawarich-wrapper.credentialsSecretName" .)) -}}
  {{- end -}}
{{- end -}}

{{/* 6. Validate CNPG Database wiring */}}
{{- if .Values.cnpgDatabase.enabled -}}
  {{- if not .Values.cnpgDatabase.imageName -}}
    {{- fail "cnpgDatabase.imageName is required (Dawarich requires a PostGIS-enabled PostgreSQL 17+ image)" -}}
  {{- end -}}
  {{- $expectedSecret := printf "%s-app" (include "dawarich-wrapper.cnpgClusterName" .) -}}
  {{- if ne .Values.dawarich.postgresql.auth.existingSecret $expectedSecret -}}
    {{- fail (printf "dawarich.postgresql.auth.existingSecret (%q) must match CNPG app secret %q" .Values.dawarich.postgresql.auth.existingSecret $expectedSecret) -}}
  {{- end -}}
  {{- $expectedHost := printf "%s-rw" (include "dawarich-wrapper.cnpgClusterName" .) -}}
  {{- if ne .Values.dawarich.postgresql.host $expectedHost -}}
    {{- fail (printf "dawarich.postgresql.host (%q) must match CNPG read-write service %q" .Values.dawarich.postgresql.host $expectedHost) -}}
  {{- end -}}
{{- else -}}
  {{- if not .Values.dawarich.postgresql.auth.existingSecret -}}
    {{- fail "dawarich.postgresql.auth.existingSecret is required when cnpgDatabase.enabled is false" -}}
  {{- end -}}
{{- end -}}

{{/* 7. Validate Traefik IngressRoute & Cert-Manager Certificate */}}
{{- if .Values.traefik.ingressRoute.enabled -}}
  {{- if not .Values.traefik.ingressRoute.domain -}}
    {{- fail "traefik.ingressRoute.domain is required when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
  {{- if and .Values.traefik.ingressRoute.tls.enabled .Values.traefik.ingressRoute.tls.createCertificate -}}
    {{- if not .Values.traefik.ingressRoute.issuer -}}
      {{- fail "traefik.ingressRoute.issuer is required when traefik.ingressRoute.tls.createCertificate is true" -}}
    {{- end -}}
  {{- end -}}
  {{- if not (has .Values.traefik.ingressRoute.domain .Values.dawarich.dawarich.hosts) -}}
    {{- fail (printf "dawarich.dawarich.hosts must include traefik.ingressRoute.domain (%q) so Rails APPLICATION_HOSTS permits requests" .Values.traefik.ingressRoute.domain) -}}
  {{- end -}}
  {{- if and .Values.traefik.ingressRoute.tls.enabled (ne .Values.dawarich.env.applicationProtocol "https") -}}
    {{- fail "dawarich.env.applicationProtocol must be 'https' when traefik.ingressRoute.tls.enabled is true" -}}
  {{- end -}}
  {{- if not .Values.dawarich.env.domain -}}
    {{- fail "dawarich.env.domain is required in production so Dawarich can build absolute URLs" -}}
  {{- end -}}
{{- end -}}

{{/* 8. Validate upstream ingress is disabled when Traefik IngressRoute is enabled */}}
{{- if and .Values.traefik.ingressRoute.enabled .Values.dawarich.ingress.enabled -}}
{{- fail "dawarich.ingress.enabled must be false when traefik.ingressRoute.enabled is true" -}}
{{- end -}}

{{/* 9. Validate image tag pinning */}}
{{- $tag := .Values.dawarich.image.tag | default .Chart.AppVersion -}}
{{- if and (eq $tag "latest") (not .Values.validation.allowLatestTag) -}}
{{- fail "Mutable image tag 'latest' is disallowed by default; pin an explicit release tag or set validation.allowLatestTag=true" -}}
{{- end -}}

{{/* 10. Validate OIDC configuration */}}
{{- if .Values.dawarich.env.oidcIssuer -}}
  {{- if not (or (hasPrefix "https://" .Values.dawarich.env.oidcIssuer) (hasPrefix "http://" .Values.dawarich.env.oidcIssuer)) -}}
    {{- fail (printf "dawarich.env.oidcIssuer %q must start with https:// or http://" .Values.dawarich.env.oidcIssuer) -}}
  {{- end -}}
  {{- if .Values.credentialsSecret.eso.enabled -}}
    {{- if not (hasKey .Values.credentialsSecret.eso.data "OIDC_CLIENT_ID") -}}
      {{- fail "credentialsSecret.eso.data must include OIDC_CLIENT_ID when dawarich.env.oidcIssuer is set" -}}
    {{- end -}}
    {{- if not (hasKey .Values.credentialsSecret.eso.data "OIDC_CLIENT_SECRET") -}}
      {{- fail "credentialsSecret.eso.data must include OIDC_CLIENT_SECRET when dawarich.env.oidcIssuer is set" -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 11. Validate SMTP configuration */}}
{{- if .Values.dawarich.env.smtpServer -}}
  {{- if not .Values.dawarich.env.smtpFrom -}}
    {{- fail "dawarich.env.smtpFrom is required when dawarich.env.smtpServer is set" -}}
  {{- end -}}
  {{- if not .Values.dawarich.env.domain -}}
    {{- fail "dawarich.env.domain is required when dawarich.env.smtpServer is set" -}}
  {{- end -}}
{{- end -}}

{{- end -}}
