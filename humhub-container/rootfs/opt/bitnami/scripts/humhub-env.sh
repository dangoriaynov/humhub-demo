#!/bin/bash
# Copyright Bitnami-pattern custom build
# SPDX-License-Identifier: APACHE-2.0
#
# Environment configuration for HumHub

# The values for all of these env vars can be overridden at runtime

# Bitnami globals (used by libpersistence.sh)
export BITNAMI_ROOT_DIR="/opt/bitnami"
export BITNAMI_VOLUME_DIR="/bitnami"

# Paths
export HUMHUB_BASE_DIR="${BITNAMI_ROOT_DIR}/humhub"
export HUMHUB_VOLUME_DIR="${BITNAMI_VOLUME_DIR}/humhub"
export HUMHUB_CONF_DIR="${HUMHUB_BASE_DIR}/protected/config"
export HUMHUB_RUNTIME_DIR="${HUMHUB_BASE_DIR}/protected/runtime"
export HUMHUB_UPLOADS_DIR="${HUMHUB_BASE_DIR}/uploads"
export HUMHUB_THEMES_DIR="${HUMHUB_BASE_DIR}/themes"
export HUMHUB_ASSETS_DIR="${HUMHUB_BASE_DIR}/assets"
export HUMHUB_MODULES_DIR="${HUMHUB_BASE_DIR}/protected/modules"

# Database
export HUMHUB_DATABASE_HOST="${HUMHUB_DATABASE_HOST:-mariadb}"
export HUMHUB_DATABASE_PORT_NUMBER="${HUMHUB_DATABASE_PORT_NUMBER:-3306}"
export HUMHUB_DATABASE_NAME="${HUMHUB_DATABASE_NAME:-bitnami_humhub}"
export HUMHUB_DATABASE_USER="${HUMHUB_DATABASE_USER:-bn_humhub}"
export HUMHUB_DATABASE_PASSWORD="${HUMHUB_DATABASE_PASSWORD:-}"

# Admin setup
export HUMHUB_ADMIN_LOGIN="${HUMHUB_ADMIN_LOGIN:-admin}"
export HUMHUB_ADMIN_PASSWORD="${HUMHUB_ADMIN_PASSWORD:-}"
export HUMHUB_ADMIN_EMAIL="${HUMHUB_ADMIN_EMAIL:-admin@example.com}"

# App config
export HUMHUB_SITE_NAME="${HUMHUB_SITE_NAME:-HumHub}"
export HUMHUB_SKIP_BOOTSTRAP="${HUMHUB_SKIP_BOOTSTRAP:-false}"

# Files/directories persisted in the volume (space-separated, relative to HUMHUB_BASE_DIR)
export HUMHUB_DATA_TO_PERSIST="uploads protected/config protected/runtime themes assets"
