import ast
import sys
import tomllib
from pathlib import Path


def _stdlib():
    return set(sys.stdlib_module_names) | {"__future__", "queueproc", "pytest"}


def test_no_third_party_imports():
    allowed = _stdlib()
    for path in sorted(Path("queueproc").glob("*.py")):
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
