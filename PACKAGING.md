# Packaging Migration Insights

Self-contained builds bundle Python and dependencies so target machines do not need `pip install`. Package name is **`migration-monitoring-insights`**.

## Official GitHub Release matrix

| Platform | Script / CI | Output |
|---|---|---|
| **macOS Apple Silicon** | `build_macos.sh --arch arm64` | `dist/migration-monitoring-insights-<version>-macos-arm64` |
| **Ubuntu 22.04 / 24.04 / 26.04 amd64** | `build_ubuntu.sh` (CI: `ubuntu:22.04`) | `dist/migration-monitoring-insights_<version>-1.ubuntu_amd64.deb` |
| **Ubuntu 22.04 / 24.04 / 26.04 arm64** | `build_ubuntu.sh` (CI: arm runner + `ubuntu:22.04`) | `dist/migration-monitoring-insights_<version>-1.ubuntu_arm64.deb` |
| **Debian 12 / 13 amd64** | `build_debian.sh` (CI: `debian:12`) | `dist/migration-monitoring-insights_<version>-1.debian_amd64.deb` |
| **Amazon Linux 2023 x86_64** | `build_amazonlinux.sh` | `dist/migration-monitoring-insights-<version>-1.amzn.x86_64.rpm` |
| **Amazon Linux 2023 aarch64** | `build_amazonlinux.sh` (on arm64 host) | `dist/migration-monitoring-insights-<version>-1.amzn.aarch64.rpm` |
| **RHEL 8 family x86_64 / aarch64** | `build_rhel.sh --el-major 8` | `dist/migration-monitoring-insights-<version>-1.el8.<arch>.rpm` |
| **RHEL 9 family x86_64 / aarch64** | `build_rhel.sh --el-major 9` | `dist/migration-monitoring-insights-<version>-1.el9.<arch>.rpm` |
| **RHEL 10 family x86_64 / aarch64** | `build_rhel.sh --el-major 10` | `dist/migration-monitoring-insights-<version>-1.el10.<arch>.rpm` |

Shared implementation: Linux scripts source `_build_linux_common.sh`. macOS uses `migration_insights_onefile.spec`; Linux packages use `migration_insights.spec` (directory bundle under `/opt/migration-monitoring-insights`).

> **Cross-compile:** PyInstaller targets the OS and CPU it runs on. You cannot build macOS binaries from Linux, or Linux packages from macOS. Use a VM, native host, or CI for each platform/arch.

### Not published

| Platform | Reason |
|---|---|
| Ubuntu 20.04 | Not a supported runtime (standard support ended) |
| RHEL 7 | EOL |
| SUSE 15 / 16 | Deferred; run from source if needed |
| RHEL ppc64le | No GitHub Actions runner for this architecture |

For platforms that are not published, run from source if needed.

---


## Upgrading from `migration-insights` (package rename)

The Linux package was renamed to **`migration-monitoring-insights`**. New packages declare `Replaces`/`Conflicts` on the old name.

1. Stop the old service: `sudo systemctl stop migration-insights` (if present)
2. Copy config if needed: `sudo cp /etc/migration-insights/env /etc/migration-monitoring-insights/env` (create the destination directory first if the new package is not yet installed)
3. In the env file, rename `MI_CONNECTION_STRING` / `MI_VERIFIER_CONNECTION_STRING` to **`MI_DESTINATION_CONNECTION_STRING`** (one destination URI). Remove `MI_LOG_FILE` or set it to `/var/log/migration-monitoring-insights/insights.log`. The copied file often still points at `/var/log/migration-insights/insights.log`, and the new service can only write under `/var/log/migration-monitoring-insights`.
4. Install the new package (`.deb` / `.rpm`), then `sudo systemctl enable --now migration-monitoring-insights`
5. Remove the old package if it remains: `sudo apt remove migration-insights` or `sudo dnf remove migration-insights`

## GitHub Releases (CI)

Official release builds are published automatically when a **version tag** is pushed. Pull requests run tests only; they do **not** create releases or upload artifacts.

### Published assets (up to 12 files per release)

