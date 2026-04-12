# HumHub Bitnami Container & Kubernetes Deployment

Automated deployment of [HumHub](https://www.humhub.com) (v1.18.2) on Kubernetes, following [Bitnami's](https://github.com/bitnami/containers) container and Helm chart conventions.

## Prerequisites

- Docker 20.10+
- Docker Compose v2+
- Helm 3.x or 4.x (for Kubernetes deployment)
- kubectl configured with a running cluster (minikube recommended for testing)
- [Trivy](https://aquasecurity.github.io/trivy/) (for vulnerability scanning)

Verify everything is installed:

```bash
./scripts/00-check-prerequisites.sh
```

## Operation Modes

This project supports two ways to operate:

- **Manual**  - follow the commands in each section below, copy-paste into your terminal
- **Automated**  - run the numbered scripts in `scripts/` which execute the same steps with progress output and health checks

| Step | Manual | Automated |
|------|--------|-----------|
| Check prerequisites | (see list above) | `./scripts/00-check-prerequisites.sh` |
| Build image | `docker build ...` | `./scripts/01-build-image.sh` |
| Start (Compose) | `docker compose up -d` | `./scripts/02-compose-up.sh` |
| Stop (Compose) | `docker compose down` | `./scripts/03-compose-down.sh` |
| View logs | `docker compose logs -f` | `./scripts/04-compose-logs.sh [service]` |
| Scan image | `trivy image ...` | `./scripts/05-scan-image.sh [table\|json\|full]` |
| Deploy (Helm) | `helm install ...` | `./scripts/06-helm-deploy.sh` |
| Undeploy (Helm) | `helm uninstall ...` | `./scripts/07-helm-undeploy.sh` |
| Status (Helm) | `helm status ...` | `./scripts/08-helm-status.sh` |
| Package deliverables | `tar -czf ...` | `./scripts/09-package.sh [output-dir]` |
| Full cleanup | (see Cleanup section) | `./scripts/99-cleanup.sh` |

Scripts accept configuration via environment variables (see each script header). Example:

```bash
HUMHUB_IMAGE_NAME=myregistry/humhub HUMHUB_IMAGE_TAG=latest ./scripts/01-build-image.sh
```

## Quick Start  - Docker Compose

The fastest way to get HumHub running locally:

```bash
cd humhub-infra/
docker compose up -d
```

This starts:
- **MariaDB 12.2.2**  - `bitnami/mariadb` (pinned by digest) with a `bitnami_humhub` database
- **HumHub**  - accessible at `http://localhost:80`

Default admin credentials: `admin` / `admin123`

### Custom Configuration

Override environment variables in `docker-compose.yml`:

| Variable | Default | Description |
|----------|---------|-------------|
| `HUMHUB_DATABASE_HOST` | `mariadb` | Database hostname |
| `HUMHUB_DATABASE_PORT_NUMBER` | `3306` | Database port |
| `HUMHUB_DATABASE_NAME` | `bitnami_humhub` | Database name |
| `HUMHUB_DATABASE_USER` | `bn_humhub` | Database user |
| `HUMHUB_DATABASE_PASSWORD` | (empty) | Database password |
| `HUMHUB_ADMIN_LOGIN` | `admin` | Admin username |
| `HUMHUB_ADMIN_PASSWORD` | (empty) | Admin password |
| `HUMHUB_ADMIN_EMAIL` | `admin@example.com` | Admin email |
| `HUMHUB_SITE_NAME` | `HumHub` | Site display name |
| `HUMHUB_SKIP_BOOTSTRAP` | `false` | Skip initial setup wizard |
| `ALLOW_EMPTY_PASSWORD` | (unset) | Allow empty passwords (dev only) |

## Building the Container Image

```bash
cd humhub-container/
docker build -t humhub:1.18.2 .
```

### Multi-Architecture Build

```bash
docker buildx build --platform linux/amd64,linux/arm64 -t your-registry/humhub:1.18.2 --push .
```

### Container Architecture

The container follows Bitnami conventions:

- **Base:** `bitnami/minideb:bookworm` (Debian 12 minimal)
- **Non-root:** Runs as UID 1001, ports 8080/8443
- **Components:** PHP 8.4, Apache 2.4, MariaDB client (from Bitnami Stacksmith tarballs)
- **HumHub:** Downloaded from `download.humhub.com`

### Directory Layout

```
/opt/bitnami/humhub/          # App root
/opt/bitnami/apache/          # Apache 2.4
/opt/bitnami/php/             # PHP 8.4
/opt/bitnami/mysql/           # MariaDB client
/opt/bitnami/scripts/         # All setup scripts
/bitnami/humhub/              # Persistence volume mount
```

### Persistence

Data persisted across container restarts (mounted at `/bitnami/humhub`):

- `uploads/`  - user-uploaded files
- `protected/config/`  - dynamic configuration
- `protected/runtime/`  - runtime cache
- `themes/`  - custom themes
- `assets/`  - generated assets

### Post-Init Hooks

Place custom scripts in `/docker-entrypoint-initdb.d/`:

- `.sh` files  - executed as shell scripts
- `.php` files  - executed with PHP CLI
- `.sql` files  - executed against the database

## Kubernetes Deployment with Helm

### Install

```bash
cd humhub-infra/humhub/

# Update dependencies (downloads MariaDB + common subcharts)
helm dependency update

# Install (minikube, OrbStack, or any K8s cluster)
# For locally built images, set image.registry="" and pullPolicy=Never
helm install humhub . \
  --set image.registry="" \
  --set image.repository=humhub \
  --set image.tag=1.18.2 \
  --set image.pullPolicy=Never \
  --set humhubAdminPassword=mypassword \
  --set mariadb.auth.password=dbpassword \
  --set mariadb.auth.rootPassword=rootpassword \
  --set mariadb.image.tag=latest
```

### Access HumHub

```bash
kubectl port-forward svc/humhub 8080:80
# Open http://127.0.0.1:8080/
```

### Key Helm Values

| Parameter | Default | Description |
|-----------|---------|-------------|
| `image.repository` | `your-registry/humhub` | Container image repository |
| `image.tag` | `1.18.2` | Container image tag |
| `humhubAdminLogin` | `admin` | Admin username |
| `humhubAdminPassword` | `""` | Admin password |
| `humhubSiteName` | `HumHub` | Site name |
| `persistence.enabled` | `true` | Enable persistent storage |
| `persistence.size` | `10Gi` | PVC size |
| `mariadb.enabled` | `true` | Deploy MariaDB subchart |
| `mariadb.auth.database` | `bitnami_humhub` | Database name |
| `ingress.enabled` | `false` | Enable Ingress |
| `ingress.hostname` | `humhub.local` | Ingress hostname |
| `networkPolicy.enabled` | `false` | Enable NetworkPolicy |
| `pdb.create` | `false` | Enable PodDisruptionBudget |

### Using an External Database

```bash
helm install humhub . \
  --set mariadb.enabled=false \
  --set externalDatabase.host=mydb.example.com \
  --set externalDatabase.password=mypassword \
  --set humhubAdminPassword=adminpass
```

### Uninstall

```bash
helm uninstall humhub

# Remove PersistentVolumeClaims (deletes all data)
kubectl delete pvc -l app.kubernetes.io/instance=humhub
```

## Vulnerability Scanning

Scan the built container image for security vulnerabilities:

```bash
# Scan for HIGH and CRITICAL vulnerabilities
trivy image humhub:1.18.2 --severity HIGH,CRITICAL

# Full scan with all severity levels
trivy image humhub:1.18.2

# Output as JSON for CI integration
trivy image humhub:1.18.2 --severity HIGH,CRITICAL --format json --output trivy-report.json
```

Run this after every container build. Address any HIGH or CRITICAL findings before deploying to production.

## Packaging Deliverables

Create the distribution archives:

```bash
# Container archive
tar -czf humhub-container.tar.gz humhub-container/

# Infrastructure archive (Compose + Helm chart)
tar -czf humhub-infra.tar.gz humhub-infra/
```

## Cleanup

This is an educational project. After evaluating the solution, you may want to return your system to its initial state.

**Automated (removes everything):**

```bash
./scripts/99-cleanup.sh
```

**Manual cleanup steps:**

```bash
# 1. Stop Docker Compose and remove volumes
cd humhub-infra/
docker compose down -v

# 2. Remove Helm release and persistent data
helm uninstall humhub
kubectl delete pvc -l app.kubernetes.io/instance=humhub

# 3. Remove the locally built container image
docker rmi humhub:1.18.2

# 4. Remove downloaded Helm chart dependencies
rm -rf humhub-infra/humhub/charts/ humhub-infra/humhub/Chart.lock
```

## Architecture Decisions

- **Single-replica Deployment**  - horizontal scaling requires ReadWriteMany storage, beyond current scope
- **Wizard automated via Yii CLI**  - uses HumHub's built-in installer commands, verified from source
- **MariaDB over MySQL**  - Bitnami removed `bitnami/mysql` from Docker Hub (Aug 2025); MariaDB is a drop-in replacement, supported by HumHub
- **Bitnami Stacksmith tarballs**  - PHP, Apache, MariaDB client downloaded from `downloads.bitnami.com` with SHA256 verification
- **Non-root container**  - runs as UID 1001 with NSS wrapper for OpenShift compatibility
