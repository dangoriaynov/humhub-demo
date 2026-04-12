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

# Configure Apache for non-root: comment out User/Group directives
# (Apache can't setuid when running as UID 1001)
if [[ -f "/opt/bitnami/apache/conf/httpd.conf" ]]; then
    sed -i 's/^User daemon/#User daemon/' "/opt/bitnami/apache/conf/httpd.conf"
    sed -i 's/^Group daemon/#Group daemon/' "/opt/bitnami/apache/conf/httpd.conf"
fi

# Create home directory for humhub user
ensure_dir_exists /home/humhub
chmod g+rwX /home/humhub

# Configure Apache vhost for HumHub
ln -sf /opt/bitnami/apache/conf/vhosts/humhub-vhost.conf /opt/bitnami/apache/conf/vhosts/00_humhub-vhost.conf 2>/dev/null || true

info "** HumHub post-unpack setup finished **"
