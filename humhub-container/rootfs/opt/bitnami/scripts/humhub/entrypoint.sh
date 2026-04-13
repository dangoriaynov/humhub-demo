#!/bin/bash
# Copyright Bitnami-pattern custom build
# SPDX-License-Identifier: APACHE-2.0

set -o errexit
set -o nounset
set -o pipefail

# shellcheck disable=SC1091

# Load libraries
. /opt/bitnami/scripts/libbitnami.sh
. /opt/bitnami/scripts/liblog.sh
. /opt/bitnami/scripts/libwebserver.sh

# Load HumHub environment
. /opt/bitnami/scripts/humhub-env.sh

print_welcome_page

if [[ "$1" = "/opt/bitnami/scripts/apache/run.sh" ]]; then
    info "** Starting HumHub setup **"
    /opt/bitnami/scripts/apache/setup.sh
    /opt/bitnami/scripts/php/setup.sh
    /opt/bitnami/scripts/mysql-client/setup.sh
    /opt/bitnami/scripts/humhub/setup.sh
    /post-init.sh
    info "** HumHub setup finished! **"
fi

exec "$@"
