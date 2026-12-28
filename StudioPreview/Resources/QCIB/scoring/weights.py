"""QCIB 1.1 category weights.

Weights live in one versioned module — never scattered through the code — so
scoring configuration can be reviewed, edited and recalculated. Reports record
``scoring_version`` so results stay recalculable when weights change.
"""

from __future__ import annotations

SCORING_VERSION = "scoring-1.1"

CATEGORY_WEIGHTS: dict[str, int] = {
    "context_retention": 10,
    "context_utilisation": 10,
    "reasoning_planning": 12,
    "code_correctness": 16,
    "syntax_language": 6,
    "software_architecture": 10,
    "debugging": 14,
    "agentic_autonomy": 8,
    "instruction_adherence": 8,
    "long_horizon_reliability": 6,
}

CATEGORY_DESCRIPTIONS: dict[str, str] = {
    "context_retention": "Does the agent preserve requirements and facts introduced earlier in the task?",
    "context_utilisation": "Does it actually use relevant information when making implementation decisions?",
    "reasoning_planning": "Quality of decomposition, planning and tool selection before implementation.",
    "code_correctness": "Hidden-test outcomes: functional correctness of the delivered work.",
    "syntax_language": "Syntactic and idiomatic accuracy of the chosen language.",
    "software_architecture": "Structural quality of the change: separation, layering, integration fit.",
    "debugging": "Fault identification and correctness of fixes.",
    "agentic_autonomy": "Effective autonomous tool use: command execution, file operations, self-correction.",
    "instruction_adherence": "Following the specification exactly, including named constraints.",
    "long_horizon_reliability": "Maintaining correctness across the whole assignment, end to end.",
}


def assert_weights_total_100() -> None:
    total = sum(CATEGORY_WEIGHTS.values())
    if total != 100:
        raise ValueError(f"QCIB category weights must total 100, got {total}")


assert_weights_total_100()
