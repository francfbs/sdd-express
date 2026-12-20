#!/usr/bin/env bash
# sdd-express — Stop hook.
# The workflow's failure mode is code that moves while the ledger does not.
# Implementers commit every task, so during a build uncommitted code outside
# .sdd/ is only legitimate while some task is claimed `in-progress`. If a
# feature is mid-build, the tree has uncommitted changes, and no task in
# tasks.md claims them, block the stop and say what to record.
#
# Exit 0 = allow stop. Exit 2 = block, stderr goes back to the model.

set -u

input=$(cat 2>/dev/null || echo '')

# Loop guard: never block a stop that was already triggered by this hook.
case "$input" in
  *'"stop_hook_active"'*'true'*) exit 0 ;;
esac

[ -f .sdd/ACTIVE ] || exit 0

slug=$(tr -d '[:space:]' < .sdd/ACTIVE 2>/dev/null)
[ -n "$slug" ] || exit 0

dir=".sdd/features/${slug}"
prog="${dir}/progress.md"
[ -f "$prog" ] || exit 0

phase=$(grep -m1 'phase:' "$prog" 2>/dev/null | sed 's/.*phase:[^ ]*[[:space:]]*//' | tr -d '*' | tr -d '[:space:]')
case "$phase" in
  building|validation) ;;
  *) exit 0 ;;
esac

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0

# Real changes = anything outside .sdd/ itself.
changed=$(git status --porcelain 2>/dev/null | grep -v '\.sdd/' | head -c 1)
[ -n "$changed" ] || exit 0

# A claimed task explains uncommitted work: an interrupted or resumable wave.
if [ -f "${dir}/tasks.md" ] && grep -qE 'status:\**[[:space:]]*in-progress' "${dir}/tasks.md" 2>/dev/null; then
  exit 0
fi

cat >&2 <<EOF2
sdd-express: the ledger has drifted from the code.

Feature '${slug}' is in phase '${phase}' and the working tree has uncommitted
changes outside .sdd/, but no task in ${dir}/tasks.md is in-progress — and
implementers commit every task they finish.

Before finishing: if this work belongs to a task, set its status in tasks.md
and record what was verified in verification/<ID>.md; if a decision was taken,
append it to the decision log in ${prog}. If the changes are unrelated to this
feature, say so explicitly to the user instead.
EOF2

exit 2
