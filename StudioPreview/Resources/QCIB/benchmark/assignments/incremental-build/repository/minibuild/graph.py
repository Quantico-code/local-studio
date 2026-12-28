from __future__ import annotations


def plan_targets(targets) -> list:
    """Return targets in dependency-first build order (see docs/spec.md)."""
    by_name = {target.name: target for target in targets}
    ordered = []
    seen = set()

    def visit(target):
        if target.name in seen:
            return
        for dep in target.deps:
            visit(by_name[dep])
        seen.add(target.name)
        ordered.append(target)

    for target in targets:
        visit(target)
    return ordered
