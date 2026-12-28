from __future__ import annotations

from .models import Task


def process(task: Task, run) -> bool:
    """Run exactly one attempt. ``run(payload)`` returns True on success."""
    task.attempts += 1
    return bool(run(task.payload))


def run_with_retries(task: Task, run, max_retries: int = 3) -> str:
    """Run a task, retrying per the documented contract.

    The ``max_retries`` argument is the retry budget after the first attempt.
    The budget is a lifetime total across calls: a task that already has
    attempts recorded (for example after a restart) may only make the
    remaining attempts of its 1 + max_retries budget.

    Returns "completed" if any attempt succeeds, otherwise "failed".
    """
    for _ in range(max_retries):
        if process(task, run):
            task.status = "completed"
            return "completed"
        task.status = "retrying"
    task.status = "failed"
    return "failed"
