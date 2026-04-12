#!/bin/bash
# Copyright Bitnami-pattern custom build
# SPDX-License-Identifier: APACHE-2.0
#
# Bitnami HumHub library

# shellcheck disable=SC1091

# Load generic libraries
. /opt/bitnami/scripts/libfs.sh
. /opt/bitnami/scripts/libos.sh
. /opt/bitnami/scripts/libnet.sh
. /opt/bitnami/scripts/libvalidations.sh
. /opt/bitnami/scripts/libwebserver.sh

# Load HumHub environment
. /opt/bitnami/scripts/humhub-env.sh

########################
# Validate settings in HUMHUB_* env vars
# Globals:
#   HUMHUB_*
# Arguments:
#   None
# Returns:
#   0 if validation succeeded, 1 otherwise
#########################
humhub_validate() {
    local error_code=0

    info "Validating settings in HUMHUB_* environment variables..."

    if [[ "$HUMHUB_SKIP_BOOTSTRAP" != "true" ]]; then
        if is_empty_value "$HUMHUB_DATABASE_PASSWORD"; then
            if [[ -z "${ALLOW_EMPTY_PASSWORD:-}" ]]; then
                print_validation_error "The HUMHUB_DATABASE_PASSWORD environment variable is empty. Set the environment variable ALLOW_EMPTY_PASSWORD=yes to allow an empty password. This is only recommended for development."
                error_code=1
            else
                warn "You set the environment variable ALLOW_EMPTY_PASSWORD=${ALLOW_EMPTY_PASSWORD}. For safety reasons, do not use this flag in a production environment."
            fi
        fi

        if is_empty_value "$HUMHUB_ADMIN_PASSWORD"; then
            if [[ -z "${ALLOW_EMPTY_PASSWORD:-}" ]]; then
                print_validation_error "The HUMHUB_ADMIN_PASSWORD environment variable is empty. Set the environment variable ALLOW_EMPTY_PASSWORD=yes to allow an empty password. This is only recommended for development."
                error_code=1
            else
                warn "You set the environment variable ALLOW_EMPTY_PASSWORD=${ALLOW_EMPTY_PASSWORD}. For safety reasons, do not use this flag in a production environment."
            fi
        fi
    fi

    return "$error_code"
}

########################
# Ensure HumHub is initialized
# Globals:
#   HUMHUB_*
# Arguments:
#   None
# Returns:
#   None
#########################
humhub_initialize() {
    info "Initializing HumHub..."

    # Restore persisted data if volume is populated
    if ! is_dir_empty "$HUMHUB_VOLUME_DIR"; then
        info "Persisted data detected. Restoring..."
        humhub_restore_persisted
        info "HumHub restore completed."
        return
    fi

    if [[ "$HUMHUB_SKIP_BOOTSTRAP" == "true" ]]; then
        info "HUMHUB_SKIP_BOOTSTRAP is set. Skipping initial setup."
        return
    fi

    info "Fresh installation detected. Running setup wizard..."

    # Create dynamic.php if missing  - required for Yii bootstrap and module discovery
    if [[ ! -f "${HUMHUB_CONF_DIR}/dynamic.php" ]]; then
        info "Creating initial dynamic.php..."
        echo "<?php return [];" > "${HUMHUB_CONF_DIR}/dynamic.php"
    fi

    # Register installer console commands  - the installer module in HumHub 1.18.x
    # does not include a consoleControllerMap in its config.php, so the CLI commands
    # (installer/write-db-config, installer/install-db, etc.) are not discoverable.
    # We patch the module config to register them, same approach as other core modules.
    local -r installer_config="${HUMHUB_BASE_DIR}/protected/humhub/modules/installer/config.php"
    if ! grep -q "consoleControllerMap" "$installer_config" 2>/dev/null; then
        info "Registering installer console commands..."
        sed -i "s|'isCoreModule' => true,|'isCoreModule' => true,\n    'consoleControllerMap' => [\n        'installer' => 'humhub\\\\modules\\\\installer\\\\commands\\\\InstallController',\n    ],|" "$installer_config"
    fi

    # Wait for database
    info "Waiting for database connection..."
    humhub_wait_for_db

    # Configure database connection in common.php
    humhub_configure_db

    # Run HumHub CLI installer steps
    local -r php_bin="/opt/bitnami/php/bin/php"
    local -r yii="${HUMHUB_BASE_DIR}/protected/yii"

    info "Writing database configuration..."
    "$php_bin" "$yii" installer/write-db-config \
        "$HUMHUB_DATABASE_HOST" \
        "$HUMHUB_DATABASE_NAME" \
        "$HUMHUB_DATABASE_USER" \
        "$HUMHUB_DATABASE_PASSWORD"

    info "Running database migrations..."
    "$php_bin" "$yii" installer/install-db

    info "Setting site configuration..."
    "$php_bin" "$yii" installer/write-site-config \
        "$HUMHUB_SITE_NAME" \
        "$HUMHUB_ADMIN_EMAIL"

    info "Creating admin account..."
    "$php_bin" "$yii" installer/create-admin-account \
        "$HUMHUB_ADMIN_LOGIN" \
        "$HUMHUB_ADMIN_EMAIL" \
        "$HUMHUB_ADMIN_PASSWORD"

    # Persist data to volume
    info "Persisting data..."
    humhub_persist

    info "HumHub installation completed successfully."
}

