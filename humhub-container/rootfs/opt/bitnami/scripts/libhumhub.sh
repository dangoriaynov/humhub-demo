#!/bin/bash
# Copyright Bitnami-pattern custom build
# SPDX-License-Identifier: APACHE-2.0
#
# Bitnami HumHub library

# shellcheck disable=SC1091

# Load generic libraries
. /opt/bitnami/scripts/libfs.sh
. /opt/bitnami/scripts/liblog.sh
. /opt/bitnami/scripts/libpersistence.sh
. /opt/bitnami/scripts/libvalidations.sh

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
    if is_app_initialized "humhub"; then
        info "Persisted data detected. Restoring..."
        restore_persisted_app "humhub" "$HUMHUB_DATA_TO_PERSIST"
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

    # Persist data to the volume (copies directories and creates symlinks)
    info "Persisting data..."
    persist_app "humhub" "$HUMHUB_DATA_TO_PERSIST"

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
#   0 if the database became available, 1 if all retries exhausted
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
