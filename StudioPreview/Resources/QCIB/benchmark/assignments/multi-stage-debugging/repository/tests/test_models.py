from queueproc.models import Task


def test_task_defaults():
    task = Task(id="t", payload="p")
    assert task.attempts == 0
    assert task.status == "pending"
    assert task.max_retries == 3
    assert task.priority == 0
