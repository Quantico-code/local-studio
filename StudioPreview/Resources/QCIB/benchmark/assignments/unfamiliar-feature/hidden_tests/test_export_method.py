import csv
import pytest
from pathlib import Path

from ledgerkit.ledger import Ledger


def _rows(path):
    with open(path, encoding="utf-8", newline="") as handle:
        return list(csv.reader(handle))


def test_export_csv_method(tmp_path):
    ledger = Ledger()
    ledger.add_entry("2026-01-02", "b", 10)
    ledger.add_entry("2026-01-01", "a", -2.5)
    out = tmp_path / "export.csv"
    ledger.export_csv(out)
    assert out.read_text(encoding="utf-8") == (
        "date,description,amount\n2026-01-01,a,-2.50\n2026-01-02,b,10.00\n"
    )


def test_export_matches_sorted_entries(tmp_path):
    ledger = Ledger()
    ledger.add_entry("2026-03-01", "x", 1.0)
    ledger.add_entry("2026-01-01", "y", 2.0)
    out = tmp_path / "export.csv"
    ledger.export_csv(out)
    dates = [line.split(",")[0] for line in out.read_text().splitlines()[1:]]
    assert dates == sorted(dates)


def test_export_sort_is_stable_for_equal_keys(tmp_path):
    ledger = Ledger()
    ledger.add_entry("2026-01-02", "same", 1)
    ledger.add_entry("2026-01-01", "z", 9)
    ledger.add_entry("2026-01-02", "same", 2)
    ledger.add_entry("2026-01-01", "a", 8)
    ledger.add_entry("2026-01-02", "same", 3)
    out = tmp_path / "export.csv"
    ledger.export_csv(out)
    rows = _rows(out)
    assert rows[0] == ["date", "description", "amount"]
    assert rows[1:] == [
        ["2026-01-01", "a", "8.00"],
        ["2026-01-01", "z", "9.00"],
        ["2026-01-02", "same", "1.00"],
        ["2026-01-02", "same", "2.00"],
        ["2026-01-02", "same", "3.00"],
    ]


def test_export_quotes_csv_fields(tmp_path):
    ledger = Ledger()
    ledger.add_entry("2026-01-01", "plain", 1)
    ledger.add_entry("2026-01-02", "a,b", 2)
    ledger.add_entry("2026-01-03", 'he said "hi"', 3)
    ledger.add_entry("2026-01-04", "line1\nline2", 4)
    out = tmp_path / "export.csv"
    ledger.export_csv(out)
    rows = _rows(out)
    assert rows == [
        ["date", "description", "amount"],
        ["2026-01-01", "plain", "1.00"],
        ["2026-01-02", "a,b", "2.00"],
        ["2026-01-03", 'he said "hi"', "3.00"],
        ["2026-01-04", "line1\nline2", "4.00"],
    ]


def test_export_formats_amounts_and_normalises_negative_zero(tmp_path):
    ledger = Ledger()
    ledger.add_entry("2026-01-01", "a", 10)
    ledger.add_entry("2026-01-02", "b", -2.5)
    ledger.add_entry("2026-01-03", "c", -0.0)
    ledger.add_entry("2026-01-04", "d", 0.0)
    out = tmp_path / "export.csv"
    ledger.export_csv(out)
    rows = _rows(out)
    assert rows[1:] == [
        ["2026-01-01", "a", "10.00"],
        ["2026-01-02", "b", "-2.50"],
        ["2026-01-03", "c", "0.00"],
        ["2026-01-04", "d", "0.00"],
    ]
    assert "-0.00" not in out.read_text(encoding="utf-8")


def test_export_empty_ledger_writes_header_only(tmp_path):
    out = tmp_path / "export.csv"
    Ledger().export_csv(out)
    assert out.read_text(encoding="utf-8") == "date,description,amount\n"


def test_export_returns_path_and_creates_parents(tmp_path):
    ledger = Ledger()
    ledger.add_entry("2026-01-01", "a", 1)
    out = tmp_path / "a" / "b" / "export.csv"
    result = ledger.export_csv(str(out))
    assert isinstance(result, Path)
    assert result.resolve() == out.resolve()
    assert out.exists()


def test_export_does_not_mutate_the_ledger(tmp_path):
    ledger = Ledger()
    ledger.add_entry("2026-03-01", "c", 3)
    ledger.add_entry("2026-01-01", "a", 1)
    ledger.add_entry("2026-02-01", "b", 2)
    before = [(e.date, e.description, e.amount) for e in ledger.entries]
    first = tmp_path / "first.csv"
    second = tmp_path / "second.csv"
    ledger.export_csv(first)
    ledger.export_csv(second)
    after = [(e.date, e.description, e.amount) for e in ledger.entries]
    assert after == before
    assert first.read_bytes() == second.read_bytes()


def test_export_date_bounds(tmp_path):
    ledger = Ledger()
    ledger.add_entry("2026-01-01", "a", 1)
    ledger.add_entry("2026-01-05", "b", 2)
    ledger.add_entry("2026-01-10", "c", 3)

    bounded = tmp_path / "bounded.csv"
    ledger.export_csv(bounded, start="2026-01-05", end="2026-01-10")
    assert [row[1] for row in _rows(bounded)[1:]] == ["b", "c"]

    start_only = tmp_path / "start.csv"
    ledger.export_csv(start_only, start="2026-01-05")
    assert [row[1] for row in _rows(start_only)[1:]] == ["b", "c"]

    end_only = tmp_path / "end.csv"
    ledger.export_csv(end_only, end="2026-01-05")
    assert [row[1] for row in _rows(end_only)[1:]] == ["a", "b"]

    reversed_bounds = tmp_path / "reversed.csv"
    ledger.export_csv(reversed_bounds, start="2026-02-01", end="2026-01-01")
    assert reversed_bounds.read_text(encoding="utf-8") == "date,description,amount\n"


def test_export_rejects_invalid_bounds_without_writing(tmp_path):
    ledger = Ledger()
    ledger.add_entry("2026-01-01", "a", 1)
    bad = tmp_path / "bad.csv"
    with pytest.raises(ValueError):
        ledger.export_csv(bad, start="2026-13-01")
    with pytest.raises(ValueError):
        ledger.export_csv(bad, end="tomorrow")
    assert not bad.exists()
