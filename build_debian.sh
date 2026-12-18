#!/usr/bin/env bash
# =============================================================================
# build_debian.sh — .deb for Debian
#
# Official CI builds on Debian 12 so one .deb is intended to cover Debian 12
# and 13 (older glibc can run on newer hosts). Verify on each major before
# documenting coverage.
#
# Prerequisites:
#   sudo apt-get update
#   sudo apt-get install -y \
#     ca-certificates curl build-essential \
#     python3 python3-pip python3-venv \
#     ruby-rubygems
#   # Prefer Python 3.11+ from apt when available; otherwise use the distro
#   # python3 if it is 3.11+.
#   sudo gem install fpm
#
# Usage:
#   ./build_debian.sh
#
# Output:
#   dist/migration-monitoring-insights_<version>-1.debian_<arch>.deb
# =============================================================================
set -euo pipefail

LINUX_DISTRO=debian
PACKAGE_FORMAT=deb

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_build_linux_common.sh"
linux_build_main
