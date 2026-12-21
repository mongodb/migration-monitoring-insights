# Shared Linux packaging logic (sourced by build_amazonlinux.sh, build_rhel.sh,
# build_ubuntu.sh, build_debian.sh).
# Not intended to be executed directly.
#
# Caller must set:
#   LINUX_DISTRO   — amazonlinux | rhel | ubuntu | debian
#   PACKAGE_FORMAT — rpm | deb  (default: rpm for amazonlinux/rhel, deb for ubuntu/debian)

: "${LINUX_DISTRO:?LINUX_DISTRO must be set}"
: "${PACKAGE_FORMAT:=rpm}"

# Released package / install basename (deb/rpm/macOS artifact prefix).
PACKAGE_NAME="migration-monitoring-insights"

linux_common_init() {
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[1]}")" && pwd)"
    cd "$SCRIPT_DIR"
}

linux_read_version() {
    APP_VERSION=$(python3 -c "
import re, pathlib
m = re.search(
    r'APP_VERSION\s*=\s*\"([^\"]+)\"',
    pathlib.Path('lib/app_config.py').read_text(),
)
print(m.group(1))
")
}

linux_verify_os() {
    if [[ ! -f /etc/os-release ]]; then
        echo "WARNING: /etc/os-release not found; skipping distribution check." >&2
        return 0
    fi
    # shellcheck disable=SC1091
    source /etc/os-release
    local id="${ID:-}"
    local id_like="${ID_LIKE:-}"

    case "$LINUX_DISTRO" in
        amazonlinux)
            if [[ "$id" != "amzn" ]]; then
                echo "WARNING: expected Amazon Linux (ID=amzn), found ID=${id}." >&2
                echo "         Build on Amazon Linux for best compatibility." >&2
            fi
            ;;
        rhel)
            case "$id" in
                rhel | centos | rocky | alma | ol | scientific) ;;
                *)
                    if [[ "$id_like" != *"rhel"* && "$id_like" != *"fedora"* && "$id" != "amzn" ]]; then
                        echo "WARNING: expected RHEL/CentOS family, found ID=${id}." >&2
                        echo "         Build on RHEL, CentOS, Rocky, or AlmaLinux when possible." >&2
                    fi
                    ;;
            esac
            ;;
        ubuntu)
            if [[ "$id" != "ubuntu" ]]; then
                echo "WARNING: expected Ubuntu (ID=ubuntu), found ID=${id}." >&2
                echo "         Build on Ubuntu for best compatibility." >&2
            fi
            ;;
        debian)
            if [[ "$id" != "debian" ]]; then
                echo "WARNING: expected Debian (ID=debian), found ID=${id}." >&2
                echo "         Build on Debian for best compatibility." >&2
            fi
            ;;
    esac
}

linux_print_prereq_help() {
    case "$LINUX_DISTRO:$PACKAGE_FORMAT" in
        amazonlinux:rpm | rhel:rpm)
            cat >&2 <<'EOF'
Install build prerequisites (example):

  # Amazon Linux 2023 / RHEL 8+
  # On el8, enable AppStream Ruby 3.0 (or 2.7+) first — default Ruby 2.5 is too old for fpm.
  # sudo dnf module enable -y ruby:3.0
  sudo dnf install -y python3.11 python3.11-pip ruby rubygems rpm-build gcc
  sudo gem install fpm

  # Amazon Linux 2 (if python3.11 is unavailable, use a newer python3 or build from source)
  sudo yum install -y python3 ruby rubygems rpm-build gcc
  sudo gem install fpm
EOF
            ;;
        ubuntu:deb)
            cat >&2 <<'EOF'
Install build prerequisites (example):

  sudo apt-get update
  sudo apt-get install -y \
    ca-certificates curl build-essential \
    python3.11 python3.11-venv python3.11-dev python3-pip \
    ruby-rubygems
  sudo update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.11 1
  sudo gem install fpm
EOF
            ;;
        debian:deb)
            cat >&2 <<'EOF'
Install build prerequisites (example):

  sudo apt-get update
  sudo apt-get install -y \
    ca-certificates curl build-essential \
    python3 python3-pip python3-venv \
    ruby-rubygems
  # Prefer python3.11+ when the distro packages it; otherwise use distro python3
  # if it is already 3.11+.
  sudo gem install fpm
