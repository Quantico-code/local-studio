from __future__ import annotations

import yaml


def _positive_int(data: dict, key: str) -> int:
    value = data.get(key)
    if isinstance(value, bool) or not isinstance(value, int) or value < 1:
        raise ValueError(f"{key} must be an integer >= 1, got {value!r}")
    return value


def _non_negative_int(data: dict, key: str) -> int:
    value = data.get(key)
    if isinstance(value, bool) or not isinstance(value, int) or value < 0:
        raise ValueError(f"{key} must be an integer >= 0, got {value!r}")
    return value


def _normalise_sort(value) -> str:
    if isinstance(value, bool):
        return "desc" if value else "asc"
    if isinstance(value, str) and value in ("asc", "desc"):
        return value
    raise ValueError(f"sort must be 'asc' or 'desc', got {value!r}")


def load_config(path: str) -> dict:
    """Load a reportforge configuration file, applying the v0.4 contract."""
    with open(path, "r", encoding="utf-8") as handle:
        data = yaml.safe_load(handle) or {}
    if not isinstance(data, dict):
        raise ValueError("configuration must be a YAML mapping")

    if data.get("row_limit") is not None:
        row_limit = _positive_int(data, "row_limit")
    elif data.get("max_rows") is not None:
        row_limit = _positive_int(data, "max_rows")
    else:
        row_limit = 500

    if data.get("offset") is not None:
        offset = _non_negative_int(data, "offset")
    else:
        offset = 0

    raw_sort = data.get("sort")
    sort = "desc" if raw_sort is None else _normalise_sort(raw_sort)

    raw_dedupe = data.get("dedupe")
    if raw_dedupe is None:
        dedupe = False
    elif isinstance(raw_dedupe, bool):
        dedupe = raw_dedupe
    else:
        raise ValueError(f"dedupe must be a boolean, got {raw_dedupe!r}")

    return {"row_limit": row_limit, "sort": sort, "offset": offset, "dedupe": dedupe}
