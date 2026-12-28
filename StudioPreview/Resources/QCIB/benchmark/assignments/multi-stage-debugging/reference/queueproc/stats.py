from __future__ import annotations


def success_rate(tasks) -> float:
    """The percentage of attempted tasks that completed."""
    attempted = [task for task in tasks if task.attempts > 0]
    if not attempted:
        return 0.0
    completed = [task for task in attempted if task.status == "completed"]
    return round(len(completed) / len(attempted) * 100, 1)
