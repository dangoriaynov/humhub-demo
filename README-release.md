# HumHub Bitnami Container & Kubernetes Deployment

Automated deployment of [HumHub](https://www.humhub.com) (v1.18.2) on Kubernetes, following [Bitnami's](https://github.com/bitnami/containers) container and Helm chart conventions.

## Deliverables

- **humhub-container.tar.gz**  - Dockerfile and all container files for `docker build`
- **humhub-infra.tar.gz**  - Docker Compose file and Helm chart for Kubernetes deployment
- **README.md**  - this file

## Prerequisites

- Docker 20.10+
- Docker Compose v2+
- Helm 3.x or 4.x (for Kubernetes deployment)
- kubectl configured with a running cluster (minikube, OrbStack, or any K8s cluster)
- [Trivy](https://aquasecurity.github.io/trivy/) (optional, for vulnerability scanning)

## Getting Started

Extract the deliverables:

```bash
tar -xzf humhub-container.tar.gz
tar -xzf humhub-infra.tar.gz
```

## Step 1: Build the Container Image

```bash
docker build -t humhub:1.18.2 humhub-container/
```

The build downloads PHP 8.4, Apache 2.4, and MariaDB client from Bitnami Stacksmith, then downloads HumHub 1.18.2 from `download.humhub.com`. All downloads are verified with SHA256 checksums.

### Multi-Architecture Build

```bash
docker buildx build --platform linux/amd64,linux/arm64 -t your-registry/humhub:1.18.2 --push humhub-container/
```

## Step 2: Verify with Docker Compose

Before deploying to Kubernetes, verify the container works locally:

```bash
docker compose -f humhub-infra/docker-compose.yml up -d
```

This starts:
- **MariaDB 12.2.2**  - `bitnami/mariadb` with a `bitnami_humhub` database
- **HumHub**  - accessible at `http://localhost:8080`

Default admin credentials: `admin` / `admin123`

The installation wizard runs automatically on first boot  - no manual setup needed.

### Check Logs

```bash
docker compose -f humhub-infra/docker-compose.yml logs -f humhub
```

You should see the setup complete with `** Starting Apache **`. Press `Ctrl+C` to stop following logs.

### Verify

Open `http://localhost:8080` in a browser. You should see the HumHub login page.

### Stop

```bash
# Stop containers, keep data
docker compose -f humhub-infra/docker-compose.yml down

# Stop and remove all data
docker compose -f humhub-infra/docker-compose.yml down -v
```

### Configuration

Override environment variables in `docker-compose.yml`:

| Variable | Default | Description |
|----------|---------|-------------|
| `HUMHUB_DATABASE_HOST` | `mariadb` | Database hostname |
| `HUMHUB_DATABASE_PORT_NUMBER` | `3306` | Database port |
| `HUMHUB_DATABASE_NAME` | `bitnami_humhub` | Database name |
| `HUMHUB_DATABASE_USER` | `bn_humhub` | Database user |
| `HUMHUB_DATABASE_PASSWORD` | (empty) | Database password |
| `HUMHUB_ADMIN_LOGIN` | `admin` | Admin username |
| `HUMHUB_ADMIN_PASSWORD` | `admin123` | Admin password |
| `HUMHUB_ADMIN_EMAIL` | `admin@example.com` | Admin email |
| `HUMHUB_SITE_NAME` | `HumHub` | Site display name |
| `HUMHUB_SKIP_BOOTSTRAP` | `false` | Skip initial setup wizard |
| `ALLOW_EMPTY_PASSWORD` | `yes` | Allow empty DB password (dev only) |

## Step 3: Scan the Image for Vulnerabilities

```bash
trivy image humhub:1.18.2 --severity HIGH,CRITICAL
```

Address any HIGH or CRITICAL findings before deploying to production.

## Step 4: Deploy to Kubernetes with Helm

Stop Docker Compose first if it is still running:

```bash
docker compose -f humhub-infra/docker-compose.yml down -v
```

```bash
# Download MariaDB and common subcharts
helm dependency update humhub-infra/humhub/

# Install (waits for all pods to be ready before returning)
helm install humhub humhub-infra/humhub/ \
  --set image.registry="" \
  --set image.repository=humhub \
  --set image.tag=1.18.2 \
  --set image.pullPolicy=Never \
  --set humhubAdminPassword=admin123 \
  --set mariadb.auth.password=humhubdb123 \
  --set mariadb.auth.rootPassword=rootpass123 \
  --set mariadb.image.tag=latest \
  --wait --timeout 15m
```

> **Note:** `image.registry=""` and `image.pullPolicy=Never` are for locally built images. When using a container registry, set `image.registry` and `image.repository` to your registry path and remove the `pullPolicy` override.

### Access HumHub

```bash
kubectl port-forward svc/humhub 8080:80
```

This runs in the foreground. While it is running, open `http://localhost:8080/` in your browser and log in with `admin` / `admin123`. Press `Ctrl+C` to stop forwarding.

### Check Status

```bash
kubectl get pods
helm status humhub
```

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
helm install humhub humhub-infra/humhub/ \
  --set image.registry="" \
  --set image.repository=humhub \
  --set image.tag=1.18.2 \
  --set image.pullPolicy=Never \
  --set humhubAdminPassword=admin123 \
  --set mariadb.auth.password=humhubdb123 \
  --set mariadb.auth.rootPassword=rootpass123 \
  --set mariadb.image.tag=latest \
  --set persistence.existingClaim=humhub \
  --wait --timeout 15m
```

HumHub logs will show `Persisted data detected. Restoring...` instead of running the install wizard:

```bash
kubectl logs deploy/humhub | grep "Persisted data"
```

**d) Verify the space is still there:**

```bash
kubectl port-forward svc/humhub 8080:80
```

Open `http://localhost:8080/`, log in with `admin` / `admin123`, and confirm the space you created in step (a) is still listed.

## Container Architecture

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

## Cleanup

This is an educational project. To return your system to its initial state:

```bash
# 1. Stop Docker Compose and remove volumes
docker compose -f humhub-infra/docker-compose.yml down -v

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
