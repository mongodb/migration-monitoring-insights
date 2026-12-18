"""Packaging constraints for the systemd install and release matrix."""
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# Patterns listed in ci/RELEASE_DOWNLOADS.md (with <version> placeholder).
EXPECTED_RELEASE_ASSETS = (
    "migration-monitoring-insights-<version>-macos-arm64",
    "migration-monitoring-insights_<version>-1.ubuntu_amd64.deb",
    "migration-monitoring-insights_<version>-1.ubuntu_arm64.deb",
    "migration-monitoring-insights_<version>-1.debian_amd64.deb",
    "migration-monitoring-insights-<version>-1.amzn.x86_64.rpm",
    "migration-monitoring-insights-<version>-1.amzn.aarch64.rpm",
    "migration-monitoring-insights-<version>-1.el8.x86_64.rpm",
    "migration-monitoring-insights-<version>-1.el8.aarch64.rpm",
    "migration-monitoring-insights-<version>-1.el9.x86_64.rpm",
    "migration-monitoring-insights-<version>-1.el9.aarch64.rpm",
    "migration-monitoring-insights-<version>-1.el10.x86_64.rpm",
    "migration-monitoring-insights-<version>-1.el10.aarch64.rpm",
)


def test_install_tree_is_not_service_writable():
    unit = (ROOT / "migration-monitoring-insights.service").read_text()
    assert "ReadWritePaths=/var/log/migration-monitoring-insights\n" in unit
    assert "/opt/migration-monitoring-insights" not in unit.split("ReadWritePaths=", 1)[1].split("\n", 1)[0]
    log_env = "Environment=MI_LOG_FILE=/var/log/migration-monitoring-insights/insights.log"
    assert log_env in unit
    assert unit.index(log_env) < unit.index("EnvironmentFile=")

    script = (ROOT / "_build_linux_common.sh").read_text()
    assert "chown -R root:root /opt/migration-monitoring-insights" in script
    assert "chown -R migration-monitoring-insights:migration-monitoring-insights /opt/migration-monitoring-insights" not in script
    assert "MI_LOG_FILE=/var/log/${PACKAGE_NAME}/insights.log" in script


def test_build_rhel_accepts_el10_and_rejects_unknown_major():
    script = ROOT / "build_rhel.sh"
    help_text = subprocess.run(
        [str(script), "--help"], check=True, capture_output=True, text=True
    ).stdout
    assert "--el-major 10" in help_text

    bad = subprocess.run(
        [str(script), "--el-major", "11"], capture_output=True, text=True
    )
    assert bad.returncode != 0
    assert "must be 8, 9, or 10" in bad.stderr


def test_debian_build_script_and_fpm_iteration_exist():
    assert (ROOT / "build_debian.sh").is_file()
    common = (ROOT / "_build_linux_common.sh").read_text()
    assert 'debian) echo "1.debian" ;;' in common
    assert "debian)" in common.split("linux_verify_os()", 1)[1].split("linux_print_prereq_help()", 1)[0]


def test_release_downloads_and_workflow_list_same_assets():
    downloads = (ROOT / "ci" / "RELEASE_DOWNLOADS.md").read_text()
    workflow = (ROOT / ".github" / "workflows" / "migration-insights-release.yml").read_text()

    for asset in EXPECTED_RELEASE_ASSETS:
        assert f"`{asset}`" in downloads, asset
        drop_pattern = asset.replace("<version>", "${VERSION}")
        assert f'drop_row_if_missing "{drop_pattern}"' in workflow, drop_pattern

    # Ubuntu 20.04 must not appear as a supported runtime row.
    assert "Ubuntu 20.04 /" not in downloads
    assert "ubuntu:20.04" not in workflow
    assert "ubuntu:22.04" in workflow
    assert "debian:12" in workflow
    assert "rockylinux:10" in workflow


def test_packaging_docs_exclude_unsupported_platforms():
    packaging = (ROOT / "PACKAGING.md").read_text()
    assert "Not published" in packaging
    for needle in ("Ubuntu 20.04", "RHEL 7", "SUSE 15", "ppc64le"):
        assert needle in packaging
    # Supported runtime table must not advertise Ubuntu 20.04.
    matrix = packaging.split("## Official GitHub Release matrix", 1)[1].split(
        "### Not published", 1
    )[0]
    assert "20.04" not in matrix
    assert re.search(r"Ubuntu 22\.04 / 24\.04 / 26\.04 amd64", matrix)
    assert re.search(r"Debian 12 / 13 amd64", matrix)
    assert "el10" in matrix
