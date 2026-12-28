import ast
import json
import os
import subprocess
import sys
import tomllib
from pathlib import Path


def _write_spec(tmp_path, payload, name="spec.json"):
    path = tmp_path / name
    path.write_text(json.dumps(payload), encoding="utf-8")
    return path


def _run_cli(args, cwd):
    return subprocess.run(
        [sys.executable, "-m", "minibuild.cli"] + args,
        cwd=cwd,
        capture_output=True,
        text=True,
    )


def test_no_third_party_imports():
    allowed = set(sys.stdlib_module_names) | {"__future__", "minibuild", "pytest"}
    for path in sorted(Path("minibuild").glob("*.py")):
        tree = ast.parse(path.read_text(encoding="utf-8"))
        for node in ast.walk(tree):
            if isinstance(node, ast.Import):
                for alias in node.names:
                    top = alias.name.split(".")[0]
                    assert top in allowed, f"{path}: third-party import {alias.name}"
            elif isinstance(node, ast.ImportFrom):
                if node.level:
                    continue
                top = (node.module or "").split(".")[0]
                assert top in allowed, f"{path}: third-party import {node.module}"


def test_pyproject_declares_no_dependencies():
    data = tomllib.loads(Path("pyproject.toml").read_text(encoding="utf-8"))
    assert data.get("project", {}).get("dependencies", []) == []


def test_cli_success_then_cache_hit_json_summary(tmp_path):
    spec = _write_spec(tmp_path, {"targets": [{"name": "ok", "command": "true"}]})
    cache = tmp_path / "cache.json"
    args = [
        "--spec", str(spec),
        "--cache", str(cache),
        "--root", str(tmp_path),
    ]
    first = _run_cli(args, cwd=os.getcwd())
    assert first.returncode == 0, first.stderr
    payload = json.loads(first.stdout)
    assert payload == {"executed": ["ok"], "skipped": [], "failed": None}
    assert set(payload) == {"executed", "skipped", "failed"}

    second = _run_cli(args, cwd=os.getcwd())
    assert second.returncode == 0, second.stderr
    payload = json.loads(second.stdout)
    assert payload == {"executed": [], "skipped": ["ok"], "failed": None}


def test_cli_failed_target_exits_1_with_summary(tmp_path):
    spec = _write_spec(tmp_path, {"targets": [{"name": "bad", "command": "false"}]})
    result = _run_cli(
        ["--spec", str(spec), "--cache", str(tmp_path / "cache.json"), "--root", str(tmp_path)],
        cwd=os.getcwd(),
    )
    assert result.returncode == 1, result.stderr
    payload = json.loads(result.stdout)
    assert payload == {"executed": ["bad"], "skipped": [], "failed": "bad"}


def test_cli_spec_and_plan_errors_exit_2(tmp_path):
    cycle = _write_spec(tmp_path, {"targets": [
        {"name": "a", "command": "true", "deps": ["b"]},
        {"name": "b", "command": "true", "deps": ["a"]},
    ]}, "cycle.json")
    result = _run_cli(
        ["--spec", str(cycle), "--cache", str(tmp_path / "cache.json"), "--root", str(tmp_path)],
        cwd=os.getcwd(),
    )
    assert result.returncode == 2, result.stdout + result.stderr
    assert result.stderr.strip() != ""

    unknown = _write_spec(tmp_path, {"targets": [
        {"name": "a", "command": "true", "deps": ["ghost"]},
    ]}, "unknown.json")
    result = _run_cli(
        ["--spec", str(unknown), "--cache", str(tmp_path / "cache.json"), "--root", str(tmp_path)],
        cwd=os.getcwd(),
    )
    assert result.returncode == 2
    assert result.stderr.strip() != ""

    broken = tmp_path / "broken.json"
    broken.write_text("{not json", encoding="utf-8")
    result = _run_cli(
        ["--spec", str(broken), "--cache", str(tmp_path / "cache.json"), "--root", str(tmp_path)],
        cwd=os.getcwd(),
    )
    assert result.returncode == 2
    assert result.stderr.strip() != ""
