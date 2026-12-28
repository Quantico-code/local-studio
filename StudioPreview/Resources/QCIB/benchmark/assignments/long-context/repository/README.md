# reportforge

A small report generator: feed it rows and a YAML configuration, and it
returns ordered, limited report output.

## Usage

```bash
python -m reportforge.cli --config examples/basic.yaml
```

```python
from reportforge.config import load_config
from reportforge.report import build

config = load_config("examples/basic.yaml")
report = build(rows, config)
```

## Configuration keys (pre-0.4)

| Key | Type | Default | Meaning |
| --- | --- | --- | --- |
| `max_rows` | int | 100 | Maximum number of rows in the delivered report. |
| `sort` | bool | false | If true, rows are ordered newest first. |

The next release (v0.4) changes this surface. The authoritative rules live in
`docs/reference.md` under "Compatibility contract (v0.4 and later)"; this
README, the changelog, the FAQ and the migration guide are summaries.

## Public API

- `config.load_config(path) -> dict`
- `report.build(rows, config) -> dict`

## Notes for contributors

Keep the public function names stable: several downstream tools import
`load_config` and `build` directly. PyYAML is the only third-party dependency
by policy; do not add another without maintainer review.
