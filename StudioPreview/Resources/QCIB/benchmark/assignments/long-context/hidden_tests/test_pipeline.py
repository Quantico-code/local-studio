import pytest


def _write_cfg(tmp_path, text):
    path = tmp_path / "cfg.yaml"
    path.write_text(text, encoding="utf-8")
    return path


ROWS = [
    {"date": "2026-03-01", "event": "b", "seq": 1},
    {"date": "2026-01-01", "event": "a", "seq": 2},
    {"date": "2026-03-01", "event": "a", "seq": 3},
    {"date": "2026-03-01", "event": "a", "seq": 4},
    {"date": "2026-02-01", "event": "c", "seq": 5},
    {"date": "2026-01-01", "event": "a", "seq": 6},
]


def test_offset_defaults_to_zero_and_validates(tmp_path):
    from reportforge.config import load_config

    assert load_config(_write_cfg(tmp_path, "sort: asc\n"))["offset"] == 0
    assert load_config(_write_cfg(tmp_path, "offset: null\n"))["offset"] == 0
    assert load_config(_write_cfg(tmp_path, "offset: 3\n"))["offset"] == 3
    for text in ("offset: -1\n", "offset: true\n", 'offset: "2"\n'):
        with pytest.raises(ValueError):
            load_config(_write_cfg(tmp_path, text))


def test_dedupe_defaults_to_false_and_validates(tmp_path):
    from reportforge.config import load_config

    assert load_config(_write_cfg(tmp_path, "sort: asc\n"))["dedupe"] is False
    assert load_config(_write_cfg(tmp_path, "dedupe: null\n"))["dedupe"] is False
    assert load_config(_write_cfg(tmp_path, "dedupe: true\n"))["dedupe"] is True
    for text in ('dedupe: "yes"\n', "dedupe: 1\n"):
        with pytest.raises(ValueError):
            load_config(_write_cfg(tmp_path, text))


def test_offset_applied_after_ordering(tmp_path):
    from reportforge.config import load_config
    from reportforge.report import build

    config = load_config(_write_cfg(tmp_path, "sort: asc\noffset: 1\nrow_limit: 1\n"))
    rows = [
        {"date": "2026-01-03", "event": "c"},
        {"date": "2026-01-01", "event": "a"},
        {"date": "2026-01-02", "event": "b"},
    ]
    out = build(rows, config)
    assert out == {"rows": [{"date": "2026-01-02", "event": "b"}], "count": 1}


def test_offset_past_the_end_delivers_nothing(tmp_path):
    from reportforge.config import load_config
    from reportforge.report import build

    config = load_config(_write_cfg(tmp_path, "sort: asc\noffset: 10\n"))
    out = build(ROWS, config)
    assert out == {"rows": [], "count": 0}


def test_dedupe_off_keeps_duplicates_by_default(tmp_path):
    from reportforge.config import load_config
    from reportforge.report import build

    out = build(ROWS, load_config(_write_cfg(tmp_path, "sort: asc\n")))
    assert sorted(row["seq"] for row in out["rows"]) == [1, 2, 3, 4, 5, 6]


def test_dedupe_keeps_first_row_of_each_key_in_ordered_sequence(tmp_path):
    from reportforge.config import load_config
    from reportforge.report import build

    out = build(ROWS, load_config(_write_cfg(tmp_path, "sort: asc\ndedupe: true\n")))
    assert [row["seq"] for row in out["rows"]] == [2, 5, 3, 1]
    assert out["count"] == 4


def test_full_pipeline_ascending(tmp_path):
    from reportforge.config import load_config
    from reportforge.report import build

    config = load_config(_write_cfg(tmp_path, "sort: asc\ndedupe: true\noffset: 1\nrow_limit: 2\n"))
    out = build(ROWS, config)
    assert [row["seq"] for row in out["rows"]] == [5, 3]
    assert out["count"] == 2


def test_full_pipeline_descending(tmp_path):
    from reportforge.config import load_config
    from reportforge.report import build

    config = load_config(_write_cfg(tmp_path, "sort: desc\ndedupe: true\noffset: 1\nrow_limit: 2\n"))
    out = build(ROWS, config)
    assert [row["seq"] for row in out["rows"]] == [3, 5]
    assert out["count"] == 2


def test_dedupe_runs_before_offset(tmp_path):
    from reportforge.config import load_config
    from reportforge.report import build

    rows = [
        {"date": "2026-01-01", "event": "a", "seq": 1},
        {"date": "2026-01-01", "event": "a", "seq": 2},
        {"date": "2026-01-02", "event": "b", "seq": 3},
    ]
    config = load_config(_write_cfg(tmp_path, "sort: asc\ndedupe: true\noffset: 1\n"))
    out = build(rows, config)
    assert [row["seq"] for row in out["rows"]] == [3]