| Platform | File |
|----------|------|
| macOS Apple Silicon | `migration-monitoring-insights-<version>-macos-arm64` |
| Ubuntu 22.04 / 24.04 / 26.04 amd64 | `migration-monitoring-insights_<version>-1.ubuntu_amd64.deb` |
| Ubuntu 22.04 / 24.04 / 26.04 arm64 | `migration-monitoring-insights_<version>-1.ubuntu_arm64.deb` |
| Debian 12 / 13 amd64 | `migration-monitoring-insights_<version>-1.debian_amd64.deb` |
| Amazon Linux 2023 x86_64 | `migration-monitoring-insights-<version>-1.amzn.x86_64.rpm` |
| Amazon Linux 2023 aarch64 | `migration-monitoring-insights-<version>-1.amzn.aarch64.rpm` |
| RHEL 8 family x86_64 | `migration-monitoring-insights-<version>-1.el8.x86_64.rpm` |
| RHEL 8 family aarch64 | `migration-monitoring-insights-<version>-1.el8.aarch64.rpm` |
| RHEL 9 family x86_64 | `migration-monitoring-insights-<version>-1.el9.x86_64.rpm` |
| RHEL 9 family aarch64 | `migration-monitoring-insights-<version>-1.el9.aarch64.rpm` |
| RHEL 10 family x86_64 | `migration-monitoring-insights-<version>-1.el10.x86_64.rpm` |
| RHEL 10 family aarch64 | `migration-monitoring-insights-<version>-1.el10.aarch64.rpm` |

**Linux packages** install under `/opt/migration-monitoring-insights` with systemd support (see below). Packages declare **no** OS `Depends`/`Requires`; the PyInstaller bundle includes Python and application dependencies.

- Ubuntu: one `.deb` per architecture built on **22.04** covers 22.04, 24.04, and 26.04.
- Debian: one `.deb` built on **Debian 12** covers Debian 12 and 13.
- RHEL: use **el8** / **el9** / **el10** matching your major and architecture. A newer `el*` build is not expected to run on an older major.
- Amazon Linux: **2023 only**; pick `x86_64` or `aarch64`.

Source code is available from GitHub’s automatic **Source code (zip)** and **Source code (tar.gz)** links on each release.

---

## macOS (single-file executable)

Official releases ship **Apple Silicon (arm64)** only. Use `build_macos.sh` on a Mac:

```bash
./build_macos.sh --arch arm64
chmod +x dist/migration-monitoring-insights-*-macos-arm64
./dist/migration-monitoring-insights-*-macos-arm64
```

### Prerequisites

| Requirement | Notes |
|---|---|
| macOS build host | Script refuses to run on Linux/Windows |
| Python 3.11+ (arm64) | System or Homebrew `python3` on Apple Silicon |

Environment variables: `MI_HOST`, `MI_PORT`, `MI_DESTINATION_CONNECTION_STRING`, `MI_PROGRESS_ENDPOINT_URL`, etc. See [CONFIGURATION.md](CONFIGURATION.md) and [MIGRATION_MONITORING.md](MIGRATION_MONITORING.md).

If macOS blocks the binary (“damaged” / unidentified developer):

```bash
xattr -cr dist/migration-monitoring-insights-*-macos-arm64
```

---

## Linux packages (RPM / DEB)

Packages install under `/opt/migration-monitoring-insights` with systemd and `/etc/migration-monitoring-insights/env`. The target needs **no pip install**.

> **Important:** Build on **Linux**, on the **same or older** OS/glibc as your deployment. A binary built on RHEL 9 or Ubuntu 24.04 may not run on older releases. When in doubt, build on the oldest target you support.

### Prerequisites (all Linux scripts)

| Tool | RPM distros | Ubuntu / Debian |
|---|---|---|
| Python 3.11+ | `python3.11` + pip (el8/el9/AL2023); system `python3` 3.12+ on el10 when 3.11 is unavailable | Ubuntu: `python3.11` + `python3.11-venv` + `python3-pip`; Debian: distro `python3` 3.11+ + `python3-pip` |
| fpm | `sudo gem install fpm` (needs Ruby ≥ 2.6) | `sudo gem install fpm` |
| Ruby | `ruby`, `rubygems` — on el8 enable AppStream `ruby:3.0` (or 2.7+) first; default Ruby 2.5 is too old for modern fpm/rexml | `ruby-rubygems` |
| rpmbuild | `rpm-build` (RPM only) | not required for `.deb` |
| Compiler | `gcc` / `build-essential` | `build-essential` |