########################
# Configure database connection in common.php
# Globals:
#   HUMHUB_*
# Arguments:
#   None
# Returns:
#   None
#########################
humhub_configure_db() {
    local -r config_file="${HUMHUB_CONF_DIR}/common.php"

    info "Configuring database connection in ${config_file}..."

    cat > "$config_file" <<EOF
<?php
return [
    'components' => [
        'db' => [
            'class' => 'yii\db\Connection',
            'dsn' => 'mysql:host=${HUMHUB_DATABASE_HOST};port=${HUMHUB_DATABASE_PORT_NUMBER};dbname=${HUMHUB_DATABASE_NAME}',
            'username' => '${HUMHUB_DATABASE_USER}',
            'password' => '${HUMHUB_DATABASE_PASSWORD}',
            'charset' => 'utf8mb4',
        ],
    ],
];
EOF
}

########################
# Wait for database to be available
# Globals:
#   HUMHUB_*
# Arguments:
#   None
# Returns:
#   None
#########################
humhub_wait_for_db() {
    local -r retries=30
    local -r sleep_time=2
    local i

    local -a mysql_args=(-h"$HUMHUB_DATABASE_HOST" -P"$HUMHUB_DATABASE_PORT_NUMBER" -u"$HUMHUB_DATABASE_USER")
    if [[ -n "$HUMHUB_DATABASE_PASSWORD" ]]; then
        mysql_args+=(-p"$HUMHUB_DATABASE_PASSWORD")
    fi

    for ((i = 1; i <= retries; i++)); do
        if echo "SELECT 1" | mysql "${mysql_args[@]}" "$HUMHUB_DATABASE_NAME" &>/dev/null; then
            info "Database is ready."
            return 0
        fi
        info "Waiting for database... (attempt ${i}/${retries})"
        sleep "$sleep_time"
    done

    error "Could not connect to database after ${retries} attempts."
    return 1
}

########################
# Persist HumHub data to volume
# Globals:
#   HUMHUB_*
# Arguments:
#   None
# Returns:
#   None
#########################
humhub_persist() {
    info "Persisting HumHub data..."
    local -r dirs_to_persist="${HUMHUB_DATA_TO_PERSIST}"
    local dir

    for dir in $dirs_to_persist; do
        local src="${HUMHUB_BASE_DIR}/${dir}"
        local dest="${HUMHUB_VOLUME_DIR}/${dir}"
        if [[ -d "$src" ]]; then
            local parent
            parent="$(dirname "$dest")"
            ensure_dir_exists "$parent"
            if [[ ! -d "$dest" ]]; then
                cp -a "$src" "$dest"
            fi
        fi
    done

    # Create a marker file
    touch "${HUMHUB_VOLUME_DIR}/.initialized"
}

########################
# Restore persisted HumHub data from volume
# Globals:
#   HUMHUB_*
# Arguments:
#   None
# Returns:
#   None
#########################
humhub_restore_persisted() {
    info "Restoring persisted HumHub data..."
    local -r dirs_to_persist="${HUMHUB_DATA_TO_PERSIST}"
    local dir

    for dir in $dirs_to_persist; do
        local src="${HUMHUB_VOLUME_DIR}/${dir}"
        local dest="${HUMHUB_BASE_DIR}/${dir}"
        if [[ -d "$src" ]]; then
            # Remove original and symlink to persisted data
            rm -rf "$dest"
            ln -sfn "$src" "$dest"
        fi
    done
}
