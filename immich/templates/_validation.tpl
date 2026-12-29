{{/*
Chart-wide configuration and Security Hardening validation.
Included from validate.yaml so all checks run on helm template / lint / install / unittest.
*/}}
{{- define "immich-wrapper.validate" -}}

{{- $immichCfg := .Values.immich.immich.configuration | default dict -}}
{{- $oauthCfg := index $immichCfg "oauth" | default dict -}}
{{- $notifCfg := index $immichCfg "notifications" | default dict -}}
{{- $smtpCfg := index $notifCfg "smtp" | default dict -}}
{{- $smtpTransport := index $smtpCfg "transport" | default dict -}}
{{- $appriseCfg := index $notifCfg "apprise" | default dict -}}

{{/* 1. Forbid inline secrets in immich.immich.configuration (ConfigMap) */}}
{{- if and (hasKey $oauthCfg "clientId") (ne (toString (index $oauthCfg "clientId")) "") -}}
{{- fail "immich.immich.configuration.oauth.clientId must not be set inline in values.yaml; provide IMMICH_CONFIG_OAUTH_CLIENT_ID via credentialsSecret.eso.data" -}}
{{- end -}}
{{- if and (hasKey $oauthCfg "clientSecret") (ne (toString (index $oauthCfg "clientSecret")) "") -}}
{{- fail "immich.immich.configuration.oauth.clientSecret must not be set inline in values.yaml; provide IMMICH_CONFIG_OAUTH_CLIENT_SECRET via credentialsSecret.eso.data" -}}
{{- end -}}
{{- if and (hasKey $smtpTransport "password") (ne (toString (index $smtpTransport "password")) "") -}}
{{- fail "immich.immich.configuration.notifications.smtp.transport.password must not be set inline in values.yaml; provide IMMICH_CONFIG_NOTIFICATIONS_SMTP_TRANSPORT_PASSWORD via credentialsSecret.eso.data" -}}
{{- end -}}
{{- if and (hasKey $appriseCfg "password") (ne (toString (index $appriseCfg "password")) "") -}}
{{- fail "immich.immich.configuration.notifications.apprise.password must not be set inline in values.yaml; provide it via credentialsSecret.eso.data" -}}
{{- end -}}

{{/* 2. Forbid inline plaintext secrets in container env maps */}}
{{- $sensitiveRegex := "(^|_)(SECRET|PASSWORD|PASS|PRIVATE_KEY|ACCESS_KEY|SECRET_KEY|API_KEY|CLIENT_SECRET|CLIENT_ID)$" -}}
{{- $rootEnv := (((.Values.immich.controllers).main).containers).main.env | default dict -}}
{{- range $k, $v := $rootEnv -}}
  {{- if and (kindIs "string" $v) (ne $v "") (regexMatch $sensitiveRegex (upper $k)) -}}
    {{- fail (printf "Sensitive env var %q must not be set as a plaintext string in immich.controllers.main.containers.main.env; use secretKeyRef or credentialsSecret.eso.data" $k) -}}
  {{- end -}}
{{- end -}}
{{- $serverEnv := (((.Values.immich.server.controllers).main).containers).main.env | default dict -}}
{{- range $k, $v := $serverEnv -}}
  {{- if and (kindIs "string" $v) (ne $v "") (or (eq (upper $k) "DB_URL") (regexMatch $sensitiveRegex (upper $k))) -}}
    {{- fail (printf "Sensitive env var %q must not be set as a plaintext string in immich.server.controllers.main.containers.main.env; use secretKeyRef or credentialsSecret.eso.data" $k) -}}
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
  {{- if index $oauthCfg "enabled" -}}
    {{- if not (hasKey .Values.credentialsSecret.eso.data "IMMICH_CONFIG_OAUTH_CLIENT_ID") -}}
      {{- fail "credentialsSecret.eso.data must include IMMICH_CONFIG_OAUTH_CLIENT_ID when OAuth is enabled" -}}
    {{- end -}}
    {{- if not (hasKey .Values.credentialsSecret.eso.data "IMMICH_CONFIG_OAUTH_CLIENT_SECRET") -}}
      {{- fail "credentialsSecret.eso.data must include IMMICH_CONFIG_OAUTH_CLIENT_SECRET when OAuth is enabled" -}}
    {{- end -}}
  {{- end -}}
  {{- if index $smtpCfg "enabled" -}}
    {{- if not (hasKey .Values.credentialsSecret.eso.data "IMMICH_CONFIG_NOTIFICATIONS_SMTP_TRANSPORT_PASSWORD") -}}
      {{- fail "credentialsSecret.eso.data must include IMMICH_CONFIG_NOTIFICATIONS_SMTP_TRANSPORT_PASSWORD when SMTP is enabled" -}}
    {{- end -}}
  {{- end -}}
  {{- if .Values.validation.validateSsmPaths -}}
    {{- range $k, $v := .Values.credentialsSecret.eso.data -}}
      {{- if not (hasPrefix "/" $v) -}}
        {{- fail (printf "credentialsSecret.eso.data.%s remoteRef key %q must start with '/' when validation.validateSsmPaths is true" $k $v) -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 4. Validate library SMB PVC wiring */}}
{{- if .Values.libraryPersistence.enabled -}}
  {{- $expectedPvc := include "immich-wrapper.libraryPvcName" . -}}
  {{- if ne .Values.immich.immich.persistence.library.existingClaim $expectedPvc -}}
    {{- fail (printf "immich.immich.persistence.library.existingClaim (%q) must match libraryPersistence PVC name %q" .Values.immich.immich.persistence.library.existingClaim $expectedPvc) -}}
  {{- end -}}
{{- end -}}

