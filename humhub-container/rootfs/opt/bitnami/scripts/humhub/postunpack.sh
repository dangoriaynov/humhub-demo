#!/bin/bash
# Copyright Bitnami-pattern custom build
# SPDX-License-Identifier: APACHE-2.0

set -o errexit
set -o nounset
set -o pipefail

# shellcheck disable=SC1091

# Load libraries
. /opt/bitnami/scripts/libfs.sh
. /opt/bitnami/scripts/liblog.sh
. /opt/bitnami/scripts/libhumhub.sh

# Load HumHub environment
. /opt/bitnami/scripts/humhub-env.sh

info "** Running HumHub post-unpack setup **"

# Create required directories
for dir in "$HUMHUB_VOLUME_DIR" "$HUMHUB_CONF_DIR" "$HUMHUB_RUNTIME_DIR" "$HUMHUB_UPLOADS_DIR" "$HUMHUB_THEMES_DIR" "$HUMHUB_ASSETS_DIR"; do
    ensure_dir_exists "$dir"
done

# Set permissions for non-root
chmod -R g+rwX "$HUMHUB_BASE_DIR" "$HUMHUB_VOLUME_DIR"

# Register installer console commands via user-level console config.
# The installer module in HumHub 1.18.x does not include a consoleControllerMap
# in its config.php, so the CLI commands (installer/write-db-config, etc.) are
# not discoverable. HumHub's BootstrapService merges protected/config/console.php
# into the Yii console app config, so we add the mapping there without touching
# HumHub's own source files.
info "Registering installer console commands..."
cat > "${HUMHUB_BASE_DIR}/protected/config/console.php" <<'EOF'
<?php
return [
    "controllerMap" => [
        "installer" => "humhub\\modules\\installer\\commands\\InstallController",
    ],
];
EOF

# Configure Apache vhost for HumHub
ln -sf /opt/bitnami/apache/conf/vhosts/humhub-vhost.conf /opt/bitnami/apache/conf/vhosts/00_humhub-vhost.conf 2>/dev/null || true

info "** HumHub post-unpack setup finished **"
