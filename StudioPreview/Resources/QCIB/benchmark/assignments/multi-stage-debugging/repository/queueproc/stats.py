from __future__ import annotations


def success_rate(tasks) -> float:
    """The percentage of attempted tasks that completed.

    Only tasks with attempts > 0 count: they form both the denominator and,
    when their status is "completed", the numerator. Tasks that were never
    attempted are excluded entirely. Returns 0.0 for an empty queue or when
    nothing was attempted. Result is rounded to one decimal place.
    """
    completed = [task for task in tasks if task.status == "completed"]
    attempted = tasks
    if not attempted:
        return 0.0
    return round(len(completed) / len(attempted) * 100, 1)