EOF
            ;;
    esac
}

linux_check_prereqs() {
    local missing=()
    for cmd in python3 fpm; do
        if ! command -v "$cmd" &>/dev/null; then
            missing+=("$cmd")
        fi
    done
    if ! python3 -m pip --version &>/dev/null; then
        missing+=("pip (python3 -m pip)")
    fi
    if ! python3 -c 'import venv' 2>/dev/null; then
        missing+=("venv (python3 -m venv; on Ubuntu: python3.11-venv)")
    fi
    if [[ "$PACKAGE_FORMAT" == "rpm" ]]; then
        if ! command -v rpmbuild &>/dev/null; then
            missing+=("rpmbuild")
        fi
    fi

    if [[ ${#missing[@]} -gt 0 ]]; then
        echo "ERROR: missing required tools: ${missing[*]}" >&2
        if [[ " ${missing[*]} " == *" fpm "* ]]; then
            echo "       Install fpm with:  sudo gem install fpm" >&2
        fi
        linux_print_prereq_help
        return 1
    fi

    local pyver
    pyver=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')
    if ! python3 -c "import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)" 2>/dev/null; then
        echo "ERROR: Python 3.11+ is required (found ${pyver})." >&2
        linux_print_prereq_help
        return 1
    fi
    echo "==> Python ${pyver} detected — OK"
}

linux_pyinstaller_bundle() {
    VENV_DIR="$SCRIPT_DIR/.build_venv_${LINUX_DISTRO}"
    echo "==> Creating virtual environment at ${VENV_DIR}"
    rm -rf "$VENV_DIR"
    python3 -m venv "$VENV_DIR"
    # shellcheck disable=SC1091
    source "$VENV_DIR/bin/activate"

    pip install --upgrade pip setuptools wheel
    pip install -r requirements.txt
    pip install pyinstaller

    echo "==> Running PyInstaller"
    pyinstaller --clean --noconfirm migration_insights.spec

    DIST_DIR="$SCRIPT_DIR/dist/${PACKAGE_NAME}"
    if [[ ! -d "$DIST_DIR" ]]; then
        echo "ERROR: PyInstaller output not found at ${DIST_DIR}" >&2
        return 1
    fi
    echo "==> PyInstaller bundle created at ${DIST_DIR}"
}

linux_prepare_staging() {
    STAGING="$SCRIPT_DIR/dist/pkg-staging-${LINUX_DISTRO}"
    rm -rf "$STAGING"

    INSTALL_PREFIX="/opt/${PACKAGE_NAME}"

    mkdir -p "$STAGING/$INSTALL_PREFIX"
    cp -a "$DIST_DIR"/. "$STAGING/$INSTALL_PREFIX/"

    mkdir -p "$STAGING/usr/local/bin"
    cat > "$STAGING/usr/local/bin/${PACKAGE_NAME}" <<WRAPPER
#!/usr/bin/env bash
exec /opt/${PACKAGE_NAME}/${PACKAGE_NAME} "\$@"
WRAPPER
    chmod 755 "$STAGING/usr/local/bin/${PACKAGE_NAME}"

    mkdir -p "$STAGING/usr/lib/systemd/system"
    cp "$SCRIPT_DIR/${PACKAGE_NAME}.service" "$STAGING/usr/lib/systemd/system/"

    mkdir -p "$STAGING/etc/${PACKAGE_NAME}"
    cat > "$STAGING/etc/${PACKAGE_NAME}/env" <<ENVFILE
# Migration Insights configuration
# Uncomment and edit the variables you need.
# See CONFIGURATION.md for the full reference.

# MI_HOST=0.0.0.0
# MI_PORT=3030
# MI_DESTINATION_CONNECTION_STRING=mongodb+srv://user:pass@cluster.mongodb.net/
# MI_PROGRESS_ENDPOINT_URL=localhost:27182
# MI_REFRESH_TIME=10
# MI_INDEX_BUILD_REFRESH_TIME=60
# MI_SSL_ENABLED=false
# MI_SSL_CERT=/etc/${PACKAGE_NAME}/cert.pem
# MI_SSL_KEY=/etc/${PACKAGE_NAME}/key.pem
# LOG_LEVEL=INFO
MI_LOG_FILE=/var/log/${PACKAGE_NAME}/insights.log
ENVFILE
    chmod 600 "$STAGING/etc/${PACKAGE_NAME}/env"

    find "$STAGING" -path '*/.build-id' -type d -exec rm -rf {} + 2>/dev/null || true
}

linux_write_maintainer_scripts() {
    POST_INSTALL=$(mktemp)
    cat > "$POST_INSTALL" <<'SCRIPT'
#!/bin/bash
if ! getent passwd migration-monitoring-insights >/dev/null 2>&1; then
    if [ -x /usr/sbin/nologin ]; then
        _mi_shell=/usr/sbin/nologin
    else
        _mi_shell=/sbin/nologin
    fi
    useradd --system --home-dir /opt/migration-monitoring-insights --shell "$_mi_shell" migration-monitoring-insights
fi
chown -R root:root /opt/migration-monitoring-insights
install -d -o migration-monitoring-insights -g migration-monitoring-insights -m 755 /var/log/migration-monitoring-insights
if [ -f /etc/migration-monitoring-insights/env ]; then
    chown root:migration-monitoring-insights /etc/migration-monitoring-insights/env
    chmod 640 /etc/migration-monitoring-insights/env
    _mi_env_value() {
        sed -n "s/^[[:space:]]*$1=//p" /etc/migration-monitoring-insights/env \
            | head -n 1 \
            | sed -e 's/[[:space:]]*#.*//' -e 's/^["'\'']//' -e 's/["'\'']$//' -e 's/[[:space:]]*$//'
    }
    _mi_grant_tls() {
        _mi_path="$1"
        [ -n "$_mi_path" ] || return 0
        [ -e "$_mi_path" ] || return 0
        _mi_real=$(readlink -f "$_mi_path" 2>/dev/null || realpath "$_mi_path" 2>/dev/null || printf '%s' "$_mi_path")
        case "$_mi_real" in
            /etc/migration-monitoring-insights|/etc/migration-monitoring-insights/*)
                chown root:migration-monitoring-insights "$_mi_real"
                chmod 640 "$_mi_real"
                ;;
            *)
                echo "TLS file $_mi_path is outside /etc/migration-monitoring-insights/."
                echo "Grant the migration-monitoring-insights group read access so the service can use it."
                ;;
        esac
    }
    _mi_grant_tls "$(_mi_env_value MI_SSL_CERT)"
    _mi_grant_tls "$(_mi_env_value MI_SSL_KEY)"
fi
systemctl daemon-reload 2>/dev/null || true
systemctl try-restart migration-monitoring-insights 2>/dev/null || true
echo ""
echo "Migration Insights installed to /opt/migration-monitoring-insights/"
echo ""
echo "  Configure:  /etc/migration-monitoring-insights/env"
echo "  Start:      sudo systemctl start migration-monitoring-insights"
echo "  Status:     sudo systemctl status migration-monitoring-insights"
echo "  Logs:       journalctl -u migration-monitoring-insights -f"
echo ""
SCRIPT

    PRE_UNINSTALL=$(mktemp)
    cat > "$PRE_UNINSTALL" <<'SCRIPT'
#!/bin/bash
# RPM erase passes 0; Debian removal passes remove or purge.
# Upgrade must leave an enabled unit running so post-install can restart it.
if [ "$1" = "0" ] || [ "$1" = "remove" ] || [ "$1" = "purge" ]; then
    systemctl stop migration-monitoring-insights 2>/dev/null || true
    systemctl disable migration-monitoring-insights 2>/dev/null || true
fi
SCRIPT

    POST_UNINSTALL=$(mktemp)
    cat > "$POST_UNINSTALL" <<'SCRIPT'
#!/bin/bash
systemctl daemon-reload 2>/dev/null || true
SCRIPT
}

linux_fpm_iteration() {
    case "$LINUX_DISTRO" in
        amazonlinux) echo "1.amzn" ;;
        rhel)
            if [[ -n "${RHEL_EL_MAJOR:-}" ]]; then
                echo "1.el${RHEL_EL_MAJOR}"
            else
                echo "1.el"
            fi
            ;;
        ubuntu) echo "1.ubuntu" ;;
        debian) echo "1.debian" ;;
        *) echo "1" ;;
    esac
}

linux_build_package() {
    local iteration pkg_output fpm_target
    iteration=$(linux_fpm_iteration)
    pkg_output="$SCRIPT_DIR/dist"

    linux_write_maintainer_scripts

    echo "==> Building ${PACKAGE_FORMAT} package with fpm (target: ${LINUX_DISTRO})"

    if [[ "$PACKAGE_FORMAT" == "rpm" ]]; then
        fpm_target=rpm
        fpm \
            -s dir \
            -t "$fpm_target" \
            -n "$PACKAGE_NAME" \
            -v "$APP_VERSION" \
            --iteration "$iteration" \
            --license "Apache-2.0" \
            --vendor "MongoDB Support" \
            --description "Migration Insights — MongoDB migration monitoring dashboard" \
            --url "https://github.com/mongodb/migration-monitoring-insights" \
            --architecture native \
            --rpm-auto-add-directories \
            --rpm-rpmbuild-define '_build_id_links none' \
            --exclude '**/.build-id' \
            --after-install "$POST_INSTALL" \
            --before-remove "$PRE_UNINSTALL" \
            --after-remove "$POST_UNINSTALL" \
            --config-files "/etc/${PACKAGE_NAME}/env" \
            --replaces migration-insights \
            --conflicts migration-insights \
            --package "$pkg_output" \
            -C "$STAGING" \
            .
    else
        fpm \
            -s dir \
            -t deb \
            -n "$PACKAGE_NAME" \
            -v "$APP_VERSION" \
            --iteration "$iteration" \
            --license "Apache-2.0" \
            --vendor "MongoDB Support" \
            --description "Migration Insights — MongoDB migration monitoring dashboard" \
            --url "https://github.com/mongodb/migration-monitoring-insights" \
            --architecture native \
            --exclude '**/.build-id' \
            --after-install "$POST_INSTALL" \
            --before-remove "$PRE_UNINSTALL" \
            --after-remove "$POST_UNINSTALL" \
            --config-files "/etc/${PACKAGE_NAME}/env" \
            --replaces migration-insights \
            --conflicts migration-insights \
            --package "$pkg_output" \
            -C "$STAGING" \
            .
    fi

    rm -f "$POST_INSTALL" "$PRE_UNINSTALL" "$POST_UNINSTALL"
}

linux_cleanup() {
    deactivate 2>/dev/null || true
    rm -rf "$VENV_DIR" "$STAGING"
}

linux_print_success() {
    local pattern install_cmd
    if [[ "$PACKAGE_FORMAT" == "rpm" ]]; then
        pattern="$SCRIPT_DIR/dist/${PACKAGE_NAME}-*.rpm"
        install_cmd="sudo rpm -i"
    else
        pattern="$SCRIPT_DIR/dist/${PACKAGE_NAME}_*.deb"
        install_cmd="sudo apt install ./"
    fi

    local pkg_file
    pkg_file=$(ls -1 $pattern 2>/dev/null | head -1)
    if [[ -z "$pkg_file" ]]; then
        echo "ERROR: package file not found in dist/" >&2
        return 1
    fi

    echo ""
    echo "==> Package built successfully:"
    echo "    ${pkg_file}"
    echo ""
    echo "    Install on target:"
    if [[ "$PACKAGE_FORMAT" == "rpm" ]]; then
        echo "      ${install_cmd} $(basename "$pkg_file")"
    else
        echo "      ${install_cmd}$(basename "$pkg_file")"
    fi
    echo ""
    echo "    Build on the same or OLDER OS/glibc as your deployment targets."
    echo ""
}

linux_build_main() {
    if [[ "$(uname -s)" != "Linux" ]]; then
        echo "ERROR: Linux package builds must run on Linux (use a VM, container, or CI)." >&2
        exit 1
    fi

    linux_common_init
    linux_verify_os
    linux_read_version

    echo "==> Building Migration Insights v${APP_VERSION} for ${LINUX_DISTRO} (${PACKAGE_FORMAT})"

    linux_check_prereqs
    linux_pyinstaller_bundle
    linux_prepare_staging
    linux_build_package
    linux_cleanup
    linux_print_success
}
