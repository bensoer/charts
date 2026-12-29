{{/*
Chart-wide configuration validation.
Included once from deployment.yaml so all checks run on helm template / lint / install / unittest.
*/}}
{{- define "photon.validate" -}}

{{/* 1. Validate sensitive configuration source (ESO vs pre-existing Secret) */}}
{{- if and .Values.secrets.existingSecret .Values.secrets.eso.enabled -}}
{{- fail "secrets.existingSecret and secrets.eso.enabled are mutually exclusive; set only one" -}}
{{- end -}}
{{- if .Values.secrets.eso.enabled -}}
  {{- if not .Values.secrets.eso.secretStore.name -}}
    {{- fail "secrets.eso.secretStore.name is required when secrets.eso.enabled is true" -}}
  {{- end -}}
  {{- if not .Values.secrets.eso.secretStore.kind -}}
    {{- fail "secrets.eso.secretStore.kind is required when secrets.eso.enabled is true" -}}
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

{{/* 2. Validate ConfigMap configuration and forbid sensitive keys in ConfigMap */}}
{{- if and .Values.configMap.existingName (gt (len .Values.configMap.data) 0) -}}
{{- fail "configMap.existingName and configMap.data are mutually exclusive; remove configMap.data when using a pre-existing ConfigMap" -}}
{{- end -}}

{{- $sensitiveExact := list
  "APPRISE_URLS"
  "API_KEY"
  "SECRET_KEY"
-}}
{{- $sensitiveRegex := "(^|_)(SECRET|PASSWORD|PASS|TOKEN|PRIVATE_KEY|ACCESS_KEY|SECRET_KEY|API_KEY|URLS)$" -}}
{{- range $k, $_ := .Values.configMap.data -}}
  {{- $upper := upper $k -}}
  {{- if or (has $upper $sensitiveExact) (regexMatch $sensitiveRegex $upper) -}}
    {{- fail (printf "Sensitive key %q cannot be set in configMap.data; supply it via secrets.existingSecret or secrets.eso.data instead" $k) -}}
  {{- end -}}
{{- end -}}

{{/* 3. Validate Photon configuration values */}}
{{- $importMode := lower (default "db" (index .Values.configMap.data "IMPORT_MODE")) -}}
{{- if not (has $importMode (list "db" "jsonl")) -}}
  {{- fail (printf "configMap.data.IMPORT_MODE %q must be 'db' or 'jsonl'" $importMode) -}}
{{- end -}}

{{- $updateStrategy := upper (default "SEQUENTIAL" (index .Values.configMap.data "UPDATE_STRATEGY")) -}}
{{- if not (has $updateStrategy (list "PARALLEL" "SEQUENTIAL" "DISABLED")) -}}
  {{- fail (printf "configMap.data.UPDATE_STRATEGY %q must be 'PARALLEL', 'SEQUENTIAL', or 'DISABLED'" $updateStrategy) -}}
{{- end -}}

{{- $logLevel := upper (default "INFO" (index .Values.configMap.data "LOG_LEVEL")) -}}
{{- if not (has $logLevel (list "DEBUG" "INFO" "ERROR")) -}}
  {{- fail (printf "configMap.data.LOG_LEVEL %q must be 'DEBUG', 'INFO', or 'ERROR'" $logLevel) -}}
{{- end -}}

{{/* 4. Validate replicaCount vs RWO PVC */}}
{{- if and (gt (int .Values.replicaCount) 1) .Values.persistence.enabled (eq .Values.persistence.accessMode "ReadWriteOnce") -}}
{{- fail "replicaCount > 1 is not supported with a ReadWriteOnce /photon/data PVC" -}}
{{- end -}}

{{/* 5. Validate Traefik IngressRoute & Certificate */}}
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

{{/* 6. Validate image tag pinning */}}
{{- $tag := .Values.image.tag | default .Chart.AppVersion -}}
{{- if and (eq $tag "latest") (not .Values.validation.allowLatestTag) -}}
{{- fail "Mutable image tag 'latest' is disallowed by default; pin an explicit release tag or set validation.allowLatestTag=true" -}}
{{- end -}}

{{- end -}}
