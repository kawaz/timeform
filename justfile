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

# タイムゾーンあり版 (docs/SPEC-timezone-ja.md) が前提にしている基本版の行を見張る。見張っている行を直すと docs/SPEC-timezone-watch.tsv に差分が出るので、タイムゾーンあり版の対応する記述を確かめてから commit する
tz-watch:
    scripts/tz-watch docs/SPEC-timezone-watch.tsv docs/SPEC-ja.md

# docs の検査 (見張りの一覧の作り直し)
ci: tz-watch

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

# push default branch to origin (ci で見張りの一覧を作り直し、差分が残っていれば ensure-clean で止まる)
push: check-on-default-branch ci ensure-clean
    bump-semver vcs push --branch "$(bump-semver vcs get default-branch)" --jj-bookmark-auto-advance
