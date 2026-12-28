# queueproc

A small task-queue processor: retries, statistics, persistence and
scheduling. The contracts below are normative.

## Task model (`queueproc/models.py`)

`Task` has `id`, `payload`, `attempts` (default 0), `status` (default
`"pending"`; one of `pending`, `retrying`, `completed`, `failed`),
`max_retries` (default 3) and `priority` (default 0).

- `max_retries` counts retries AFTER the first attempt: a task with
  `max_retries=3` makes at most 4 total attempts (1 initial + 3 retries).
- Higher `priority` values are served first by the scheduler.

## Worker (`queueproc/worker.py`)

- `process(task, run) -> bool` performs exactly one attempt: increments
  `task.attempts`, returns `bool(run(task.payload))` and does not change
  `task.status`.
- `run_with_retries(task, run, max_retries=3) -> str`:
  - The `max_retries` argument is the authority for the retry budget;
    `task.max_retries` is not read by this function.
  - The budget is `1 + max_retries` TOTAL attempts across the task's lifetime,
    not per call. If the task already has attempts recorded (for example after
    a restart), only the remaining attempts of the budget may be made. If the
    budget is already exhausted, no new attempts are made.
  - Each attempt calls `process(task, run)`.
  - On any success: `task.status = "completed"` and return `"completed"`.
  - After an unsuccessful attempt that is not the last available one:
    `task.status = "retrying"`.
  - When the budget is exhausted without success: `task.status = "failed"`
    and return `"failed"`.
  - `max_retries=0` means exactly one attempt when the task has none yet.

## Statistics (`queueproc/stats.py`)

- `success_rate(tasks) -> float` is the percentage of attempted tasks that
  completed, rounded to one decimal place. Only tasks with `attempts > 0` are
  considered: they form the denominator, and those with status `"completed"`
  form the numerator. Never-attempted tasks are excluded entirely. Returns
  `0.0` for an empty queue or when nothing was attempted.

## Persistence (`queueproc/persist.py`)

- `save(tasks, path)` writes a JSON array with the fields `id`, `payload`,
  `attempts`, `status`, `max_retries` and `priority`.
- `load(path)` restores Task objects that compare equal to the saved tasks.
  Files written by older versions may omit `max_retries` and/or `priority`;
  `load` uses the Task defaults (3 and 0) for missing fields.

## Scheduling (`queueproc/scheduler.py`)

- `next_task(tasks)` returns the next runnable task. Only `"pending"` and
  `"retrying"` tasks are runnable — `"completed"` and `"failed"` tasks are
  never chosen. Higher priority wins; equal priorities keep the earliest
  position in the supplied list. Returns `None` when nothing is runnable and
  does not mutate the list.
