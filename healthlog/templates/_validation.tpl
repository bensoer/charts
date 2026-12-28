{{/*
Chart-wide configuration validation.
Included once from deployment.yaml so all checks run on helm template / lint / install.
*/}}
{{- define "healthlog.validate" -}}

{{/* 1. Validate sensitive configuration source (ESO vs pre-existing Secret) */}}
{{- if and .Values.secrets.existingSecret .Values.secrets.eso.enabled -}}
{{- fail "secrets.existingSecret and secrets.eso.enabled are mutually exclusive; set only one" -}}
{{- end -}}
{{- if and (not .Values.secrets.existingSecret) (not .Values.secrets.eso.enabled) -}}
{{- fail "Sensitive configuration is required: set either secrets.eso.enabled=true or secrets.existingSecret=<secret-name>. Sensitive values cannot be set directly in values.yaml." -}}
{{- end -}}

{{- if .Values.secrets.eso.enabled -}}
  {{- if not .Values.secrets.eso.secretStore.name -}}
    {{- fail "secrets.eso.secretStore.name is required when secrets.eso.enabled is true" -}}
  {{- end -}}
  {{- if not .Values.secrets.eso.secretStore.kind -}}
    {{- fail "secrets.eso.secretStore.kind is required when secrets.eso.enabled is true" -}}
  {{- end -}}
  {{- if not .Values.secrets.eso.data -}}
    {{- fail "secrets.eso.data must map at least ENCRYPTION_KEY (or ENCRYPTION_KEYS) and API_TOKEN_HMAC_KEY when secrets.eso.enabled is true" -}}
  {{- end -}}
  {{- $hasEncKey := or (hasKey .Values.secrets.eso.data "ENCRYPTION_KEY") (hasKey .Values.secrets.eso.data "ENCRYPTION_KEYS") -}}
  {{- if not $hasEncKey -}}
    {{- fail "secrets.eso.data must include ENCRYPTION_KEY or ENCRYPTION_KEYS (required by HealthLog at startup)" -}}
  {{- end -}}
  {{- if not (hasKey .Values.secrets.eso.data "API_TOKEN_HMAC_KEY") -}}
    {{- fail "secrets.eso.data must include API_TOKEN_HMAC_KEY (required by HealthLog at startup)" -}}
  {{- end -}}
  {{- if and (not .Values.cnpgDatabase.enabled) (not (hasKey .Values.secrets.eso.data "DATABASE_URL")) -}}
    {{- fail "secrets.eso.data must include DATABASE_URL when cnpgDatabase.enabled is false" -}}
  {{- end -}}
  {{- if .Values.secrets.eso.validateSsmPaths -}}
    {{- range $k, $v := .Values.secrets.eso.data -}}
      {{- if not (hasPrefix "/" $v) -}}
        {{- fail (printf "secrets.eso.data.%s remoteRef key %q must start with '/' when secrets.eso.validateSsmPaths is true" $k $v) -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 2. Validate Traefik IngressRoute & Certificate configuration */}}
{{- if .Values.traefik.ingressRoute.enabled -}}
  {{- if not .Values.traefik.ingressRoute.domain -}}
    {{- fail "traefik.ingressRoute.domain is required when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
  {{- if and .Values.traefik.ingressRoute.tls.enabled .Values.traefik.ingressRoute.tls.createCertificate -}}
    {{- if not .Values.traefik.ingressRoute.issuer -}}
      {{- fail "traefik.ingressRoute.issuer is required when traefik.ingressRoute.tls.createCertificate is true" -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 3. Validate ConfigMap configuration and forbid sensitive keys in ConfigMap */}}
{{- if and .Values.configMap.existingName (gt (len .Values.configMap.data) 0) -}}
{{- fail "configMap.existingName and configMap.data are mutually exclusive; remove configMap.data when using a pre-existing ConfigMap" -}}
{{- end -}}

{{- $sensitiveExact := list
  "DATABASE_URL"
  "POSTGRES_PASSWORD"
  "ENCRYPTION_KEY"
  "ENCRYPTION_KEYS"
  "API_TOKEN_HMAC_KEY"
  "APNS_KEY"
  "APNS_KEY_B64"
  "BACKUP_ENCRYPTION_KEY"
  "BACKUP_ENCRYPTION_PREVIOUS_KEYS"
  "MAXMIND_LICENSE_KEY"
  "VAPID_PRIVATE_KEY"
  "WALLET_APPLE_CERT_B64"
  "WALLET_APPLE_KEY_B64"
  "WALLET_APPLE_KEY_PASSPHRASE"
  "SMTP_USER"
  "SMTP_PASS"
  "LOKI_USERNAME"
  "LOKI_PASSWORD"
  "OIDC_CLIENT_ID"
  "OIDC_CLIENT_SECRET"
  "OURA_CLIENT_ID"
  "OURA_CLIENT_SECRET"
  "POLAR_CLIENT_ID"
  "POLAR_CLIENT_SECRET"
  "STRAVA_CLIENT_ID"
  "STRAVA_CLIENT_SECRET"
-}}
{{- $sensitiveRegex := "(^|_)(SECRET|PASSWORD|PASS|PRIVATE_KEY|ACCESS_KEY|SECRET_KEY|KEY_B64|LICENSE_KEY|PASSPHRASE|HMAC_KEY|CLIENT_SECRET)$" -}}
{{- range $k, $_ := .Values.configMap.data -}}
  {{- $upper := upper $k -}}
  {{- if or (has $upper $sensitiveExact) (regexMatch $sensitiveRegex $upper) -}}
    {{- fail (printf "Sensitive key %q cannot be set in configMap.data; supply it via secrets.existingSecret or secrets.eso.data instead" $k) -}}
  {{- end -}}
{{- end -}}

{{- if and (not .Values.configMap.existingName) (not (include "healthlog.appUrl" .)) -}}
{{- fail "config.appUrl is required when traefik.ingressRoute.enabled is false and configMap.existingName is not set" -}}
{{- end -}}

{{/* 4. Validate deployment mode (all vs split) and scaling constraints */}}
{{- if eq .Values.mode "all" -}}
  {{- if .Values.web.autoscaling.enabled -}}
    {{- fail "web.autoscaling.enabled requires mode=split; all mode bundles the pg-boss worker and RWO backup PVC in one pod" -}}
  {{- end -}}
  {{- if and (gt (int .Values.replicaCount) 1) .Values.persistence.enabled (eq .Values.persistence.accessMode "ReadWriteOnce") -}}
    {{- fail "replicaCount > 1 in mode=all is not supported with a ReadWriteOnce backup PVC; use mode=split to scale web replicas" -}}
  {{- end -}}
{{- else if eq .Values.mode "split" -}}
  {{- if and (gt (int .Values.worker.replicaCount) 1) .Values.persistence.enabled (eq .Values.persistence.accessMode "ReadWriteOnce") -}}
    {{- fail "worker.replicaCount > 1 is not supported with a ReadWriteOnce backup PVC (HealthLog also recommends 1 worker per database)" -}}
  {{- end -}}
  {{- if and .Values.web.autoscaling.enabled (gt (int .Values.web.autoscaling.minReplicas) (int .Values.web.autoscaling.maxReplicas)) -}}
    {{- fail "web.autoscaling.minReplicas cannot exceed web.autoscaling.maxReplicas" -}}
  {{- end -}}
  {{- if hasKey .Values.configMap.data "HEALTHLOG_PROCESS_TYPE" -}}
    {{- fail "Do not set HEALTHLOG_PROCESS_TYPE in configMap.data when mode=split; it is managed per Deployment" -}}
  {{- end -}}
  {{- if and .Values.web.podDisruptionBudget.enabled (ne .Values.web.podDisruptionBudget.minAvailable nil) (ne .Values.web.podDisruptionBudget.maxUnavailable nil) -}}
    {{- fail "web.podDisruptionBudget.minAvailable and web.podDisruptionBudget.maxUnavailable are mutually exclusive" -}}
  {{- end -}}
{{- end -}}

{{/* 5. Validate supply-chain image pinning rules */}}
{{- if .Values.image.digest -}}
  {{- if not (regexMatch "^sha256:[a-f0-9]{64}$" .Values.image.digest) -}}
    {{- fail (printf "image.digest %q must match ^sha256:[a-f0-9]{64}$" .Values.image.digest) -}}
  {{- end -}}
{{- else -}}
  {{- $tag := .Values.image.tag | default .Chart.AppVersion -}}
  {{- if and (eq $tag "latest") (not .Values.image.allowLatestTag) -}}
    {{- fail "Mutable image tag 'latest' is disallowed by default; pin an explicit release tag/digest or set image.allowLatestTag=true" -}}
  {{- end -}}
{{- end -}}

{{/* 6. Validate OIDC SSO configuration */}}
{{- if .Values.config.oidc.enabled -}}
  {{- if not .Values.config.oidc.issuerUrl -}}
    {{- fail "config.oidc.issuerUrl is required when config.oidc.enabled is true" -}}
  {{- end -}}
  {{- if not (or (hasPrefix "https://" .Values.config.oidc.issuerUrl) (hasPrefix "http://" .Values.config.oidc.issuerUrl)) -}}
    {{- fail (printf "config.oidc.issuerUrl %q must start with https:// or http://" .Values.config.oidc.issuerUrl) -}}
  {{- end -}}
  {{- if .Values.secrets.eso.enabled -}}
    {{- if not (hasKey .Values.secrets.eso.data "OIDC_CLIENT_ID") -}}
      {{- fail "secrets.eso.data must include OIDC_CLIENT_ID when config.oidc.enabled and secrets.eso.enabled are true" -}}
    {{- end -}}
    {{- if not (hasKey .Values.secrets.eso.data "OIDC_CLIENT_SECRET") -}}
      {{- fail "secrets.eso.data must include OIDC_CLIENT_SECRET when config.oidc.enabled and secrets.eso.enabled are true" -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 7. Validate SMTP configuration */}}
{{- if .Values.config.smtp.enabled -}}
  {{- if not .Values.config.smtp.host -}}
    {{- fail "config.smtp.host is required when config.smtp.enabled is true" -}}
  {{- end -}}
  {{- if not .Values.config.smtp.from -}}
    {{- fail "config.smtp.from is required when config.smtp.enabled is true" -}}
  {{- end -}}
{{- end -}}

{{/* 8. Validate S3 off-host backup configuration */}}
{{- if .Values.config.backupS3.enabled -}}
  {{- if not .Values.config.backupS3.endpoint -}}
    {{- fail "config.backupS3.endpoint is required when config.backupS3.enabled is true" -}}
  {{- end -}}
  {{- if not (or (hasPrefix "https://" .Values.config.backupS3.endpoint) (hasPrefix "http://" .Values.config.backupS3.endpoint)) -}}
    {{- fail (printf "config.backupS3.endpoint %q must start with https:// or http://" .Values.config.backupS3.endpoint) -}}
  {{- end -}}
  {{- if not .Values.config.backupS3.bucket -}}
    {{- fail "config.backupS3.bucket is required when config.backupS3.enabled is true" -}}
  {{- end -}}
  {{- if .Values.secrets.eso.enabled -}}
    {{- range $reqKey := list "BACKUP_S3_ACCESS_KEY" "BACKUP_S3_SECRET_KEY" "BACKUP_ENCRYPTION_KEY" -}}
      {{- if not (hasKey $.Values.secrets.eso.data $reqKey) -}}
        {{- fail (printf "secrets.eso.data must include %s when config.backupS3.enabled and secrets.eso.enabled are true" $reqKey) -}}
      {{- end -}}
    {{- end -}}
    {{- if and (hasKey .Values.secrets.eso.data "ENCRYPTION_KEY") (eq (index .Values.secrets.eso.data "BACKUP_ENCRYPTION_KEY") (index .Values.secrets.eso.data "ENCRYPTION_KEY")) -}}
      {{- fail "secrets.eso.data.BACKUP_ENCRYPTION_KEY must not point to the same secret as ENCRYPTION_KEY" -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{- end -}}
