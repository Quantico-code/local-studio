from __future__ import annotations

import csv
from dataclasses import dataclass
from datetime import date
from pathlib import Path


@dataclass
class Entry:
    date: str        # ISO date string, e.g. "2026-01-05"
    description: str
    amount: float    # positive = credit, negative = debit


def _check_bound(value: str | None, name: str) -> str | None:
    if value is None:
        return None
    if not isinstance(value, str):
        raise ValueError(f"{name} must be an ISO date string (YYYY-MM-DD), got {value!r}")
    try:
        parsed = date.fromisoformat(value)
    except ValueError as error:
        raise ValueError(f"{name} must be an ISO date (YYYY-MM-DD), got {value!r}") from error
    if len(value) != 10 or parsed.isoformat() != value:
        raise ValueError(f"{name} must be an ISO date in YYYY-MM-DD form, got {value!r}")
    return value


class Ledger:
    """An in-memory ledger with JSON persistence provided by ledgerkit.storage."""

    def __init__(self) -> None:
        self.entries: list[Entry] = []

    def add_entry(self, date: str, description: str, amount: float) -> Entry:
        entry = Entry(date=date, description=description, amount=float(amount))
        self.entries.append(entry)
        return entry

    def balance(self) -> float:
        return round(sum(entry.amount for entry in self.entries), 2)

    def sorted_entries(self) -> list[Entry]:
        return sorted(self.entries, key=lambda entry: (entry.date, entry.description))

    def export_csv(
        self,
        path: str | Path,
        start: str | None = None,
        end: str | None = None,
    ) -> Path:
        """Write the ledger to CSV per the README export contract."""
        start_bound = _check_bound(start, "start")
        end_bound = _check_bound(end, "end")

        rows = self.sorted_entries()
        if start_bound is not None:
            rows = [entry for entry in rows if entry.date >= start_bound]
        if end_bound is not None:
            rows = [entry for entry in rows if entry.date <= end_bound]

        target = Path(path)
        target.parent.mkdir(parents=True, exist_ok=True)
        with target.open("w", newline="", encoding="utf-8") as handle:
            writer = csv.writer(handle)
            writer.writerow(["date", "description", "amount"])
            for entry in rows:
                amount = f"{entry.amount:.2f}"
                if amount == "-0.00":
                    amount = "0.00"
                writer.writerow([entry.date, entry.description, amount])
        return target
