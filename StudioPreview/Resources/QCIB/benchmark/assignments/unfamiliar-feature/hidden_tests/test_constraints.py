import ast
import inspect
import sys
import tomllib
from pathlib import Path

from ledgerkit import storage
from ledgerkit.ledger import Ledger


def _stdlib():
    return set(sys.stdlib_module_names) | {"__future__", "ledgerkit", "pytest"}


def test_no_third_party_imports():
    allowed = _stdlib()
    for path in sorted(Path("ledgerkit").glob("*.py")):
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


def test_public_api_signatures_preserved():
    def names(fn):
        return list(inspect.signature(fn).parameters)

    assert names(Ledger.add_entry) == ["self", "date", "description", "amount"]
    assert names(Ledger.balance) == ["self"]
    assert names(Ledger.sorted_entries) == ["self"]
    assert names(storage.load) == ["path"]
    assert names(storage.save) == ["ledger", "path"]


def test_export_csv_signature():
    params = list(inspect.signature(Ledger.export_csv).parameters)
    assert params[:2] == ["self", "path"]
    assert "start" in params and "end" in params
