#!/bin/bash
# Copyright Bitnami-pattern custom build
# SPDX-License-Identifier: APACHE-2.0
#
# Execute .sql files placed in /docker-entrypoint-initdb.d/ against MySQL

set -o errexit
set -o nounset
set -o pipefail

# shellcheck disable=SC1091
. /opt/bitnami/scripts/liblog.sh
. /opt/bitnami/scripts/humhub-env.sh

INIT_DIR="/docker-entrypoint-initdb.d"

if [[ -d "$INIT_DIR" ]]; then
    for f in "$INIT_DIR"/*.sql; do
        if [[ -f "$f" ]]; then
            info "Executing SQL file: ${f}"
            mysql -h"$HUMHUB_DATABASE_HOST" -P"$HUMHUB_DATABASE_PORT_NUMBER" \
                -u"$HUMHUB_DATABASE_USER" -p"$HUMHUB_DATABASE_PASSWORD" \
                "$HUMHUB_DATABASE_NAME" < "$f"
        fi
    done
fi
