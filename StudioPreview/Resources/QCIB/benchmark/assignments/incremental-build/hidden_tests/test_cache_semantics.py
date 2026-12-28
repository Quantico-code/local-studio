import json
import os
from pathlib import Path

from minibuild.model import Target
from minibuild.runner import run_build


def _write(root, rel, text):
    path = Path(root) / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")
    return path


def _execute(writes=(), code=0, log=None):
    def execute(command, cwd):
        if log is not None:
            log.append(command)
        for rel, text in writes:
            target = Path(cwd) / rel
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(text, encoding="utf-8")
        return code
    return execute


def test_second_run_skips_target_without_outputs(tmp_path):
    _write(tmp_path, "src.txt", "hello")
    target = Target(name="t", command="compile", sources=("src.txt",))
    cache = tmp_path / "cache.json"
    first_log = []
    first = run_build([target], cache, root=tmp_path, execute=_execute(log=first_log))
    assert first == {"executed": ["t"], "skipped": [], "failed": None}
    assert first_log == ["compile"]

    second_log = []
    second = run_build([target], cache, root=tmp_path, execute=_execute(log=second_log))
    assert second == {"executed": [], "skipped": ["t"], "failed": None}
    assert second_log == []


def test_source_content_change_invalidates_cache(tmp_path):
    source = _write(tmp_path, "src.txt", "one")
    target = Target(name="t", command="compile", sources=("src.txt",))
    cache = tmp_path / "cache.json"
    run_build([target], cache, root=tmp_path, execute=_execute())
    assert run_build([target], cache, root=tmp_path, execute=_execute())["skipped"] == ["t"]

    source.write_text("two", encoding="utf-8")
    result = run_build([target], cache, root=tmp_path, execute=_execute())
    assert result == {"executed": ["t"], "skipped": [], "failed": None}


def test_touching_source_mtime_keeps_cache_hit(tmp_path):
    source = _write(tmp_path, "src.txt", "same")
    target = Target(name="t", command="compile", sources=("src.txt",))
    cache = tmp_path / "cache.json"
    run_build([target], cache, root=tmp_path, execute=_execute())
    os.utime(source, (1_000_000_000, 1_000_000_000))
    result = run_build([target], cache, root=tmp_path, execute=_execute())
    assert result == {"executed": [], "skipped": ["t"], "failed": None}


def test_command_change_invalidates_cache(tmp_path):
    _write(tmp_path, "src.txt", "same")
    cache = tmp_path / "cache.json"
    first = Target(name="t", command="compile -O1", sources=("src.txt",))
    second = Target(name="t", command="compile -O2", sources=("src.txt",))
    run_build([first], cache, root=tmp_path, execute=_execute())
    result = run_build([second], cache, root=tmp_path, execute=_execute())
    assert result == {"executed": ["t"], "skipped": [], "failed": None}


def test_outputs_are_verified_by_existence_and_content(tmp_path):
    target = Target(name="t", command="build", outputs=("out.txt",))
    cache = tmp_path / "cache.json"
    writes = [("out.txt", "result")]
    assert run_build([target], cache, root=tmp_path, execute=_execute(writes=writes))["executed"] == ["t"]
    assert run_build([target], cache, root=tmp_path, execute=_execute(writes=writes))["skipped"] == ["t"]

    (tmp_path / "out.txt").unlink()
    assert run_build([target], cache, root=tmp_path, execute=_execute(writes=writes))["executed"] == ["t"]
    assert run_build([target], cache, root=tmp_path, execute=_execute(writes=writes))["skipped"] == ["t"]

    (tmp_path / "out.txt").write_text("tampered", encoding="utf-8")
    assert run_build([target], cache, root=tmp_path, execute=_execute(writes=writes))["executed"] == ["t"]


