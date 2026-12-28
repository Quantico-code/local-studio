from __future__ import annotations

import subprocess
from pathlib import Path

from .cache import Cache, compute_key
from .graph import plan_targets


def _default_execute(command: str, cwd: Path) -> int:
    return subprocess.run(command, shell=True, cwd=str(cwd)).returncode


def run_build(targets, cache_path, root=None, execute=None) -> dict:
    """Build targets in dependency order with a content-addressed cache."""
    root_path = Path(root) if root is not None else Path.cwd()
    plan = plan_targets(targets)
    cache = Cache.load(cache_path)
    runner = execute if execute is not None else _default_execute
    result = {"executed": [], "skipped": [], "failed": None}
    keys = {}

    for target in plan:
        dep_keys = {dep: keys[dep] for dep in target.deps}
        key = compute_key(target, dep_keys, root_path)
        keys[target.name] = key

        if cache.hit(target, key, root_path):
            result["skipped"].append(target.name)
            continue

        code = runner(target.command, root_path)
        result["executed"].append(target.name)
        if code != 0:
            result["failed"] = target.name
            break
        if any(not (root_path / rel).is_file() for rel in target.outputs):
            result["failed"] = target.name
            break

        cache.record(target, key, root_path)
        cache.save()

    return result
