import ast
import contextlib
import inspect
import io
import json
import os
from pathlib import Path

import pytest

import minibuild.cache as cache_mod
import minibuild.cli as cli_mod
import minibuild.graph as graph_mod
import minibuild.model as model_mod
import minibuild.runner as runner_mod
from minibuild.model import BuildError, Target


def _write_spec(tmp_path, payload):
    path = tmp_path / "spec.json"
    path.write_text(json.dumps(payload), encoding="utf-8")
    return path


def test_public_api_signatures():
    assert list(inspect.signature(graph_mod.plan_targets).parameters) == ["targets"]
    assert list(inspect.signature(model_mod.load_spec).parameters) == ["path"]
    assert list(inspect.signature(cache_mod.compute_key).parameters) == ["target", "dep_keys", "root"]
    assert list(inspect.signature(runner_mod.run_build).parameters) == [
        "targets", "cache_path", "root", "execute",
    ]


def test_compute_key_is_deterministic_and_sensitive(tmp_path):
    source = tmp_path / "a.txt"
    source.write_text("one", encoding="utf-8")
    target = Target(name="t", command="cc", deps=("dep",), sources=("a.txt",))
    key = cache_mod.compute_key(target, {"dep": "D1"}, tmp_path)
    assert isinstance(key, str)
    assert len(key) >= 16
    assert cache_mod.compute_key(target, {"dep": "D1"}, tmp_path) == key

    os.utime(source, (1_000_000_000, 1_000_000_000))
    assert cache_mod.compute_key(target, {"dep": "D1"}, tmp_path) == key

    assert cache_mod.compute_key(target, {"dep": "D2"}, tmp_path) != key

    source.write_text("two", encoding="utf-8")
    changed_source = cache_mod.compute_key(target, {"dep": "D1"}, tmp_path)
    assert changed_source != key

    changed_command = Target(name="t", command="c++", deps=("dep",), sources=("a.txt",))
    assert cache_mod.compute_key(changed_command, {"dep": "D1"}, tmp_path) != changed_source

    extra_source = Target(name="t", command="cc", deps=("dep",), sources=("a.txt", "b.txt"))
    assert cache_mod.compute_key(extra_source, {"dep": "D1"}, tmp_path) != changed_source


def test_load_spec_rejects_malformed_specs(tmp_path):
    bad_payloads = [
        [],
        {},
        {"targets": "nope"},
        {"targets": [{"command": "x"}]},
        {"targets": [{"name": "", "command": "x"}]},
        {"targets": [{"name": "a"}]},
        {"targets": [{"name": "a", "command": 3}]},
        {"targets": [{"name": "a", "command": "x", "deps": "b"}]},
        {"targets": [{"name": "a", "command": "x", "deps": [1]}]},
        {"targets": [{"name": "a", "command": "x", "sources": "s"}]},
        {"targets": [{"name": "a", "command": "x", "outputs": {}}]},
    ]
    for index, payload in enumerate(bad_payloads):
        path = tmp_path / f"bad-{index}.json"
        path.write_text(json.dumps(payload), encoding="utf-8")
        with pytest.raises(BuildError):
            model_mod.load_spec(path)

    broken = tmp_path / "broken.json"
    broken.write_text("{not json", encoding="utf-8")
    with pytest.raises(BuildError):
        model_mod.load_spec(broken)

    with pytest.raises(BuildError):
        model_mod.load_spec(tmp_path / "missing.json")


def test_load_spec_parses_valid_targets_with_defaults(tmp_path):
    path = _write_spec(tmp_path, {
        "targets": [
            {"name": "a", "command": "echo a", "deps": ["b"], "sources": ["s"], "outputs": ["o"]},
            {"name": "b", "command": "echo b"},
        ]
    })
    targets = model_mod.load_spec(path)
    assert targets == [
        Target(name="a", command="echo a", deps=("b",), sources=("s",), outputs=("o",)),
        Target(name="b", command="echo b", deps=(), sources=(), outputs=()),
    ]


def test_core_modules_do_not_import_cli():
    for filename in ("model.py", "graph.py", "cache.py", "runner.py"):
        tree = ast.parse((Path("minibuild") / filename).read_text(encoding="utf-8"))
        for node in ast.walk(tree):
            if isinstance(node, ast.Import):
                for alias in node.names:
                    assert alias.name != "minibuild.cli" and alias.name != "cli", filename
            elif isinstance(node, ast.ImportFrom):
                module = node.module or ""
                if node.level and module == "cli":
                    raise AssertionError(f"{filename} imports the CLI module")
                assert module != "minibuild.cli", filename
                if module == "minibuild":
                    assert all(alias.name != "cli" for alias in node.names), filename


def test_cli_delegates_to_runner_run_build_through_module(tmp_path):
    spec = _write_spec(tmp_path, {"targets": [{"name": "ok", "command": "true"}]})
    cache = tmp_path / "cache.json"
    called = {}
    original = runner_mod.run_build

    def fake(targets, cache_path, root=None, execute=None):
        called["targets"] = list(targets)
        called["cache_path"] = str(cache_path)
        called["root"] = str(root)
        return {"executed": ["ok"], "skipped": [], "failed": None}

    runner_mod.run_build = fake
    buffer = io.StringIO()
    try:
        with contextlib.redirect_stdout(buffer):
            code = cli_mod.main([
                "--spec", str(spec),
                "--cache", str(cache),
                "--root", str(tmp_path),
            ])
    finally:
        runner_mod.run_build = original

    assert code == 0
    assert called, "the CLI must call minibuild.runner.run_build"
    assert [target.name for target in called["targets"]] == ["ok"]
    assert Path(called["cache_path"]) == cache
    assert Path(called["root"]) == tmp_path
    assert json.loads(buffer.getvalue()) == {"executed": ["ok"], "skipped": [], "failed": None}