{{/* 5. Validate CNPG Postgres wiring & non-superuser requirement */}}
{{- if .Values.cnpgDatabase.enabled -}}
  {{- if .Values.cnpgDatabase.enableSuperuserAccess -}}
    {{- fail "cnpgDatabase.enableSuperuserAccess must be false (least-privilege database role)" -}}
  {{- end -}}
  {{- $expectedDbSecret := printf "%s-app" (include "immich-wrapper.cnpgClusterName" .) -}}
  {{- $dbUrl := index $serverEnv "DB_URL" | default dict -}}
  {{- $dbSecretName := (($dbUrl).valueFrom).secretKeyRef.name | default "" -}}
  {{- if ne $dbSecretName $expectedDbSecret -}}
    {{- fail (printf "immich.server.controllers.main.containers.main.env.DB_URL.valueFrom.secretKeyRef.name (%q) must match CNPG app secret %q" $dbSecretName $expectedDbSecret) -}}
  {{- end -}}
{{- end -}}

{{/* 6. Enforce Security Hardening */}}
{{- if .Values.validation.enforceHardening -}}
  {{- if eq .Values.immich.immich.configurationKind "Secret" -}}
    {{- fail "immich.immich.configurationKind must be 'ConfigMap' when validation.enforceHardening is true (secrets belong in ESO ExternalSecret, not inline configuration)" -}}
  {{- end -}}
  {{- if index $smtpTransport "ignoreCert" -}}
    {{- fail "immich.immich.configuration.notifications.smtp.transport.ignoreCert must be false when validation.enforceHardening is true" -}}
  {{- end -}}
  {{- if .Values.immich.server.defaultPodOptions.automountServiceAccountToken -}}
    {{- fail "immich.server.defaultPodOptions.automountServiceAccountToken must be false when validation.enforceHardening is true" -}}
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
  {{- if (((.Values.immich.server).ingress).main).enabled -}}
    {{- fail "immich.server.ingress.main.enabled must be false when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
{{- end -}}

{{/* 8. Validate image tag pinning */}}
{{- $tag := (((.Values.immich.controllers).main).containers).main.image.tag | default .Chart.AppVersion -}}
{{- if and (eq $tag "latest") (not .Values.validation.allowLatestTag) -}}
{{- fail "Mutable image tag 'latest' is disallowed by default; pin an explicit release tag or set validation.allowLatestTag=true" -}}
{{- end -}}

{{- end -}}
