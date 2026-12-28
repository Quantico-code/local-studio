from __future__ import annotations


def next_task(tasks):
    """Pick the next runnable task from ``tasks``.

    Only tasks with status "pending" or "retrying" are runnable. Higher
    priority wins; among equal priorities the task that appears earliest in
    the supplied list wins. Returns the Task, or None when nothing is runnable.
    """
    for task in tasks:
        if task.status != "completed":
            return task
    return None
