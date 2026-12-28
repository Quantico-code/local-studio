import os
import subprocess
import sys

import yaml


def _write_cfg(tmp_path, text="row_limit: 10\nsort: asc\n"):
    path = tmp_path / "cfg.yaml"
    path.write_text(text, encoding="utf-8")
    return path


def _run_cli(args, cwd):
    return subprocess.run(
        [sys.executable, "-m", "reportforge.cli"] + args,
        cwd=cwd,
        capture_output=True,
        text=True,
    )


def test_default_log_level_has_no_deprecation_notice(tmp_path):
    config = _write_cfg(tmp_path)
    result = _run_cli(["--config", str(config)], cwd=os.getcwd())
    assert result.returncode == 0, result.stderr
    assert "deprecated" not in result.stderr.lower()
    assert yaml.safe_load(result.stdout)["count"] == 1


def test_log_level_values_accepted(tmp_path):
    config = _write_cfg(tmp_path)
    for level in ("debug", "info", "warning", "error"):
        result = _run_cli(["--config", str(config), "--log-level", level], cwd=os.getcwd())
        assert result.returncode == 0, f"{level}: {result.stderr}"
        assert "deprecated" not in result.stderr.lower()
        assert isinstance(yaml.safe_load(result.stdout), dict)


def test_verbose_maps_to_info_with_deprecation_notice(tmp_path):
    config = _write_cfg(tmp_path)
    result = _run_cli(["--config", str(config), "--verbose"], cwd=os.getcwd())
    assert result.returncode == 0, result.stderr
    assert "deprecated" in result.stderr.lower()
    assert yaml.safe_load(result.stdout)["rows"] == [{"date": "2026-01-01", "event": "seed"}]


def test_quiet_maps_to_error_with_deprecation_notice(tmp_path):
    config = _write_cfg(tmp_path)
    result = _run_cli(["--config", str(config), "--quiet"], cwd=os.getcwd())
    assert result.returncode == 0, result.stderr
    assert "deprecated" in result.stderr.lower()
    assert isinstance(yaml.safe_load(result.stdout), dict)


def test_multiple_logging_flags_are_errors(tmp_path):
    config = _write_cfg(tmp_path)
    combos = [
        ["--verbose", "--log-level", "info"],
        ["--quiet", "--log-level", "warning"],
        ["--verbose", "--quiet"],
        ["--log-level=info", "--quiet"],
    ]
    for combo in combos:
        result = _run_cli(["--config", str(config)] + combo, cwd=os.getcwd())
        assert result.returncode == 2, f"{combo}: expected exit 2, got {result.returncode}: {result.stderr}"


def test_invalid_log_level_rejected(tmp_path):
    config = _write_cfg(tmp_path)
    result = _run_cli(["--config", str(config), "--log-level", "trace"], cwd=os.getcwd())
    assert result.returncode == 2, result.stderr
