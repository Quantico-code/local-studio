from __future__ import annotations


def next_task(tasks):
    """Pick the next runnable task from ``tasks`` (see README contracts)."""
    best = None
    for task in tasks:
        if task.status not in ("pending", "retrying"):
            continue
        if best is None or task.priority > best.priority:
            best = task
    return best
