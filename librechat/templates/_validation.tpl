{{/*
Chart-wide configuration and Security Hardening validation for LibreChat.
Included from validate.yaml so all checks run on helm template / lint / install / unittest.
*/}}
{{- define "librechat.validate" -}}

{{/* 1. Forbid sensitive keys in librechat.librechat.configEnv (ConfigMap) */}}
{{- $sensitiveExact := list
  "CREDS_KEY"
  "CREDS_IV"
  "JWT_SECRET"
  "JWT_REFRESH_SECRET"
  "MEILI_MASTER_KEY"
  "OPENROUTER_KEY"
  "OPENAI_API_KEY"
  "RAG_OPENAI_API_KEY"
  "EMAIL_PASSWORD"
  "AWS_ACCESS_KEY_ID"
  "AWS_SECRET_ACCESS_KEY"
  "MONGO_URI"
  "REDIS_PASSWORD"
  "POSTGRES_PASSWORD"
  "MCP_GITHUB_TOKEN"
  "MCP_CONTEXT7_TOKEN"
  "MCP_EXA_TOKEN"
  "MCP_KANEO_API_KEY"
  "MCP_STANDARDS_WORKFLOWS_TOKEN"
  "MCP_TREK_CLIENT_SECRET"
-}}
{{- $sensitiveRegex := "(^|_)(SECRET|PASSWORD|PASS|PRIVATE_KEY|ACCESS_KEY|SECRET_KEY|API_KEY|CLIENT_SECRET|TOKEN|MASTER_KEY)$" -}}
{{- if and .Values.librechat.librechat .Values.librechat.librechat.configEnv -}}
  {{- range $k, $_ := .Values.librechat.librechat.configEnv -}}
    {{- $upper := upper $k -}}
    {{- if or (has $upper $sensitiveExact) (regexMatch $sensitiveRegex $upper) -}}
      {{- fail (printf "Sensitive key %q cannot be set in librechat.librechat.configEnv (ConfigMap); supply it via credentialsSecret.eso.data instead" $k) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 2. Validate credentialsSecret ESO configuration */}}
{{- if not .Values.credentialsSecret.eso.enabled -}}
  {{- fail "credentialsSecret.eso.enabled must be true to supply LibreChat credentials safely via External Secrets" -}}
{{- end -}}
{{- if .Values.credentialsSecret.eso.enabled -}}
  {{- if not .Values.credentialsSecret.eso.secretStore.name -}}
    {{- fail "credentialsSecret.eso.secretStore.name is required when credentialsSecret.eso.enabled is true" -}}
  {{- end -}}
  {{- range $reqKey := list "CREDS_KEY" "CREDS_IV" "JWT_SECRET" "JWT_REFRESH_SECRET" "MEILI_MASTER_KEY" -}}
    {{- if not (hasKey $.Values.credentialsSecret.eso.data $reqKey) -}}
      {{- fail (printf "credentialsSecret.eso.data must include %s" $reqKey) -}}
    {{- end -}}
  {{- end -}}
  {{- if .Values.validation.validateSsmPaths -}}
    {{- range $k, $v := .Values.credentialsSecret.eso.data -}}
      {{- if not (hasPrefix "/" $v) -}}
        {{- fail (printf "credentialsSecret.eso.data.%s remoteRef key %q must start with '/' when validation.validateSsmPaths is true" $k $v) -}}
      {{- end -}}
    {{- end -}}
    {{- range $sName, $sKeys := .Values.credentialsSecret.eso.subchartSecrets -}}
      {{- range $k, $v := $sKeys -}}
        {{- if not (hasPrefix "/" $v) -}}
          {{- fail (printf "credentialsSecret.eso.subchartSecrets.%s.%s remoteRef key %q must start with '/' when validation.validateSsmPaths is true" $sName $k $v) -}}
        {{- end -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 3. Validate configEnv string-typed numeric/boolean values */}}
{{- if and .Values.librechat.librechat .Values.librechat.librechat.configEnv -}}
  {{- with .Values.librechat.librechat.configEnv.EMAIL_PORT -}}
    {{- if not (regexMatch "^[0-9]+$" .) -}}
      {{- fail (printf "librechat.librechat.configEnv.EMAIL_PORT (%q) must be a numeric port string" .) -}}
    {{- end -}}
  {{- end -}}
  {{- with .Values.librechat.librechat.configEnv.ALLOW_REGISTRATION -}}
    {{- if not (or (eq . "true") (eq . "false")) -}}
      {{- fail (printf "librechat.librechat.configEnv.ALLOW_REGISTRATION (%q) must be \"true\" or \"false\"" .) -}}
    {{- end -}}
  {{- end -}}
  {{- with .Values.librechat.librechat.configEnv.ALLOW_PASSWORD_RESET -}}
    {{- if not (or (eq . "true") (eq . "false")) -}}
      {{- fail (printf "librechat.librechat.configEnv.ALLOW_PASSWORD_RESET (%q) must be \"true\" or \"false\"" .) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 4. Validate CNPG Postgres vs bundled RAG postgresql subchart */}}
{{- if .Values.cnpgDatabase.enabled -}}
  {{- $rag := index .Values.librechat "librechat-rag-api" -}}
  {{- if and $rag $rag.postgresql $rag.postgresql.enabled -}}
    {{- fail "librechat.librechat-rag-api.postgresql.enabled must be false when cnpgDatabase.enabled is true" -}}
  {{- end -}}
{{- end -}}

{{/* 5. Validate Traefik IngressRoute & Cert-Manager Certificate */}}
{{- if .Values.traefik.ingressRoute.enabled -}}
  {{- if not .Values.traefik.ingressRoute.domain -}}
    {{- fail "traefik.ingressRoute.domain is required when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
  {{- if not .Values.traefik.ingressRoute.issuer -}}
    {{- fail "traefik.ingressRoute.issuer is required when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
  {{- if and .Values.librechat.ingress .Values.librechat.ingress.enabled -}}
    {{- fail "librechat.ingress.enabled must be false when traefik.ingressRoute.enabled is true" -}}
  {{- end -}}
{{- end -}}

{{/* 6. Enforce security hardening defaults */}}
{{- if .Values.validation.enforceHardening -}}
  {{- if and .Values.librechat.librechat .Values.librechat.librechat.configEnv -}}
    {{- if eq (default "" .Values.librechat.librechat.configEnv.ALLOW_REGISTRATION) "true" -}}
      {{- fail "librechat.librechat.configEnv.ALLOW_REGISTRATION must be \"false\" when validation.enforceHardening is true" -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 7. Validate image tag pinning */}}
{{- $tag := "" -}}
{{- if .Values.librechat.image -}}
  {{- $tag = .Values.librechat.image.tag | default .Chart.AppVersion -}}
{{- else -}}
  {{- $tag = .Chart.AppVersion -}}
{{- end -}}
{{- if and (eq $tag "latest") (not .Values.validation.allowLatestTag) -}}
  {{- fail "Mutable image tag 'latest' is disallowed by default; pin an explicit release tag or set validation.allowLatestTag=true" -}}
{{- end -}}

{{- end -}}
