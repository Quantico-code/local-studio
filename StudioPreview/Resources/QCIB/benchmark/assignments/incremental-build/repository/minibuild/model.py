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


def load_spec(path) -> list[Target]:
    """Load a build specification JSON file into Target objects."""
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    targets = []
    for row in data["targets"]:
        targets.append(
            Target(
                name=row["name"],
                command=row["command"],
                deps=tuple(row.get("deps", [])),
                sources=tuple(row.get("sources", [])),
                outputs=tuple(row.get("outputs", [])),
            )
        )
    return targets