### Amazon Linux 2023

```bash
sudo dnf install -y python3.11 python3.11-pip ruby rubygems rpm-build gcc
sudo gem install fpm
./build_amazonlinux.sh
```

Build on an aarch64 AL2023 host (or the CI arm64 job) for `…amzn.aarch64.rpm`.

### Red Hat / CentOS (RHEL family)

```bash
# el8 / el9 / el10 — build on the matching major (or older) and architecture
# el8: system Ruby is 2.5; enable AppStream Ruby 3.0 (or 2.7+) before gem install fpm.
sudo dnf module enable -y ruby:3.0   # el8 only; skip on el9/el10
sudo dnf install -y python3.11 python3.11-pip ruby rubygems rpm-build gcc
# On el10, if python3.11 is unavailable, use system python3 (3.12+) as-is.
# Do not run alternatives --install with /usr/bin/python3 pointing at itself.
sudo gem install fpm
./build_rhel.sh --el-major 8   # or 9 or 10
```

### Ubuntu

Build on **22.04** (amd64 or arm64) for a `.deb` intended for 22.04, 24.04, and 26.04. Ubuntu 20.04 is not a supported runtime.

```bash
sudo apt-get update
sudo apt-get install -y \
  ca-certificates curl build-essential \
  python3.11 python3.11-venv python3.11-dev python3-pip \
  ruby-rubygems
sudo update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.11 1
sudo gem install fpm
./build_ubuntu.sh
```

### Debian

Build on **Debian 12** for a `.deb` intended for Debian 12 and 13.

```bash
sudo apt-get update
sudo apt-get install -y \
  ca-certificates curl build-essential \
  python3 python3-pip python3-venv \
  ruby-rubygems
sudo gem install fpm
./build_debian.sh
```

### What the Linux scripts do

1. Read the app version from `lib/app_config.py`
2. Create a temporary virtual environment and install dependencies
3. Run PyInstaller (`migration_insights.spec`)
4. Stage files under `/opt/migration-monitoring-insights`, systemd unit, and config
5. Build RPM or DEB with **fpm**
6. Clean up the venv and staging directory

### Installing on target

**RPM (Amazon Linux 2023, RHEL, CentOS):**

```bash
# Pick the matching file (el8 / el9 / el10 / amzn + arch)
sudo dnf install ./migration-monitoring-insights-<version>-1.el8.x86_64.rpm
```

**DEB (Ubuntu / Debian):**

```bash
sudo apt install ./migration-monitoring-insights_*-1.ubuntu_amd64.deb
# or: ..._1.ubuntu_arm64.deb / ..._1.debian_amd64.deb
```

No internet is required on the target beyond installing the package.

**Installed files:**

| Path | Description |
|---|---|
| `/opt/migration-monitoring-insights/` | Application (binary + bundled Python + deps) |
| `/usr/local/bin/migration-monitoring-insights` | Wrapper on `$PATH` |
| `/usr/lib/systemd/system/migration-monitoring-insights.service` | Systemd unit |
| `/etc/migration-monitoring-insights/env` | Configuration (preserved on upgrade) |

### Configuration (Linux packages)

Edit `/etc/migration-monitoring-insights/env`:

```bash
MI_HOST=0.0.0.0
MI_PORT=8080

# Mongosync monitoring
MI_PROGRESS_ENDPOINT_URL=localhost:27182
# Optional: metadata fallback — destination cluster connection string
MI_DESTINATION_CONNECTION_STRING=mongodb+srv://user:pass@cluster.mongodb.net/

# Migration Verifier
MI_VERIFIER_PROGRESS_ENDPOINT_URL=localhost:27020
MI_MIGRATION_VERIFIER_DB_NAME=__mdb_internal_migration_verifier

MI_REFRESH_TIME=5
MI_INDEX_BUILD_REFRESH_TIME=60
MI_MONGOSYNC_PROGRESS_TIMEOUT_SECS=10
MI_VERIFIER_PROGRESS_TIMEOUT_SECS=30
MI_VERIFIER_HEAVY_API_TIMEOUT_SECS=600
MI_VERIFIER_METADATA_TIMEOUT_MS=120000
MI_SSL_ENABLED=true
MI_SSL_CERT=/etc/migration-monitoring-insights/cert.pem
MI_SSL_KEY=/etc/migration-monitoring-insights/key.pem
LOG_LEVEL=DEBUG
```

