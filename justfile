# timespec-ts justfile
#
# 今は仕様 (docs/) だけのリポ。recipe は docs の検査と push の gate だけを持つ。

set shell := ["bash", "-euo", "pipefail", "-c"]

set positional-arguments

# default behaviour: alias for `list`
default: list

# show the recipe list
list:
    @just --list --unsorted

# ---------- docs ----------

# 【TZ】 の印が付いた行の一覧 (docs/SPEC-tz-marks.tsv) を作り直す。印の付いた行を直す・印を足す・外すと一覧が変わるので、差分が出たらタイムゾーンあり版 (docs/SPEC-timezone-ja.md) の対応する記述を確かめてから一覧を commit する
tz-marks:
    scripts/tz-marks docs/SPEC-tz-marks.tsv docs/SPEC-ja.md docs/SPEC-timezone-ja.md

# docs の検査 (印の一覧の作り直し)
ci: tz-marks

# ---------- gates ----------

# working copy is clean
[private]
ensure-clean:
    bump-semver vcs is clean

# fail if the current bookmark / branch is not the default
[private]
check-on-default-branch:
    bump-semver vcs is on-default-branch

# ---------- push ----------

# push default branch to origin (ci で印の一覧を作り直し、差分が残っていれば ensure-clean で止まる)
push: check-on-default-branch ci ensure-clean
    bump-semver vcs push --branch "$(bump-semver vcs get default-branch)" --jj-bookmark-auto-advance