def test_dependency_source_change_cascades(tmp_path):
    source = _write(tmp_path, "lib.src", "v1")
    lib = Target(name="lib", command="build lib", sources=("lib.src",), outputs=("lib.out",))
    app = Target(name="app", command="build app", deps=("lib",), outputs=("app.out",))
    cache = tmp_path / "cache.json"
    log = []

    def execute(command, cwd):
        log.append(command)
        name = command.rsplit(" ", 1)[1]
        _write(cwd, f"{name}.out", "built")
        return 0

    first = run_build([lib, app], cache, root=tmp_path, execute=execute)
    assert first == {"executed": ["lib", "app"], "skipped": [], "failed": None}

    log.clear()
    second = run_build([lib, app], cache, root=tmp_path, execute=execute)
    assert second == {"executed": [], "skipped": ["lib", "app"], "failed": None}
    assert log == []

    source.write_text("v2", encoding="utf-8")
    log.clear()
    third = run_build([lib, app], cache, root=tmp_path, execute=execute)
    assert third == {"executed": ["lib", "app"], "skipped": [], "failed": None}
    assert log == ["build lib", "build app"]


def test_failed_target_is_not_cached_and_earlier_successes_persist(tmp_path):
    a = Target(name="a", command="build a", outputs=("a.out",))
    b = Target(name="b", command="build b", deps=("a",), outputs=("b.out",))
    c = Target(name="c", command="build c", outputs=("c.out",))
    cache = tmp_path / "cache.json"

    def execute(command, cwd):
        name = command.rsplit(" ", 1)[1]
        if name == "b":
            return 1
        _write(cwd, f"{name}.out", "built")
        return 0

    first = run_build([a, b, c], cache, root=tmp_path, execute=execute)
    assert first == {"executed": ["a", "b"], "skipped": [], "failed": "b"}

    def succeed(command, cwd):
        name = command.rsplit(" ", 1)[1]
        _write(cwd, f"{name}.out", "built")
        return 0

    second = run_build([a, b, c], cache, root=tmp_path, execute=succeed)
    assert second == {"executed": ["b", "c"], "skipped": ["a"], "failed": None}
    third = run_build([a, b, c], cache, root=tmp_path, execute=succeed)
    assert third == {"executed": [], "skipped": ["a", "b", "c"], "failed": None}


def test_missing_source_is_a_changing_sentinel(tmp_path):
    target = Target(name="t", command="compile", sources=("later.txt",))
    cache = tmp_path / "cache.json"
    assert run_build([target], cache, root=tmp_path, execute=_execute())["executed"] == ["t"]
    _write(tmp_path, "later.txt", "now present")
    assert run_build([target], cache, root=tmp_path, execute=_execute())["executed"] == ["t"]
    assert run_build([target], cache, root=tmp_path, execute=_execute())["skipped"] == ["t"]


def test_corrupt_cache_file_recovers_as_empty(tmp_path):
    _write(tmp_path, "src.txt", "x")
    target = Target(name="t", command="compile", sources=("src.txt",))
    cache = tmp_path / "cache.json"
    cache.write_text("not json {{", encoding="utf-8")
    first = run_build([target], cache, root=tmp_path, execute=_execute())
    assert first == {"executed": ["t"], "skipped": [], "failed": None}
    json.loads(cache.read_text(encoding="utf-8"))
    assert run_build([target], cache, root=tmp_path, execute=_execute())["skipped"] == ["t"]

    cache.write_text("[]", encoding="utf-8")
    third = run_build([target], cache, root=tmp_path, execute=_execute())
    assert third == {"executed": ["t"], "skipped": [], "failed": None}


def test_cache_parent_directories_are_created(tmp_path):
    _write(tmp_path, "src.txt", "x")
    target = Target(name="t", command="compile", sources=("src.txt",))
    cache = tmp_path / "deep" / "nested" / "cache.json"
    result = run_build([target], cache, root=tmp_path, execute=_execute())
    assert result == {"executed": ["t"], "skipped": [], "failed": None}
    assert cache.exists()
    json.loads(cache.read_text(encoding="utf-8"))
    assert run_build([target], cache, root=tmp_path, execute=_execute())["skipped"] == ["t"]