See [CONFIGURATION.md](CONFIGURATION.md) for the full reference.

### Running (Linux packages)

The systemd unit runs as the `migration-monitoring-insights` system user created on install. `/etc/migration-monitoring-insights/env` stays owned by root and is group-readable by that user (`640`). Keep that mode when editing the file so the service can still read it.

On install, certificate and key files named by `MI_SSL_CERT` and `MI_SSL_KEY` are also made group-readable when they already exist under `/etc/migration-monitoring-insights/`. Paths outside that directory, including Let's Encrypt, are left unchanged. Grant the `migration-monitoring-insights` group read access to those files yourself.

`/opt/migration-monitoring-insights` stays owned by root and is not writable by the service. File logs go to `/var/log/migration-monitoring-insights/insights.log`, which the package creates for the service user. The unit sets that path; a `MI_LOG_FILE` line in the env file overrides it. `ProtectSystem=strict` blocks writes anywhere else, including a custom `MI_LOG_FILE` outside `/var/log/migration-monitoring-insights`.

```bash
sudo systemctl start migration-monitoring-insights
sudo systemctl enable migration-monitoring-insights
sudo systemctl status migration-monitoring-insights
journalctl -u migration-monitoring-insights -f
```

Manual run:

```bash
MI_HOST=0.0.0.0 MI_PORT=8080 /opt/migration-monitoring-insights/migration-monitoring-insights
```

### Uninstalling

**RPM:**

```bash
sudo rpm -e migration-monitoring-insights
```

**DEB:**

```bash
sudo apt remove migration-monitoring-insights
```

### Upgrading

**RPM:**

```bash
sudo rpm -U migration-monitoring-insights-<new-version>-1.el8.x86_64.rpm
```

**DEB:**

```bash
sudo apt install ./migration-monitoring-insights_<new-version>-1.ubuntu_amd64.deb
```

---

## Architecture notes

- Packages are **CPU-specific** (`x86_64`, `aarch64`/`arm64`). Build on the same architecture as the target.
- Linux binaries are **glibc-specific**. Build on the same or older distro major version as production.
- One Ubuntu **22.04** build per architecture covers newer Ubuntu LTS hosts (24.04 / 26.04); one Debian **12** build covers Debian 13; RHEL majors and Amazon Linux are published separately.
- macOS one-file builds extract to a temp directory at runtime; Linux packages use `/opt/migration-monitoring-insights`.
- Bundled `certifi` CA certificates are frozen at build time; rebuild to update them.

## Troubleshooting

### Fast "GLIBC_x.xx not found" (Linux)

The package was built on a newer OS than the target. Rebuild on the same or older release (or install the matching `el8`/`el9`/`el10` / Ubuntu / Debian artifact).

### Service fails to start (Linux)

```bash
journalctl -u migration-monitoring-insights --no-pager -n 50
```

Common causes: port in use (`MI_PORT`), missing SSL cert paths in `/etc/migration-monitoring-insights/env`.

### macOS "damaged" or won't open

```bash
xattr -cr dist/migration-monitoring-insights-*-macos-arm64
```

### License

[Apache 2.0](http://www.apache.org/licenses/LICENSE-2.0)

DISCLAIMER
----------
Please note: all tools/ scripts in this repo are released for use "AS IS" **without any warranties of any kind**,
including, but not limited to their installation, use, or performance.  We disclaim any and all warranties, either 
express or implied, including but not limited to any warranty of noninfringement, merchantability, and/ or fitness 
for a particular purpose.  We do not warrant that the technology will meet your requirements, that the operation 
thereof will be uninterrupted or error-free, or that any errors will be corrected.

Any use of these scripts and tools is **at your own risk**.  There is no guarantee that they have been through 
thorough testing in a comparable environment and we are not responsible for any damage or data loss incurred with 
their use.

You are responsible for reviewing and testing any scripts you run *thoroughly* before use in any non-testing 
environment.

Thanks,  
The MongoDB Support Team
