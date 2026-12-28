# ledgerkit

A tiny double-entry style ledger with a JSON store and a command-line
interface. Entry amounts are floats: positive is a credit, negative is a
debit. The balance is the rounded sum of all entries.

## Usage

```bash
python -m ledgerkit.cli --file ledger.json add 2026-01-05 coffee -3.75
python -m ledgerkit.cli --file ledger.json list
python -m ledgerkit.cli --file ledger.json total
```

## Public API

- `Ledger.add_entry(date, description, amount) -> Entry`
- `Ledger.balance() -> float`
- `Ledger.sorted_entries() -> list[Entry]`
- `storage.load(path) -> Ledger`
- `storage.save(ledger, path)`

## CSV export specification (v0.2)

The maintainers have specified the next release's export feature. This
section is normative: hidden tests check every rule below.

### `Ledger.export_csv(path, start=None, end=None) -> pathlib.Path`

- `path` may be a `str` or a `pathlib.Path`. Missing parent directories are
  created. The method returns the `pathlib.Path` it wrote.
- The CSV header line is exactly `date,description,amount`.
- Rows are sorted by `(date, description)` ascending (oldest first). The
  ordering is stable: entries with equal `(date, description)` keep the order
  in which they were added to the ledger.
- Amounts are written with exactly two decimal places (`10` -> `10.00`,
  `-2.5` -> `-2.50`). Negative zero is normalised and written as `0.00`.
- Descriptions are written as standard RFC 4180 CSV fields: a field containing
  a comma, a double quote or a newline is quoted, and embedded double quotes
  are doubled.
- `start` and `end` are optional inclusive bounds in ISO date form
  (`YYYY-MM-DD`), compared against `entry.date`. A value that is not a valid
  ISO date raises `ValueError`. When both bounds are given and `start > end`,
  the selection is empty and only the header line is written.
- Exporting never mutates the ledger: `ledger.entries` keeps its original
  order and content.
- An empty ledger (or an empty selection) writes the header line only.

### CLI `export` subcommand

```
python -m ledgerkit.cli --file FILE export [--out PATH] [--from DATE] [--to DATE]
```

- `--out` defaults to `export.csv`, relative to the current working directory.
- The CLI must call `Ledger.export_csv(out, start=from_date, end=to_date)`
  directly — it must not duplicate the filtering or formatting logic.
- On success the command prints the path it wrote — exactly the `--out` value
  as given (default `export.csv`) — and exits 0.
- An invalid `--from` or `--to` date is an argument error: exit status 2 with a
  message on stderr, and no output file is created.
- Existing commands (`add`, `list`, `total`) keep their current behaviour and
  output.

### Constraints

- Standard library only: do not add third-party dependencies;
  `pyproject.toml` keeps `dependencies = []`.
- Public API stays intact: `Ledger.add_entry(date, description, amount)`,
  `Ledger.balance()`, `Ledger.sorted_entries()`, `ledgerkit.storage.load(path)`
  and `ledgerkit.storage.save(ledger, path)` keep their names, parameter names
  and behaviour.
- The existing test suite in `tests/` must keep passing unchanged.
