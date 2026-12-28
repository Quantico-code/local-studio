import json
from pathlib import Path

import pytest

from minibuild.model import BuildError, Target
from minibuild.runner import run_build


def _execute(codes=None, writes=None, log=None):
    codes = codes or {}
    writes = writes or {}

    def execute(command, cwd):
        if log is not None:
            log.append(command)
        if command in writes:
            target = Path(cwd) / writes[command]
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text("built", encoding="utf-8")
        return codes.get(command, 0)

    return execute


def test_failure_stops_build_and_summary_keys_are_exact(tmp_path):
    targets = [
        Target(name="a", command="cmd a"),
        Target(name="b", command="cmd b"),
        Target(name="c", command="cmd c"),
    ]
    log = []
    result = run_build(
        targets,
        tmp_path / "cache.json",
        root=tmp_path,
        execute=_execute(codes={"cmd b": 1}, log=log),
    )
    assert result == {"executed": ["a", "b"], "skipped": [], "failed": "b"}
    assert set(result) == {"executed", "skipped", "failed"}
    assert log == ["cmd a", "cmd b"]


def test_zero_exit_with_missing_output_is_a_failure(tmp_path):
    target = Target(name="t", command="build", outputs=("out.txt",))
    cache = tmp_path / "cache.json"
    first = run_build([target], cache, root=tmp_path, execute=_execute())
    assert first == {"executed": ["t"], "skipped": [], "failed": "t"}

    second = run_build(
        [target], cache, root=tmp_path,
        execute=_execute(writes={"build": "out.txt"}),
    )
    assert second == {"executed": ["t"], "skipped": [], "failed": None}
    third = run_build(
        [target], cache, root=tmp_path,
        execute=_execute(writes={"build": "out.txt"}),
    )
    assert third == {"executed": [], "skipped": ["t"], "failed": None}


def test_execute_receives_command_and_root_path(tmp_path):
    seen = []

    def execute(command, cwd):
        seen.append((command, cwd))
        return 0

    target = Target(name="t", command="make all")
    run_build([target], tmp_path / "cache.json", root=tmp_path, execute=execute)
    assert seen == [("make all", tmp_path)]
    assert isinstance(seen[0][1], Path)


def test_default_execute_runs_shell_in_root(tmp_path):
    target = Target(name="t", command="printf hi > out.txt", outputs=("out.txt",))
    cache = tmp_path / "cache.json"
    first = run_build([target], cache, root=tmp_path)
    assert first == {"executed": ["t"], "skipped": [], "failed": None}
    assert (tmp_path / "out.txt").read_text(encoding="utf-8") == "hi"
    second = run_build([target], cache, root=tmp_path)
    assert second == {"executed": [], "skipped": ["t"], "failed": None}


def test_default_execute_reports_nonzero_exit(tmp_path):
    target = Target(name="t", command="exit 3")
    result = run_build([target], tmp_path / "cache.json", root=tmp_path)
    assert result == {"executed": ["t"], "skipped": [], "failed": "t"}


def test_partial_cache_lists_stay_in_plan_order(tmp_path):
    cache = tmp_path / "cache.json"
    first_targets = [
        Target(name="a", command="cmd a"),
        Target(name="b", command="cmd b"),
        Target(name="c", command="cmd c"),
    ]
    run_build(first_targets, cache, root=tmp_path, execute=_execute())

    changed = [
        Target(name="a", command="cmd a"),
        Target(name="b", command="cmd b"),
        Target(name="c", command="cmd c v2"),
    ]
    result = run_build(changed, cache, root=tmp_path, execute=_execute())
    assert result == {"executed": ["c"], "skipped": ["a", "b"], "failed": None}


def test_run_build_raises_for_cycle(tmp_path):
    targets = [
        Target(name="a", command="a", deps=("b",)),
        Target(name="b", command="b", deps=("a",)),
    ]
    with pytest.raises(BuildError):
        run_build(targets, tmp_path / "cache.json", root=tmp_path, execute=_execute())
