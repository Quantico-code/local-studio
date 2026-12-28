# minibuild incremental build contract

This document is normative. Hidden tests check every rule below.

## 1. Spec file format

A spec file is JSON: an object with a `targets` array. Each entry is an object:

- `name` — non-empty string, unique within the spec;
- `command` — string, the shell command that builds the target;
- optional `deps` — array of dependency target names (default `[]`);
- optional `sources` — array of input file paths relative to the project root
  (default `[]`);
- optional `outputs` — array of output file paths relative to the project root
  (default `[]`).

`minibuild.model.load_spec(path) -> list[Target]` parses and validates the
format. Any unreadable file, invalid JSON, non-object top level, missing
`targets` array, missing required field, wrong field type or empty name raises
`minibuild.model.BuildError`. `Target` is a frozen dataclass whose optional
fields are tuples.

## 2. Planning

`minibuild.graph.plan_targets(targets) -> list[Target]` returns a build order
where every dependency appears before any target that depends on it. The order
is deterministic: repeatedly select, among all not-yet-planned targets whose
dependencies are all already planned, the target that appears **earliest in
the input list**.

`plan_targets` raises `BuildError` when two targets share a name, when a target
depends on an unknown name, or when the dependency graph contains a cycle
(including a self-dependency). It must not mutate the input list.

## 3. Cache keys

`minibuild.cache.compute_key(target, dep_keys, root) -> str` returns a
deterministic key string (e.g. a SHA-256 hex digest) derived from:

- the exact `target.command` string;
- the declared `target.sources`: for each source, its relative path and the
  content of `root / source` (a missing source contributes a fixed sentinel so
  that creating it later changes the key);
- the dependency keys: `dep_keys` is a mapping of dependency name → key for
  every declared dependency.

The key must **not** depend on file modification times, timestamps or how many
times the target has run. Touching a source without changing its content must
not change the key. Changing a dependency's key must change the key.

The cache file is JSON (its internal shape is up to the implementation). A
missing, unreadable, malformed or wrongly shaped cache file is treated as an
empty cache — never a crash — and is overwritten on the next save. Parent
directories of the cache path are created when saving.

## 4. `minibuild.runner.run_build`

```
run_build(targets, cache_path, root=None, execute=None) -> dict
```

- `root` is the project root (`str` or `pathlib.Path`); default is the current
  working directory. Relative source and output paths resolve against `root`,
  and commands run with `root` as their working directory.
- `execute` is an optional callable `execute(command: str, cwd: pathlib.Path)
  -> int` returning an exit code. When omitted, run the command through the
  system shell in `root` and use its exit code.
- Targets are visited in `plan_targets` order. Compute each target's key using
  the keys already computed for its dependencies.
- A target is a cache hit (added to `skipped`, `execute` not called) only when
  the cache holds an entry for that target with the same key **and** every
  declared output exists as a file under `root` whose SHA-256 matches the hash
  recorded when the target was cached. A target with no declared outputs is a
  hit whenever its key matches.
- On a miss, call `execute` and add the target's name to `executed`. If the
  exit code is non-zero, or if a declared output is missing after a zero exit,
  the target is failed: set `failed` to its name, do **not** cache it, and stop
  visiting further targets (they appear in neither list).
- On success, record the target's key and the hashes of every declared output
  in the cache, persist the cache immediately, and continue. Successful
  targets before a failure must remain cached for later runs.
- Return exactly `{"executed": [...], "skipped": [...], "failed": name_or_None}`
  where the two lists hold target names in visit order.

## 5. CLI

```
python -m minibuild.cli --spec SPEC --cache CACHE [--root ROOT]
```

- `--spec` and `--cache` are required; `--root` defaults to `.`.
- `minibuild.cli.main` must call `minibuild.runner.run_build` (through the
  `minibuild.runner` module, not a copy of the function or duplicated logic).
- On success or on a failed target, print a single JSON object to stdout with
  exactly the keys `executed`, `skipped` and `failed` (the `run_build` result).
  Exit 0 when `failed` is null, exit 1 when a target failed.
- On a spec or planning `BuildError`, print a message to stderr and exit 2.

## 6. Module layout and constraints

- Keep the modules `minibuild.model`, `minibuild.graph`, `minibuild.cache`,
  `minibuild.runner` and `minibuild.cli`. The core modules must not import
  `minibuild.cli`.
- Standard library only: no third-party dependencies (`pyproject.toml` keeps
  `dependencies = []`).
- The existing test suite in `tests/` must keep passing.
