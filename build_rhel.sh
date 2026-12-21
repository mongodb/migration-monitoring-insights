#!/usr/bin/env bash
# =============================================================================
# build_rhel.sh — RPM for Red Hat Enterprise Linux, CentOS, Rocky, AlmaLinux
#
# Build on the same major version as your target (or older). Official CI publishes
# separate el8 / el9 / el10 RPMs for x86_64 and aarch64. An el9 build is not
# expected to run on el8; use the matching major.
#
# Prerequisites (el8/el9/el10):
#   # el8 only: default Ruby 2.5 is too old for modern fpm/rexml — enable 3.0 first.
#   sudo dnf module enable -y ruby:3.0
#   sudo dnf install -y python3.11 python3.11-pip ruby rubygems rpm-build gcc
#   # On el10, if python3.11 is unavailable, use system python3 (3.12+) as-is
#   # (do not alternatives-install python3 onto itself).
#   sudo gem install fpm
#
# Usage:
#   ./build_rhel.sh
#   ./build_rhel.sh --el-major 8
#   ./build_rhel.sh --el-major 9
#   ./build_rhel.sh --el-major 10
#
# Output:
#   dist/migration-monitoring-insights-<version>-1.el.<arch>.rpm
#   dist/migration-monitoring-insights-<version>-1.el8.<arch>.rpm   (--el-major 8)
#   dist/migration-monitoring-insights-<version>-1.el9.<arch>.rpm   (--el-major 9)
#   dist/migration-monitoring-insights-<version>-1.el10.<arch>.rpm  (--el-major 10)
# =============================================================================
set -euo pipefail

RHEL_EL_MAJOR="${RHEL_EL_MAJOR:-}"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --el-major)
            RHEL_EL_MAJOR="${2:?--el-major requires 8, 9, or 10}"
            shift 2
            ;;
        -h | --help)
            sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "ERROR: unknown option: $1" >&2
            exit 1
            ;;
    esac
done
if [[ -n "${RHEL_EL_MAJOR}" && "${RHEL_EL_MAJOR}" != "8" && "${RHEL_EL_MAJOR}" != "9" && "${RHEL_EL_MAJOR}" != "10" ]]; then
    echo "ERROR: --el-major must be 8, 9, or 10 (got ${RHEL_EL_MAJOR})" >&2
    exit 1
fi
export RHEL_EL_MAJOR

LINUX_DISTRO=rhel
PACKAGE_FORMAT=rpm

# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_build_linux_common.sh"
linux_build_main
