"""Content-addressed build cache (see docs/spec.md)."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path

MISSING = "<missing>"


def _digest(path: Path) -> str:
    try:
        return hashlib.sha256(path.read_bytes()).hexdigest()
    except OSError:
        return MISSING


def compute_key(target, dep_keys, root) -> str:
    root = Path(root)
    payload = {
        "command": target.command,
        "sources": [[rel, _digest(root / rel)] for rel in sorted(target.sources)],
        "deps": [[name, dep_keys[name]] for name in sorted(target.deps)],
    }
    encoded = json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def output_hashes(target, root) -> dict:
    root = Path(root)
    return {rel: _digest(root / rel) for rel in sorted(target.outputs)}


class Cache:
    def __init__(self, path, entries=None):
        self.path = Path(path)
        self.entries = entries or {}

    @classmethod
    def load(cls, path):
        try:
            data = json.loads(Path(path).read_text(encoding="utf-8"))
        except (OSError, ValueError):
            return cls(path)
        if not isinstance(data, dict) or not isinstance(data.get("entries"), dict):
            return cls(path)
        return cls(path, data["entries"])

    def hit(self, target, key: str, root) -> bool:
        entry = self.entries.get(target.name)
        if not isinstance(entry, dict) or entry.get("key") != key:
            return False
        stored = entry.get("outputs")
        if not isinstance(stored, dict):
            return False
        if set(stored) != set(target.outputs):
            return False
        root = Path(root)
        for rel in target.outputs:
            if not (root / rel).is_file():
                return False
            if _digest(root / rel) != stored.get(rel):
                return False
        return True

    def record(self, target, key: str, root) -> None:
        self.entries[target.name] = {"key": key, "outputs": output_hashes(target, root)}

    def save(self) -> None:
        self.path.parent.mkdir(parents=True, exist_ok=True)
        self.path.write_text(
            json.dumps({"entries": self.entries}, indent=2, sort_keys=True),
            encoding="utf-8",
        )
