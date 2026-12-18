## Downloads

<!-- Full platform list. CI drops rows for assets missing from a partial release. -->

| Platform | Download |
|----------|----------|
| macOS Apple Silicon | `migration-monitoring-insights-<version>-macos-arm64` |
| Ubuntu 22.04 / 24.04 / 26.04 amd64 | `migration-monitoring-insights_<version>-1.ubuntu_amd64.deb` |
| Ubuntu 22.04 / 24.04 / 26.04 arm64 | `migration-monitoring-insights_<version>-1.ubuntu_arm64.deb` |
| Debian 12 / 13 amd64 | `migration-monitoring-insights_<version>-1.debian_amd64.deb` |
| Amazon Linux 2023 x86_64 | `migration-monitoring-insights-<version>-1.amzn.x86_64.rpm` |
| Amazon Linux 2023 aarch64 | `migration-monitoring-insights-<version>-1.amzn.aarch64.rpm` |
| RHEL 8 family x86_64 (Rocky, Alma, CentOS 8) | `migration-monitoring-insights-<version>-1.el8.x86_64.rpm` |
| RHEL 8 family aarch64 | `migration-monitoring-insights-<version>-1.el8.aarch64.rpm` |
| RHEL 9 family x86_64 (Rocky, Alma, RHEL 9) | `migration-monitoring-insights-<version>-1.el9.x86_64.rpm` |
| RHEL 9 family aarch64 | `migration-monitoring-insights-<version>-1.el9.aarch64.rpm` |
| RHEL 10 family x86_64 (Rocky, Alma, RHEL 10) | `migration-monitoring-insights-<version>-1.el10.x86_64.rpm` |
| RHEL 10 family aarch64 | `migration-monitoring-insights-<version>-1.el10.aarch64.rpm` |

Release version: `<version>`.

The Ubuntu `.deb` is built on **22.04** and is intended for 22.04, 24.04, and 26.04 (amd64 and arm64 separately). The Debian `.deb` is built on **Debian 12** and is intended for Debian 12 and 13. Use the RHEL RPM that matches your major version (`el8` / `el9` / `el10`) and architecture; a newer `el*` RPM is not expected to run on an older major.

### Not published

- Ubuntu 20.04 (not a supported runtime)
- RHEL 7 (EOL)
- SUSE 15 / 16 (deferred; run from source if needed)
- RHEL ppc64le (no GitHub Actions runner)

### Quick start

* macOS: `chmod +x migration-monitoring-insights-<version>-macos-arm64 && ./migration-monitoring-insights-<version>-macos-arm64`
  * **First run:** If macOS blocks the app, right-click the file → **Open**, or run `xattr -cr ./migration-monitoring-insights-<version>-macos-arm64` before launching. This is expected for unsigned binaries downloaded from GitHub.
* Ubuntu: `sudo apt install ./migration-monitoring-insights_<version>-1.ubuntu_amd64.deb` (or `_arm64.deb`)
* Debian: `sudo apt install ./migration-monitoring-insights_<version>-1.debian_amd64.deb`
* Amazon Linux 2023 / RHEL 8+: `sudo dnf install ./migration-monitoring-insights-<version>-1.*.rpm` (pick the matching arch / `el*` file)
* Source: use GitHub’s **Source code (zip)** or **Source code (tar.gz)** on the release page

Full installation, upgrade, and build-from-source instructions are in [PACKAGING.md](https://github.com/mongodb/migration-monitoring-insights/blob/master/PACKAGING.md).
