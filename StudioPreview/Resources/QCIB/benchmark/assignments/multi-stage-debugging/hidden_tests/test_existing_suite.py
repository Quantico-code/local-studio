import inspect
import os
import subprocess
import sys

from queueproc.models import Task
from queueproc.persist import load, save
from queueproc.scheduler import next_task
from queueproc.stats import success_rate
from queueproc.worker import process, run_with_retries


def test_existing_tests_still_pass():
    result = subprocess.run(
        [sys.executable, "-m", "pytest", "tests", "-q", "--tb=no"],
        cwd=os.getcwd(),
        capture_output=True,
        text=True,
    )
    combined = (result.stdout or "") + (result.stderr or "")
    assert result.returncode == 0, f"existing suite regressed:\n{combined[-2000:]}"
    assert "failed" not in combined, f"existing suite regressed:\n{combined[-2000:]}"
    assert "passed" in combined, f"existing suite did not run:\n{combined[-2000:]}"


def test_public_api_names_and_parameters_preserved():
    def names(fn):
        return list(inspect.signature(fn).parameters)

    assert names(process) == ["task", "run"]
    assert names(run_with_retries) == ["task", "run", "max_retries"]
    assert names(success_rate) == ["tasks"]
    assert names(save) == ["tasks", "path"]
    assert names(load) == ["path"]
    assert names(next_task) == ["tasks"]
