#!/bin/bash
# Copyright Bitnami-pattern custom build
# SPDX-License-Identifier: APACHE-2.0

set -o errexit
set -o nounset
set -o pipefail

# shellcheck disable=SC1091

# Load libraries
. /opt/bitnami/scripts/liblog.sh
. /opt/bitnami/scripts/libhumhub.sh

# Load HumHub environment
. /opt/bitnami/scripts/humhub-env.sh

info "** Starting HumHub setup **"

humhub_validate
humhub_initialize

info "** HumHub setup finished **"
