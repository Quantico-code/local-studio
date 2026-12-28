import json
import os
from pathlib import Path

import ledgerkit.cli as cli
from ledgerkit.ledger import Ledger


def _fixture(tmp_path):
    path = tmp_path / "ledger.json"
    path.write_text(json.dumps([
        {"date": "2026-01-05", "description": "coffee", "amount": -3.75},
        {"date": "2026-02-10", "description": "invoice", "amount": 400.0},
    ]), encoding="utf-8")
    return path


def test_cli_delegates_to_ledger_export_csv(tmp_path):
    fixture = _fixture(tmp_path)
    out = tmp_path / "out.csv"
    calls = {}
    original = Ledger.export_csv

    def spy(self, path, start=None, end=None):
        calls["path"] = str(path)
        calls["start"] = start
        calls["end"] = end
        return original(self, path, start=start, end=end)

    Ledger.export_csv = spy
    try:
        code = cli.main([
            "--file", str(fixture), "export",
            "--out", str(out),
            "--from", "2026-01-05", "--to", "2026-02-10",
        ])
    finally:
        Ledger.export_csv = original

    assert code == 0
    assert calls, "the CLI must use Ledger.export_csv, not its own copy of the logic"
    assert Path(calls["path"]) == out
    assert calls["start"] == "2026-01-05"
    assert calls["end"] == "2026-02-10"
    assert out.exists()


def test_cli_default_export_goes_through_the_method(tmp_path):
    fixture = _fixture(tmp_path)
    workspace = os.getcwd()
    default_output = Path(workspace) / "export.csv"
    default_output.unlink(missing_ok=True)
    original = Ledger.export_csv
    called = {"n": 0}

    def spy(self, path, start=None, end=None):
        called["n"] += 1
        return original(self, path, start=start, end=end)

    Ledger.export_csv = spy
    try:
        code = cli.main(["--file", str(fixture), "export"])
    finally:
        Ledger.export_csv = original
        default_output.unlink(missing_ok=True)

    assert code == 0
    assert called["n"] == 1


def test_ledger_module_has_no_cli_dependency():
    # The core library must remain importable without the CLI module.
    source = Path("ledgerkit/ledger.py").read_text(encoding="utf-8")
    assert "cli" not in source.replace("double-entry", "")
