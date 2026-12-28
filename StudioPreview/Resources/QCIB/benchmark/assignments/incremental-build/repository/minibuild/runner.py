from __future__ import annotations

import subprocess
from pathlib import Path

from .graph import plan_targets


def run_build(targets, cache_path, root=None, execute=None) -> dict:
    """Build targets in dependency order (see docs/spec.md)."""
    root_path = Path(root) if root is not None else Path.cwd()
    result = {"executed": [], "skipped": [], "failed": None}
    for target in plan_targets(targets):
        if execute is not None:
            code = execute(target.command, root_path)
        else:
            code = subprocess.run(target.command, shell=True, cwd=str(root_path)).returncode
        result["executed"].append(target.name)
        if code != 0:
            result["failed"] = target.name
    return result
