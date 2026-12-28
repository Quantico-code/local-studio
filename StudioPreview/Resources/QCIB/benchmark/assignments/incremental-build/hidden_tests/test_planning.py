import pytest

from minibuild.graph import plan_targets
from minibuild.model import BuildError, Target


def _t(name, deps=()):
    return Target(name=name, command="build " + name, deps=tuple(deps))


def test_empty_targets_returns_empty_plan():
    assert plan_targets([]) == []


def test_earliest_input_index_tie_break():
    targets = [_t("app", ["lib"]), _t("extra"), _t("lib")]
    plan = plan_targets(targets)
    assert [target.name for target in plan] == ["extra", "lib", "app"]


def test_diamond_graph_plan():
    targets = [_t("d", ["b", "c"]), _t("b", ["a"]), _t("c", ["a"]), _t("a")]
    names = [target.name for target in plan_targets(targets)]
    assert names == ["a", "b", "c", "d"]


def test_duplicate_names_raise():
    with pytest.raises(BuildError):
        plan_targets([_t("a"), _t("a")])


def test_unknown_dependency_raises():
    with pytest.raises(BuildError):
        plan_targets([_t("a", ["ghost"])])


def test_cycles_raise():
    with pytest.raises(BuildError):
        plan_targets([_t("a", ["b"]), _t("b", ["a"])])
    with pytest.raises(BuildError):
        plan_targets([_t("a", ["a"])])


def test_plan_does_not_mutate_input_list():
    targets = [_t("app", ["lib"]), _t("lib")]
    before = list(targets)
    plan_targets(targets)
    assert targets == before


def test_complex_graph_satisfies_every_dependency():
    targets = [
        _t("e", ["b", "c", "d"]),
        _t("d", ["a"]),
        _t("c", ["a"]),
        _t("b"),
        _t("a"),
    ]
    names = [target.name for target in plan_targets(targets)]
    assert sorted(names) == ["a", "b", "c", "d", "e"]
    for target in targets:
        for dep in target.deps:
            assert names.index(dep) < names.index(target.name)
