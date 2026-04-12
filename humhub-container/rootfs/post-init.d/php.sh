#!/bin/bash
# Copyright Bitnami-pattern custom build
# SPDX-License-Identifier: APACHE-2.0
#
# Execute .php files placed in /docker-entrypoint-initdb.d/

set -o errexit
set -o nounset
set -o pipefail

# shellcheck disable=SC1091
. /opt/bitnami/scripts/liblog.sh

INIT_DIR="/docker-entrypoint-initdb.d"

if [[ -d "$INIT_DIR" ]]; then
    for f in "$INIT_DIR"/*.php; do
        if [[ -f "$f" ]]; then
            info "Executing PHP file: ${f}"
            /opt/bitnami/php/bin/php "$f"
        fi
    done
fi
