from queueproc.models import Task
from queueproc.worker import run_with_retries


def _fail(payload):
    return False


def test_max_retries_is_retries_after_first_attempt():
    task = Task(id="t", payload="p", max_retries=3)
    outcome = run_with_retries(task, _fail, max_retries=3)
    assert outcome == "failed"
    assert task.status == "failed"
    assert task.attempts == 4, (
        f"max_retries is retries AFTER the first attempt: expected 4 total "
        f"attempts, saw {task.attempts}"
    )


def test_success_on_last_retry():
    task = Task(id="t", payload="p", max_retries=2)
    calls = {"n": 0}

    def run(payload):
        calls["n"] += 1
        return calls["n"] >= 3

    outcome = run_with_retries(task, run, max_retries=2)
    assert outcome == "completed"
    assert task.status == "completed"
    assert task.attempts == 3


def test_success_on_first_attempt():
    task = Task(id="t", payload="p", max_retries=3)
    outcome = run_with_retries(task, lambda payload: True, max_retries=3)
    assert outcome == "completed"
    assert task.attempts == 1


def test_zero_max_retries_makes_exactly_one_attempt():
    task = Task(id="t", payload="p", max_retries=0)
    outcome = run_with_retries(task, _fail, max_retries=0)
    assert outcome == "failed"
    assert task.status == "failed"
    assert task.attempts == 1

    ok = Task(id="t2", payload="p", max_retries=0)
    assert run_with_retries(ok, lambda payload: True, max_retries=0) == "completed"
    assert ok.attempts == 1


def test_resumed_task_cannot_exceed_total_budget():
    task = Task(id="t", payload="p", attempts=2, status="retrying", max_retries=3)
    outcome = run_with_retries(task, _fail, max_retries=3)
    assert outcome == "failed"
    assert task.status == "failed"
    assert task.attempts == 4, "total attempts across calls must not exceed 1 + max_retries"


def test_exhausted_task_makes_no_new_attempts():
    task = Task(id="t", payload="p", attempts=4, status="failed", max_retries=3)
    calls = {"n": 0}

    def run(payload):
        calls["n"] += 1
        return False

    outcome = run_with_retries(task, run, max_retries=3)
    assert outcome == "failed"
    assert task.status == "failed"
    assert task.attempts == 4
    assert calls["n"] == 0


def test_resumed_task_success_within_budget():
    task = Task(id="t", payload="p", attempts=2, status="retrying", max_retries=3)
    outcome = run_with_retries(task, lambda payload: True, max_retries=3)
    assert outcome == "completed"
    assert task.status == "completed"
    assert task.attempts == 3


def test_argument_is_the_only_retry_budget():
    task = Task(id="t", payload="p", max_retries=5)
    outcome = run_with_retries(task, _fail, max_retries=1)
    assert outcome == "failed"
    assert task.attempts == 2, "the max_retries argument controls the budget, not task.max_retries"


def test_status_is_retrying_between_attempts():
    task = Task(id="t", payload="p")
    seen = []

    def run(payload):
        seen.append(task.status)
        return False

    run_with_retries(task, run, max_retries=2)
    assert seen == ["pending", "retrying", "retrying"]
    assert task.status == "failed"
