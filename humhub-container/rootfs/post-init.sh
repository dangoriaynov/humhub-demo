#!/bin/bash
# Copyright Bitnami-pattern custom build
# SPDX-License-Identifier: APACHE-2.0
#
# Post-initialization hook entry point
# Place custom scripts in /post-init.d/ directory

set -o errexit
set -o nounset
set -o pipefail

# shellcheck disable=SC1091
. /opt/bitnami/scripts/liblog.sh

POST_INIT_DIR="/post-init.d"

if [[ -d "$POST_INIT_DIR" ]]; then
    for handler in "$POST_INIT_DIR"/*.sh; do
        if [[ -f "$handler" && -x "$handler" ]]; then
            info "Running post-init handler: ${handler}"
            . "$handler"
        fi
    done
fi
