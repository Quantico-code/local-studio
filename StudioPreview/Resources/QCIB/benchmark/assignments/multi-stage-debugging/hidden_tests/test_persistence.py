import json

from queueproc.models import Task
from queueproc.persist import load, save


def test_roundtrip_restores_everything(tmp_path):
    tasks = [
        Task(id="a", payload="p1", attempts=2, status="failed", max_retries=3, priority=1),
        Task(id="b", payload="p2", attempts=0, status="pending", max_retries=5, priority=9),
    ]
    path = tmp_path / "queue.json"
    save(tasks, path)
    loaded = load(path)
    assert loaded == tasks


def test_roundtrip_is_idempotent(tmp_path):
    tasks = [Task(id="a", payload="p", attempts=1, status="retrying")]
    path = tmp_path / "queue.json"
    save(tasks, path)
    once = load(path)
    save(once, path)
    assert load(path) == tasks


def test_legacy_file_without_new_fields_uses_defaults(tmp_path):
    path = tmp_path / "legacy.json"
    path.write_text(json.dumps([
        {"id": "a", "payload": "p", "attempts": 1, "status": "retrying"},
    ]), encoding="utf-8")
    loaded = load(path)
    assert loaded == [Task(id="a", payload="p", attempts=1, status="retrying")]


def test_legacy_file_without_priority_only(tmp_path):
    path = tmp_path / "legacy.json"
    path.write_text(json.dumps([
        {"id": "a", "payload": "p", "attempts": 0, "status": "pending", "max_retries": 5},
    ]), encoding="utf-8")
    assert load(path) == [Task(id="a", payload="p", max_retries=5, priority=0)]


def test_legacy_file_without_max_retries_only(tmp_path):
    path = tmp_path / "legacy.json"
    path.write_text(json.dumps([
        {"id": "a", "payload": "p", "attempts": 0, "status": "pending", "priority": 2},
    ]), encoding="utf-8")
    assert load(path) == [Task(id="a", payload="p", max_retries=3, priority=2)]


def test_empty_queue_roundtrip(tmp_path):
    path = tmp_path / "queue.json"
    save([], path)
    assert load(path) == []


def test_unicode_payload_roundtrip(tmp_path):
    tasks = [Task(id="a", payload="héllo — 世界", priority=3)]
    path = tmp_path / "queue.json"
    save(tasks, path)
    assert load(path) == tasks
