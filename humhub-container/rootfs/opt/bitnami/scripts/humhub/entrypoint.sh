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
. /opt/bitnami/scripts/libos.sh
. /opt/bitnami/scripts/libwebserver.sh

# Load HumHub environment
. /opt/bitnami/scripts/humhub-env.sh

print_welcome_page

# Configure libnss_wrapper for non-root
if ! am_i_root; then
    export LNAME="humhub"
    # Find libnss_wrapper.so  - installed via apt (system path) or in /opt/bitnami/common/lib
    NSS_WRAPPER_LIB="$(find /usr/lib /opt/bitnami/common/lib -name 'libnss_wrapper.so' 2>/dev/null | head -1)"
    if [[ -n "$NSS_WRAPPER_LIB" ]]; then
        export LD_PRELOAD="$NSS_WRAPPER_LIB"
    fi
    NSS_WRAPPER_PASSWD="$(mktemp)"
    NSS_WRAPPER_GROUP="$(mktemp)"
    echo "humhub:x:$(id -u):$(id -g):HumHub:/home/humhub:/bin/false" > "$NSS_WRAPPER_PASSWD"
    echo "humhub:x:$(id -g):" > "$NSS_WRAPPER_GROUP"
    export NSS_WRAPPER_PASSWD NSS_WRAPPER_GROUP
fi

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
