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

| # | Step | Manual | Automated |
|---|------|--------|-----------|
| 0 | Check prerequisites | (see list above) | `./scripts/00-check-prerequisites.sh` |
| 1 | Build image | `docker build ...` (Step 1) | `./scripts/01-build-image.sh` |
| 2 | Start Compose | `docker compose up -d` (Step 2) | `./scripts/02-compose-up.sh` |
| - | Stop Compose | `docker compose down` (Step 2) | `./scripts/03-compose-down.sh` |
| - | View logs | `docker compose logs -f` | `./scripts/04-compose-logs.sh [service]` |
| 3 | Scan image | `trivy image ...` (Step 3) | `./scripts/05-scan-image.sh [table\|json\|full]` |
| 4 | Deploy to K8s | `helm install ...` (Step 4) | `./scripts/06-helm-deploy.sh` |
| - | Undeploy from K8s | `helm uninstall ...` | `./scripts/07-helm-undeploy.sh` |
| - | Helm status | `helm status ...` | `./scripts/08-helm-status.sh` |
| - | Port-forward to K8s service | `kubectl port-forward ...` | `./scripts/10-port-forward.sh [svc] [local] [remote]` |
| 5 | Re-deploy reusing existing PVC | `helm install ... --set persistence.existingClaim=humhub` | `./scripts/11-helm-redeploy.sh` |
| - | (Re-)create GitHub Release | `gh release create ...` | `./scripts/12-github-release.sh` |
| - | Package deliverables | `tar -czf ...` | `./scripts/09-package.sh [output-dir]` |
| - | Full cleanup | (see Cleanup section) | `./scripts/99-cleanup.sh` |

### Minimum end-to-end flow (automated)

The shortest path to evaluate the project from build through persistence test:

```bash
./scripts/01-build-image.sh                # Build the image
./scripts/06-helm-deploy.sh                # Deploy to Kubernetes
./scripts/10-port-forward.sh               # Port-forward (Ctrl+C when done)
                                           #   Open http://localhost:8080
                                           #   Log in admin/admin123, create a space
./scripts/07-helm-undeploy.sh              # Uninstall (HumHub PVC is kept)
./scripts/11-helm-redeploy.sh              # Re-deploy reusing the existing PVC
./scripts/10-port-forward.sh               # Port-forward again (Ctrl+C when done)
                                           #   Open http://localhost:8080
                                           #   Confirm the space is still there
./scripts/99-cleanup.sh                    # Full cleanup: Helm release, PVCs,
                                           #   image, and chart dependencies
```

Scripts accept configuration via environment variables (see each script header). Example:

```bash
HUMHUB_IMAGE_NAME=myregistry/humhub HUMHUB_IMAGE_TAG=latest ./scripts/01-build-image.sh
```

## Step 1: Build the Container Image

```bash
cd humhub-container/
docker build -t humhub:1.18.2 .
```

### Multi-Architecture Build

```bash
docker buildx build --platform linux/amd64,linux/arm64 -t your-registry/humhub:1.18.2 --push .
```

## Step 2: Verify with Docker Compose

```bash
cd humhub-infra/
docker compose up -d
```

This starts:
- **MariaDB 12.2.2**  - `bitnami/mariadb` (pinned by digest) with a `bitnami_humhub` database
- **HumHub**  - accessible at `http://localhost:8080`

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
| `ALLOW_EMPTY_PASSWORD` | `yes` | Allow empty DB password (dev only) |

### Stop Compose

```bash
cd humhub-infra/
docker compose down -v
```

## Step 3: Scan the Image for Vulnerabilities

Scan the built container image for security vulnerabilities before deploying:

```bash
# Scan for HIGH and CRITICAL vulnerabilities
trivy image humhub:1.18.2 --severity HIGH,CRITICAL

# Full scan with all severity levels
trivy image humhub:1.18.2

# Output as JSON for CI integration
trivy image humhub:1.18.2 --severity HIGH,CRITICAL --format json --output trivy-report.json
```

Run this after every container build. Address any HIGH or CRITICAL findings before deploying to production.

## Step 4: Deploy to Kubernetes with Helm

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
  --set humhubAdminPassword=admin123 \
  --set mariadb.auth.password=humhubdb123 \
  --set mariadb.auth.rootPassword=rootpass123 \
  --set mariadb.image.tag=latest
```

### Access HumHub

```bash
kubectl port-forward svc/humhub 8080:80
# Or use the helper script:
./scripts/10-port-forward.sh
```

Open `http://localhost:8080/` and log in with `admin` / `admin123`. Press `Ctrl+C` to stop forwarding.

The script accepts optional arguments: `./scripts/10-port-forward.sh [service] [local-port] [remote-port]`. Defaults are `humhub 8080 80`.

### Key Helm Values

| Parameter | Default | Description |
|-----------|---------|-------------|
| `image.repository` | `your-registry/humhub` | Container image repository |
| `image.tag` | `1.18.2` | Container image tag |
| `humhubAdminLogin` | `admin` | Admin username |
| `humhubAdminPassword` | `""` | Admin password. **Required**: the chart does not install without it |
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

## Step 5: Verify Persistence

The HumHub PVC has a `helm.sh/resource-policy: keep` annotation, so `helm uninstall` leaves it intact. You can prove that data survives a full re-deployment.

**a) Create some data in HumHub:**

While Step 4's port-forward is running, log in with `admin` / `admin123` and create a new space (e.g., "Test Space") via the HumHub UI. Then press `Ctrl+C` to stop the port-forward.

**b) Uninstall the release (PVCs are kept):**

```bash
helm uninstall humhub
```

You will see `These resources were kept due to the resource policy: [PersistentVolumeClaim] humhub`.

**c) Reinstall with the existing PVC:**

```bash
./scripts/11-helm-redeploy.sh
```

This wraps `helm upgrade --install` with `--set persistence.existingClaim=humhub` so the new release reuses the kept volume. HumHub logs will show `Persisted data detected. Restoring...` instead of running the install wizard:

```bash
kubectl logs deploy/humhub | grep "Persisted data"
```

**d) Verify the space is still there:**

```bash
kubectl port-forward svc/humhub 8080:80
# Or: ./scripts/10-port-forward.sh
```

Open `http://localhost:8080/`, log in with `admin` / `admin123`, and confirm the space you created in step (a) is still listed.

## Container Reference

### Architecture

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
- **Non-root container**  - runs as UID 1001; no NSS wrapper needed (HumHub does not require a named system user)
