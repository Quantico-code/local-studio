import copy
import os
import subprocess
import sys
from pathlib import Path

import yaml


def _write_cfg(tmp_path, text):
    path = tmp_path / "cfg.yaml"
    path.write_text(text, encoding="utf-8")
    return path


def test_public_api_unchanged():
    from reportforge.config import load_config
    from reportforge.report import build

    assert callable(load_config)
    assert callable(build)


def test_load_config_returns_exactly_the_v04_keys(tmp_path):
    from reportforge.config import load_config

    config = load_config(_write_cfg(tmp_path, "row_limit: 10\nsort: asc\noffset: 2\ndedupe: true\n"))
    assert config == {"row_limit": 10, "sort": "asc", "offset": 2, "dedupe": True}
    assert set(config) == {"row_limit", "sort", "offset", "dedupe"}
    assert isinstance(config["row_limit"], int)
    assert isinstance(config["offset"], int)
    assert isinstance(config["dedupe"], bool)


def test_legacy_example_config_loads(tmp_path):
    from reportforge.config import load_config

    config = load_config("examples/basic.yaml")
    assert config == {"row_limit": 25, "sort": "desc", "offset": 0, "dedupe": False}


def test_build_applies_defaults_for_missing_keys():
    from reportforge.report import build

    rows = [
        {"date": "2026-01-01", "event": "a"},
        {"date": "2026-02-01", "event": "b"},
        {"date": "2026-03-01", "event": "c"},
    ]
    out = build(rows, {})
    assert [row["event"] for row in out["rows"]] == ["c", "b", "a"]
    assert out["count"] == 3
    assert len(build([], {})["rows"]) == 0


def test_build_does_not_mutate_inputs():
    from reportforge.report import build

    rows = [
        {"date": "2026-02-01", "event": "b", "extra": {"nested": 1}},
        {"date": "2026-01-01", "event": "a", "extra": {"nested": 2}},
    ]
    original = copy.deepcopy(rows)
    config = {"row_limit": 1, "sort": "asc", "offset": 0, "dedupe": False}
    build(rows, config)
    assert rows == original
    assert config == {"row_limit": 1, "sort": "asc", "offset": 0, "dedupe": False}


def test_build_passes_extra_keys_through_untouched():
    from reportforge.report import build

    rows = [{"date": "2026-01-01", "event": "a", "value": 42, "label": "kept"}]
    out = build(rows, {"row_limit": 10, "sort": "asc"})
    assert out["rows"] == [{"date": "2026-01-01", "event": "a", "value": 42, "label": "kept"}]


def test_cli_prints_yaml_and_exits_zero(tmp_path):
    config = _write_cfg(tmp_path, "row_limit: 10\nsort: desc\n")
    result = subprocess.run(
        [sys.executable, "-m", "reportforge.cli", "--config", str(config)],
        cwd=os.getcwd(),
        capture_output=True,
        text=True,
    )
    assert result.returncode == 0, result.stderr
    out = yaml.safe_load(result.stdout)
    assert out["count"] == 1
    assert out["rows"][0]["event"] == "seed"
