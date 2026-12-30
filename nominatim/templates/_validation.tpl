{{/*
Chart-wide configuration validation.
Included once from deployment.yaml so all checks run on helm template / lint / install / unittest.
*/}}
{{- define "nominatim.validate" -}}

{{/* 1. Validate sensitive configuration source (ESO vs pre-existing Secret) */}}
{{- if and .Values.secrets.existingSecret .Values.secrets.eso.enabled -}}
{{- fail "secrets.existingSecret and secrets.eso.enabled are mutually exclusive; set only one" -}}
{{- end -}}
{{- if .Values.secrets.eso.enabled -}}
  {{- if not .Values.secrets.eso.secretStore.name -}}
    {{- fail "secrets.eso.secretStore.name is required when secrets.eso.enabled is true" -}}
  {{- end -}}
  {{- if not .Values.secrets.eso.data -}}
    {{- fail "secrets.eso.data must map at least one secret key when secrets.eso.enabled is true" -}}
  {{- end -}}
  {{- if .Values.validation.validateSsmPaths -}}
    {{- range $k, $v := .Values.secrets.eso.data -}}
      {{- if not (hasPrefix "/" $v) -}}
        {{- fail (printf "secrets.eso.data.%s remoteRef key %q must start with '/' when validation.validateSsmPaths is true" $k $v) -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 2. Validate ConfigMap configuration and forbid sensitive keys */}}
{{- if and .Values.configMap.existingName (gt (len .Values.configMap.data) 0) -}}
{{- fail "configMap.existingName and configMap.data are mutually exclusive; remove configMap.data when using a pre-existing ConfigMap" -}}
{{- end -}}

{{- $sensitiveExact := list
  "NOMINATIM_DATABASE_DSN"
  "NOMINATIM_PASSWORD"
  "POSTGRES_PASSWORD"
  "PGPASSWORD"
  "DATABASE_URL"
-}}
{{- $sensitiveRegex := "(^|_)(SECRET|PASSWORD|PASS|TOKEN|DSN|PRIVATE_KEY|ACCESS_KEY|SECRET_KEY|API_KEY)$" -}}
{{- range $k, $_ := .Values.configMap.data -}}
  {{- $upper := upper $k -}}
  {{- if or (has $upper $sensitiveExact) (regexMatch $sensitiveRegex $upper) -}}
    {{- fail (printf "Sensitive key %q cannot be set in configMap.data; supply it via secrets.existingSecret or secrets.eso.data instead" $k) -}}
  {{- end -}}
{{- end -}}

{{/* 3. Validate PBF_URLS / PBF_URL */}}
{{- $pbfUrls := index .Values.configMap.data "PBF_URLS" | default "" -}}
{{- $pbfUrl := index .Values.configMap.data "PBF_URL" | default "" -}}
{{- if and (not .Values.configMap.existingName) (not $pbfUrls) (not $pbfUrl) -}}
  {{- fail "configMap.data.PBF_URLS or configMap.data.PBF_URL is required when configMap.existingName is not set" -}}
{{- end -}}
{{- if $pbfUrl -}}
  {{- if not (or (hasPrefix "https://" $pbfUrl) (hasPrefix "http://" $pbfUrl)) -}}
    {{- fail (printf "configMap.data.PBF_URL %q must start with https:// or http://" $pbfUrl) -}}
  {{- end -}}
{{- end -}}
{{- if $pbfUrls -}}
  {{- range $u := splitList "," $pbfUrls -}}
    {{- $trimmed := trim $u -}}
    {{- if and $trimmed (not (or (hasPrefix "https://" $trimmed) (hasPrefix "http://" $trimmed))) -}}
      {{- fail (printf "configMap.data.PBF_URLS entry %q must start with https:// or http://" $trimmed) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{/* 4. Validate CNPG database configuration */}}
{{- if .Values.cnpgDatabase.enabled -}}
  {{- if not .Values.cnpgDatabase.imageName -}}
    {{- fail "cnpgDatabase.imageName is required (Nominatim requires a PostGIS-enabled PostgreSQL image)" -}}
  {{- end -}}
{{- else -}}
  {{- if and (not .Values.secrets.existingSecret) (not (hasKey .Values.secrets.eso.data "NOMINATIM_DATABASE_DSN")) -}}
    {{- fail "NOMINATIM_DATABASE_DSN must be provided via secrets when cnpgDatabase.enabled is false" -}}
  {{- end -}}
{{- end -}}

{{/* 5. Validate image tag pinning */}}
{{- $tag := .Values.image.tag | default .Chart.AppVersion -}}
{{- if and (eq $tag "latest") (not .Values.validation.allowLatestTag) -}}
{{- fail "Mutable image tag 'latest' is disallowed by default; pin an explicit release tag or set validation.allowLatestTag=true" -}}
{{- end -}}

{{- end -}}
