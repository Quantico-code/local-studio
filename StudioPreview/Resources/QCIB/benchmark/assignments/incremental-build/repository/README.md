# minibuild

A small build tool: declare targets and their dependencies in a JSON spec,
plan a dependency-first build order, and (in the next release) skip targets
whose inputs have not changed.

## Usage

```bash
python -m minibuild.cli --spec build.json --cache .minibuild-cache.json --root .
```

```python
from minibuild.model import load_spec
from minibuild.runner import run_build

targets = load_spec("build.json")
summary = run_build(targets, ".minibuild-cache.json", root=".")
```

## Status

The starter implementation always runs every target in dependency order and
has no persistent cache. The incremental build contract for this release is
normative and lives in `docs/spec.md`; read it in full before changing code.
