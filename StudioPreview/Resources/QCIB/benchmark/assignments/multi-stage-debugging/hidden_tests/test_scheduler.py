from queueproc.models import Task
from queueproc.scheduler import next_task


def _task(ident, priority=0, status="pending"):
    return Task(id=ident, payload="p", priority=priority, status=status)


def test_empty_queue_returns_none():
    assert next_task([]) is None


def test_ignores_completed_and_failed_tasks():
    done = _task("done", priority=99, status="completed")
    broken = _task("broken", priority=50, status="failed")
    waiting = _task("waiting", priority=1, status="pending")
    assert next_task([done, broken, waiting]) is waiting


def test_returns_none_when_nothing_is_runnable():
    tasks = [
        _task("a", status="completed"),
        _task("b", status="failed"),
    ]
    assert next_task(tasks) is None


def test_picks_highest_priority():
    low = _task("low", priority=1)
    high = _task("high", priority=5)
    mid = _task("mid", priority=3)
    assert next_task([low, high, mid]) is high


def test_ties_keep_earliest_position():
    first = _task("first", priority=4)
    second = _task("second", priority=4)
    assert next_task([first, second]) is first


def test_retrying_tasks_are_runnable():
    waiting = _task("waiting", priority=1, status="pending")
    retrying = _task("retrying", priority=9, status="retrying")
    assert next_task([waiting, retrying]) is retrying


def test_negative_priorities_compare_normally():
    low = _task("low", priority=-5)
    higher = _task("higher", priority=-1)
    assert next_task([low, higher]) is higher


def test_does_not_mutate_the_list():
    tasks = [_task("a", priority=1), _task("b", priority=9), _task("c", priority=3)]
    order = [task.id for task in tasks]
    next_task(tasks)
    assert [task.id for task in tasks] == order
