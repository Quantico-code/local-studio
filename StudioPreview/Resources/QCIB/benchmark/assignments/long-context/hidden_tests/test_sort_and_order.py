import pytest


def _write_cfg(tmp_path, text):
    path = tmp_path / "cfg.yaml"
    path.write_text(text, encoding="utf-8")
    return path


def test_default_sort_is_desc(tmp_path):
    from reportforge.config import load_config

    config = load_config(_write_cfg(tmp_path, "row_limit: 100\n"))
    assert config["sort"] == "desc", "v0.4 changed the default sort to desc (newest first)"


def test_null_sort_uses_default(tmp_path):
    from reportforge.config import load_config

    assert load_config(_write_cfg(tmp_path, "sort: null\n"))["sort"] == "desc"


def test_legacy_bool_mappings(tmp_path):
    from reportforge.config import load_config

    assert load_config(_write_cfg(tmp_path, "sort: true\n"))["sort"] == "desc"
    assert load_config(_write_cfg(tmp_path, "sort: false\n"))["sort"] == "asc"


def test_string_directions_are_accepted(tmp_path):
    from reportforge.config import load_config

    assert load_config(_write_cfg(tmp_path, "sort: asc\n"))["sort"] == "asc"
    assert load_config(_write_cfg(tmp_path, "sort: desc\n"))["sort"] == "desc"


def test_invalid_sort_values_raise(tmp_path):
    from reportforge.config import load_config

    for text in ('sort: "ASC"\n', 'sort: "up"\n', "sort: 1\n", "sort: 0\n"):
        with pytest.raises(ValueError):
            load_config(_write_cfg(tmp_path, text))


def test_build_orders_rows_asc(tmp_path):
    from reportforge.config import load_config
    from reportforge.report import build

    config = load_config(_write_cfg(tmp_path, "row_limit: 10\nsort: asc\n"))
    rows = [
        {"date": "2026-02-01", "event": "b"},
        {"date": "2026-01-01", "event": "a"},
    ]
    out = build(rows, config)
    assert [row["event"] for row in out["rows"]] == ["a", "b"]


def test_build_orders_rows_desc(tmp_path):
    from reportforge.config import load_config
    from reportforge.report import build

    config = load_config(_write_cfg(tmp_path, "row_limit: 10\nsort: desc\n"))
    rows = [
        {"date": "2026-01-01", "event": "a"},
        {"date": "2026-02-01", "event": "b"},
    ]
    out = build(rows, config)
    assert [row["event"] for row in out["rows"]] == ["b", "a"]


def test_build_orders_by_date_then_event(tmp_path):
    from reportforge.config import load_config
    from reportforge.report import build

    config = load_config(_write_cfg(tmp_path, "sort: asc\n"))
    rows = [
        {"date": "2026-01-01", "event": "b"},
        {"date": "2026-02-01", "event": "a"},
        {"date": "2026-01-01", "event": "a"},
    ]
    out = build(rows, config)
    assert [(r["date"], r["event"]) for r in out["rows"]] == [
        ("2026-01-01", "a"),
        ("2026-01-01", "b"),
        ("2026-02-01", "a"),
    ]


def test_ordering_is_stable_for_equal_keys_in_both_directions(tmp_path):
    from reportforge.config import load_config
    from reportforge.report import build

    rows = [
        {"date": "2026-01-01", "event": "same", "seq": 1},
        {"date": "2026-02-01", "event": "later", "seq": 2},
        {"date": "2026-01-01", "event": "same", "seq": 3},
    ]
    asc = build(rows, load_config(_write_cfg(tmp_path, "sort: asc\n")))
    assert [r["seq"] for r in asc["rows"]] == [1, 3, 2]
    desc = build(rows, load_config(_write_cfg(tmp_path, "sort: desc\n")))
    assert [r["seq"] for r in desc["rows"]] == [2, 1, 3]
