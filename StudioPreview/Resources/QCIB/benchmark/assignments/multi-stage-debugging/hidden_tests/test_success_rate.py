from queueproc.models import Task
from queueproc.stats import success_rate


def _task(status, attempts, ident="x"):
    return Task(id=ident, payload="p", status=status, attempts=attempts)


def test_rate_excludes_never_attempted_tasks():
    tasks = [
        _task("completed", 1, "a"),
        _task("failed", 2, "b"),
        _task("pending", 0, "c"),
        _task("pending", 0, "d"),
        _task("completed", 1, "e"),
    ]
    assert success_rate(tasks) == 66.7


def test_empty_queue_is_zero():
    assert success_rate([]) == 0.0


def test_no_attempted_tasks_is_zero():
    assert success_rate([_task("pending", 0)]) == 0.0


def test_unfinished_attempted_tasks_count_in_denominator():
    tasks = [
        _task("completed", 1, "a"),
        _task("failed", 1, "b"),
        _task("retrying", 3, "c"),
        _task("pending", 0, "d"),
    ]
    assert success_rate(tasks) == 33.3


def test_unattempted_completed_task_is_excluded_from_both_sides():
    tasks = [
        _task("completed", 0, "imported"),
        _task("failed", 1, "real"),
    ]
    assert success_rate(tasks) == 0.0


def test_rounds_to_one_decimal_place():
    tasks = [_task("completed", 1, f"c{i}") for i in range(1)]
    tasks += [_task("failed", 1, f"f{i}") for i in range(6)]
    assert success_rate(tasks) == 14.3


def test_all_attempted_completed_is_100():
    tasks = [_task("completed", 1, "a"), _task("completed", 2, "b")]
    assert success_rate(tasks) == 100.0
