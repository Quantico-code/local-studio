from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path


class BuildError(Exception):
    """Raised when a build spec or dependency graph cannot be built."""


@dataclass(frozen=True)
class Target:
    name: str
    command: str
    deps: tuple[str, ...] = ()
    sources: tuple[str, ...] = ()
    outputs: tuple[str, ...] = ()


def _string_list(row: dict, key: str, name: str) -> tuple[str, ...]:
    value = row.get(key, [])
    if not isinstance(value, list) or not all(isinstance(item, str) for item in value):
        raise BuildError(f"target {name!r}: {key!r} must be a list of strings")
    return tuple(value)


def load_spec(path) -> list[Target]:
    """Load and validate a build specification JSON file."""
    path = Path(path)
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as error:
        raise BuildError(f"cannot read spec {path}: {error}") from error
    try:
        data = json.loads(text)
    except json.JSONDecodeError as error:
        raise BuildError(f"invalid JSON in spec {path}: {error}") from error
    if not isinstance(data, dict) or not isinstance(data.get("targets"), list):
        raise BuildError("spec must be an object with a 'targets' list")
    targets = []
    for row in data["targets"]:
        if not isinstance(row, dict):
            raise BuildError("each target must be an object")
        name = row.get("name")
        command = row.get("command")
        if not isinstance(name, str) or not name:
            raise BuildError("target name must be a non-empty string")
        if not isinstance(command, str):
            raise BuildError(f"target {name!r}: command must be a string")
        targets.append(
            Target(
                name=name,
                command=command,
                deps=_string_list(row, "deps", name),
                sources=_string_list(row, "sources", name),
                outputs=_string_list(row, "outputs", name),
            )
        )
    return targets
