#!/bin/bash
# Copyright Bitnami-pattern custom build
# SPDX-License-Identifier: APACHE-2.0
#
# Environment configuration for HumHub

# The values for all of these env vars can be overridden at runtime

# Paths
export HUMHUB_BASE_DIR="${HUMHUB_BASE_DIR:-/opt/bitnami/humhub}"
export HUMHUB_VOLUME_DIR="${HUMHUB_VOLUME_DIR:-/bitnami/humhub}"
export HUMHUB_CONF_DIR="${HUMHUB_BASE_DIR}/protected/config"
export HUMHUB_RUNTIME_DIR="${HUMHUB_BASE_DIR}/protected/runtime"
export HUMHUB_UPLOADS_DIR="${HUMHUB_BASE_DIR}/uploads"
export HUMHUB_THEMES_DIR="${HUMHUB_BASE_DIR}/themes"
export HUMHUB_ASSETS_DIR="${HUMHUB_BASE_DIR}/assets"
export HUMHUB_MODULES_DIR="${HUMHUB_BASE_DIR}/protected/modules"

# Database
export HUMHUB_DATABASE_HOST="${HUMHUB_DATABASE_HOST:-mysql}"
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

# PHP/Apache integration
export PHP_DEFAULT_MEMORY_LIMIT="${PHP_DEFAULT_MEMORY_LIMIT:-256M}"

# System users (set in postunpack.sh)
export HUMHUB_DAEMON_USER="humhub"
export HUMHUB_DAEMON_GROUP="humhub"

# Persistence dirs to be symlinked
export HUMHUB_DATA_TO_PERSIST="uploads protected/config protected/runtime themes assets"
