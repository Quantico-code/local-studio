import json

from queueproc.models import Task
from queueproc.persist import save


def test_save_writes_all_fields(tmp_path):
    path = tmp_path / "queue.json"
    save([Task(id="a", payload="p", attempts=2, status="retrying", max_retries=4, priority=7)], path)
    rows = json.loads(path.read_text(encoding="utf-8"))
    assert rows == [{
        "id": "a",
        "payload": "p",
        "attempts": 2,
        "status": "retrying",
        "max_retries": 4,
        "priority": 7,
    }]
