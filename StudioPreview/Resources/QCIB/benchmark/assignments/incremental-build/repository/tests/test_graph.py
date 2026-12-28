import json

from minibuild.graph import plan_targets
from minibuild.model import Target, load_spec


def test_plan_puts_dependencies_first():
    lib = Target(name="lib", command="build lib")
    app = Target(name="app", command="build app", deps=("lib",))
    plan = plan_targets([lib, app])
    assert [target.name for target in plan] == ["lib", "app"]


def test_load_spec_reads_targets(tmp_path):
    spec = tmp_path / "spec.json"
    spec.write_text(json.dumps({
        "targets": [
            {"name": "a", "command": "echo hi", "deps": ["b"], "sources": ["x"], "outputs": ["y"]},
            {"name": "b", "command": "echo b"},
        ]
    }), encoding="utf-8")
    targets = load_spec(spec)
    assert [target.name for target in targets] == ["a", "b"]
    assert targets[0].deps == ("b",)
    assert targets[0].sources == ("x",)
    assert targets[0].outputs == ("y",)
    assert targets[1].deps == ()
    assert targets[1].sources == ()
    assert targets[1].outputs == ()
