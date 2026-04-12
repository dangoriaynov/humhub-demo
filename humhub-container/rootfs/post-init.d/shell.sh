#!/bin/bash
# Copyright Bitnami-pattern custom build
# SPDX-License-Identifier: APACHE-2.0
#
# Execute .sh files placed in /docker-entrypoint-initdb.d/

set -o errexit
set -o nounset
set -o pipefail

# shellcheck disable=SC1091
. /opt/bitnami/scripts/liblog.sh

INIT_DIR="/docker-entrypoint-initdb.d"

if [[ -d "$INIT_DIR" ]]; then
    for f in "$INIT_DIR"/*.sh; do
        if [[ -f "$f" ]]; then
            info "Executing shell script: ${f}"
            . "$f"
        fi
    done
fi
