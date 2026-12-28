from __future__ import annotations

import heapq

from .model import BuildError


def plan_targets(targets) -> list:
    """Return targets in dependency-first build order (see docs/spec.md)."""
    indices = {}
    for index, target in enumerate(targets):
        if target.name in indices:
            raise BuildError(f"duplicate target name: {target.name}")
        indices[target.name] = index

    dependents = {index: [] for index in range(len(targets))}
    indegree = [0] * len(targets)
    for index, target in enumerate(targets):
        for dep in target.deps:
            if dep not in indices:
                raise BuildError(f"target {target.name!r} depends on unknown target {dep!r}")
            dep_index = indices[dep]
            if dep_index == index:
                raise BuildError(f"dependency cycle involving {target.name!r}")
            dependents[dep_index].append(index)
            indegree[index] += 1

    ready = [index for index in range(len(targets)) if indegree[index] == 0]
    heapq.heapify(ready)
    ordered = []
    while ready:
        index = heapq.heappop(ready)
        ordered.append(targets[index])
        for child in dependents[index]:
            indegree[child] -= 1
            if indegree[child] == 0:
                heapq.heappush(ready, child)

    if len(ordered) != len(targets):
        raise BuildError("dependency cycle detected")
    return ordered
