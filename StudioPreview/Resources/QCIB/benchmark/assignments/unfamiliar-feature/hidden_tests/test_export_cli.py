import csv
import json
import os
import subprocess
import sys
from pathlib import Path

LEDGER = [
    {"date": "2026-02-10", "description": "hardware", "amount": -120.5},
    {"date": "2026-01-05", "description": "coffee", "amount": -3.75},
    {"date": "2026-02-10", "description": "invoice", "amount": 400.0},
]

MIXED = [
    {"date": "2026-02-10", "description": "office, supplies", "amount": -12},
    {"date": "2026-01-05", "description": "coffee", "amount": -3.75},
    {"date": "2026-03-01", "description": 'say "hi"', "amount": 10},
    {"date": "2026-02-10", "description": "invoice", "amount": 400.0},
]


def _write_ledger(tmp_path, rows=LEDGER):
    path = tmp_path / "ledger.json"
    path.write_text(json.dumps(rows), encoding="utf-8")
    return path


def _run_cli(args, cwd):
    return subprocess.run(
        [sys.executable, "-m", "ledgerkit.cli"] + args,
        cwd=cwd,
        capture_output=True,
        text=True,
    )


def test_export_creates_sorted_csv(tmp_path):
    fixture = _write_ledger(tmp_path)
    out = tmp_path / "out.csv"
    result = _run_cli(["--file", str(fixture), "export", "--out", str(out)], cwd=os.getcwd())
    assert result.returncode == 0, result.stderr
    assert out.read_text(encoding="utf-8") == (
        "date,description,amount\n"
        "2026-01-05,coffee,-3.75\n"
        "2026-02-10,hardware,-120.50\n"
        "2026-02-10,invoice,400.00\n"
    )
    assert result.stdout.strip() == str(out)


def test_export_default_output_path(tmp_path):
    # The default --out is `export.csv`, relative to the CLI's working directory.
    fixture = _write_ledger(tmp_path)
    workspace = os.getcwd()
    exported = Path(workspace) / "export.csv"
    if exported.exists():
        exported.unlink()
    try:
        result = _run_cli(["--file", str(fixture), "export"], cwd=workspace)
        assert result.returncode == 0, result.stderr
        assert exported.exists(), "export should write ./export.csv by default"
        assert result.stdout.strip() == "export.csv"
        assert exported.read_text(encoding="utf-8").startswith("date,description,amount\n")
    finally:
        exported.unlink(missing_ok=True)


def test_export_from_to_bounds_are_inclusive(tmp_path):
    fixture = _write_ledger(tmp_path)
    out = tmp_path / "filtered.csv"
    result = _run_cli(
        ["--file", str(fixture), "export", "--out", str(out), "--from", "2026-01-05", "--to", "2026-02-10"],
        cwd=os.getcwd(),
    )
    assert result.returncode == 0, result.stderr
    rows = list(csv.reader(out.open(encoding="utf-8", newline="")))
    assert rows == [
        ["date", "description", "amount"],
        ["2026-01-05", "coffee", "-3.75"],
        ["2026-02-10", "hardware", "-120.50"],
        ["2026-02-10", "invoice", "400.00"],
    ]


def test_export_only_from_or_only_to(tmp_path):
    fixture = _write_ledger(tmp_path)
    out = tmp_path / "from.csv"
    result = _run_cli(["--file", str(fixture), "export", "--out", str(out), "--from", "2026-02-10"], cwd=os.getcwd())
    assert result.returncode == 0, result.stderr
    rows = list(csv.reader(out.open(encoding="utf-8", newline="")))
    assert [row[0] for row in rows[1:]] == ["2026-02-10", "2026-02-10"]

    out2 = tmp_path / "to.csv"
    result = _run_cli(["--file", str(fixture), "export", "--out", str(out2), "--to", "2026-01-05"], cwd=os.getcwd())
    assert result.returncode == 0, result.stderr
    rows = list(csv.reader(out2.open(encoding="utf-8", newline="")))
    assert rows[1:] == [["2026-01-05", "coffee", "-3.75"]]


def test_export_quotes_descriptions_through_the_cli(tmp_path):
    fixture = _write_ledger(tmp_path, MIXED)
    out = tmp_path / "quoted.csv"
    result = _run_cli(["--file", str(fixture), "export", "--out", str(out)], cwd=os.getcwd())
    assert result.returncode == 0, result.stderr
    rows = list(csv.reader(out.open(encoding="utf-8", newline="")))
    assert rows[0] == ["date", "description", "amount"]
    assert rows[1:] == [
        ["2026-01-05", "coffee", "-3.75"],
        ["2026-02-10", "invoice", "400.00"],
        ["2026-02-10", "office, supplies", "-12.00"],
        ["2026-03-01", 'say "hi"', "10.00"],
    ]


def test_export_invalid_date_exits_2_without_writing(tmp_path):
    fixture = _write_ledger(tmp_path)
    for label, bad in (("month", "2026-13-01"), ("garbage", "not-a-date")):
        out = tmp_path / f"bad-{label}.csv"
        result = _run_cli(
            ["--file", str(fixture), "export", "--out", str(out), "--from", bad],
            cwd=os.getcwd(),
        )
        assert result.returncode == 2, f"{bad!r} should be an argument error: {result.stdout}"
        assert result.stderr.strip() != ""
        assert not out.exists(), "an invalid date must not create an output file"

    out = tmp_path / "bad-to.csv"
    result = _run_cli(
        ["--file", str(fixture), "export", "--out", str(out), "--to", "2026-02-30"],
        cwd=os.getcwd(),
    )
    assert result.returncode == 2
    assert not out.exists()


def test_export_start_after_end_writes_header_only(tmp_path):
    fixture = _write_ledger(tmp_path)
    out = tmp_path / "empty.csv"
    result = _run_cli(
        ["--file", str(fixture), "export", "--out", str(out), "--from", "2026-03-01", "--to", "2026-01-01"],
        cwd=os.getcwd(),
    )
    assert result.returncode == 0, result.stderr
    assert out.read_text(encoding="utf-8") == "date,description,amount\n"


def test_export_creates_missing_parent_directories(tmp_path):
    fixture = _write_ledger(tmp_path)
    out = tmp_path / "nested" / "deeper" / "out.csv"
    result = _run_cli(["--file", str(fixture), "export", "--out", str(out)], cwd=os.getcwd())
    assert result.returncode == 0, result.stderr
    assert out.exists()
    assert result.stdout.strip() == str(out)


def test_export_does_not_modify_the_ledger_file(tmp_path):
    fixture = _write_ledger(tmp_path)
    before = fixture.read_bytes()
    out = tmp_path / "out.csv"
    result = _run_cli(["--file", str(fixture), "export", "--out", str(out)], cwd=os.getcwd())
    assert result.returncode == 0, result.stderr
    assert fixture.read_bytes() == before
