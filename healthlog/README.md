# HealthLog Helm Chart

Helm chart for self-hosting [HealthLog](https://docs.healthlog.dev/) on Kubernetes with CloudNativePG (CNPG), External Secrets Operator (ESO), and Traefik `IngressRoute`.

## Architecture

- **Workload (`mode: all` vs `mode: split`)**:
  - `mode: all` (default): Single `Deployment` running `ghcr.io/mbombeck/healthlog` (`HEALTHLOG_PROCESS_TYPE=all`) on port `3000`, `Recreate` strategy, mounting `/var/lib/healthlog/backups`.
  - `mode: split`: Separate `<fullname>-web` (`HEALTHLOG_PROCESS_TYPE=web`, `RollingUpdate`, horizontally scalable with optional `HorizontalPodAutoscaler`, targeted by the `Service`/`IngressRoute`, no backup PVC) and `<fullname>-worker` (`HEALTHLOG_PROCESS_TYPE=worker`, `1` replica, `Recreate`, owns `/var/lib/healthlog/backups` PVC) Deployments sharing the exact same image, ConfigMap, Secret, and CNPG `DATABASE_URL`.
  - Both modes configure a 10-minute `startupProbe` for Prisma migrations and `terminationGracePeriodSeconds: 45`.
- **Database**: CloudNativePG (`postgresql.cnpg.io/v1` `Cluster`) enabled by default; `DATABASE_URL` is automatically wired from `<cluster-name>-app` (`uri` key).
- **Non-sensitive configuration**: Stored in a `ConfigMap` (`config` + `configMap.data`), or supplied via a pre-existing `ConfigMap` (`configMap.existingName`).
- **Sensitive configuration**: Never accepted in `values.yaml`. Must be supplied via either:
  - External Secrets Operator (`secrets.eso.enabled: true`, defaulting to `ClusterSecretStore/aws-use1-parameter-store-cluster-secret-store`), or
  - A pre-existing Kubernetes `Secret` (`secrets.existingSecret: "<name>"` with `secrets.eso.enabled: false`).
- **Ingress**: Traefik `IngressRoute` (`traefik.io/v1alpha1`) defaulting to `healthlog.intra.soernet.ca` with cert-manager TLS certificate (`letsencrypt-prod-cluster-issuer`) and `responseForwarding.flushInterval: 1ms` for SSE streaming.
- **Backups**: PersistentVolumeClaim mounted at `/var/lib/healthlog/backups` for nightly and pre-migration database dumps.

## Required AWS SSM Parameters (Default ESO Mode)

| Env Var | Default SSM Parameter Path | Format |
| --- | --- | --- |
| `ENCRYPTION_KEY` | `/k3s-homelab/healthlog/credentials/encryption_key` | 64 hex chars (`openssl rand -hex 32`) |
| `API_TOKEN_HMAC_KEY` | `/k3s-homelab/healthlog/credentials/api_token_hmac_key` | 64 hex chars (`openssl rand -hex 32`) |
| `OIDC_CLIENT_ID` | `/k3s-homelab/healthlog/oauth/client_id` | AWS Cognito App Client ID (when `config.oidc.enabled: true`) |
| `OIDC_CLIENT_SECRET` | `/k3s-homelab/healthlog/oauth/client_secret` | AWS Cognito App Client Secret (when `config.oidc.enabled: true`) |
| `BACKUP_S3_ACCESS_KEY` | `/k3s-homelab/healthlog/s3/access_key` | IAM access key for `pt-healthlog-data` (when `config.backupS3.enabled: true`) |
| `BACKUP_S3_SECRET_KEY` | `/k3s-homelab/healthlog/s3/secret_key` | IAM secret key for `pt-healthlog-data` (when `config.backupS3.enabled: true`) |
| `BACKUP_ENCRYPTION_KEY` | `/k3s-homelab/healthlog/s3/backup_encryption_key` | Separate 64-hex-char AES-256-GCM key for off-host backups |
| `SMTP_USER` | `/k3s-homelab/healthlog/smtp/username` | SendGrid SMTP username (`apikey`) |
| `SMTP_PASS` | `/k3s-homelab/healthlog/smtp/password` | SendGrid API key |
| `MAXMIND_LICENSE_KEY` | `/k3s-homelab/healthlog/geolite2/maxmind_license_key` | MaxMind GeoLite2 license key for offline IP geolocation |

Additional optional sensitive environment variables (e.g., `OIDC_CLIENT_ID`, `OIDC_CLIENT_SECRET`, `SMTP_USER`, `SMTP_PASS`, `BACKUP_S3_ACCESS_KEY`, `BACKUP_S3_SECRET_KEY`, `BACKUP_ENCRYPTION_KEY`) can be mapped under `secrets.eso.data`.

## Rendering & Validation

```bash
helm lint ./healthlog --strict
helm unittest ./healthlog
helm template healthlog ./healthlog -n healthlog
```

## Runtime Verification (after deployment)

```bash
helm test healthlog -n healthlog
```
