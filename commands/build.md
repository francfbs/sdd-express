---
description: Carry the approved spec to a draft PR — plan, build in parallel waves, validate, fix, open the PR — stopping only for a decision that changes the contract
argument-hint: "[T3 | through T5]"
---

Read the `sdd-protocol` skill — the core only. You need its `panel.md` at the
final review, not before.

**You are the orchestrator, not the implementer.** Each task goes to a fresh
`sddx:sdd-implementer` subagent, so this conversation holds only short reports
and stays small however long the run is.

**Running this command is the authorization to finish the feature.** The user
approved the spec; from here you plan, build, validate and fix on your own, and
hand back a draft PR. You advance each phase as its gate passes. You stop only
for one of the conditions in §7 — never to ask permission for the next step.

## 1. Gate and setup

Read `.sdd/ACTIVE` and the `progress.md` header.

- Phase before `planning`, or `spec.md` not `approved` → say so, point at
  `/sddx:spec`. Stop.
- Phase `done` → the PR step (§6.4) may still be pending; otherwise point at
  `/sddx:archive`. Stop.
- Resuming: phase `validation` → go to §6.1. A `## Fix batch` in `tasks.md` →
  run its open tasks (§4), then §6.3.

**Branch.** If the current branch is not `sddx/<slug>`, create it from `HEAD`
and log `build base: <branch>@<short sha>` — that branch is the PR's base. On
resume, reuse the branch and the logged base.

**Dirty tree.** Uncommitted changes outside `.sdd/` that no `in-progress` task
explains → stop and ask; they are not yours to commit or discard. Changes an
`in-progress` task explains are a resumed run: dispatch that task with
**resume**.

**Leftover worktrees.** A session that died mid-wave leaves them behind. For each
`in-progress` task, look in `git worktree list` for its branch: a branch with
the task's commit is merged as in §4c; one without is removed, and the task
re-dispatched from scratch.

## 2. Plan, if there is no plan

Phase `planning` (no `tasks.md` yet) → invoke the `sddx:plan` skill with the
argument `autopilot`. It writes `tasks.md` with waves, completes `context.md`,
sets phase `building` and returns without asking anything. Continue with what it
returns.

`context.md` without check commands or a `worktree setup` line → a feature
planned before this workflow. Complete them once now, per `artifacts.md`. Tasks
without `wave:` are each their own wave, in file order — do not re-plan them.

## 3. Mode

| Argument | Mode |
|---|---|
| *(empty)*, or `all` | **autopilot** — everything to a draft PR |
| `T3` | **single** — that task alone, in the main tree, then stop |
| `through T5` | **partial** — the waves up to T5, then stop with no final review |

A named task with unfinished dependencies: say so and ask first.

## 4. The waves

Read task state from headings and status lines only:
`grep -nE '^### |status:|wave:' tasks.md`. A wave is runnable when every task
it depends on is `done`. Take the lowest runnable wave.

### 4a. Claim

Set every task of the wave to `in-progress` in **one** edit of `tasks.md`, and
`updated:` in `progress.md`. If the session dies, that is where the next resumes.

### 4b. Dispatch

Record the wave base: `git rev-parse HEAD`.

- **One task** → one `sddx:sdd-implementer` in the main tree.
- **Two or more** → one `sddx:sdd-implementer` per task, **all in one message**,
  each with `isolation: "worktree"`. If `context.md` says worktrees cannot be
  set up for this project, run the wave's tasks one after another in the main
  tree instead, and log that once.

The prompt is: the absolute path of the feature directory, the task ID, and
`worktree` / `resume` / a failure or finding to fix when those apply.
**Nothing else** — the implementer reads its slices itself.

### 4c. Merge (parallel waves only)

Each worktree implementer commits its task on the worktree's branch; the
dispatch result names the branch (else `git worktree list`). For each task that
reported a commit — `done` or `unverified` — in task order:

1. `git cherry-pick <wave base>..<branch>`
2. Conflict → `git cherry-pick --abort`, set the task back to `todo`, and run it
   again in the main tree after this wave's merges. Do not resolve conflicts by
   hand: the re-run on top of the merged code is cheaper and verified.
3. `git worktree remove --force <path>` and `git branch -D <branch>`, also for
   tasks that committed nothing.

Repairs and re-runs after this point happen in the main tree.

### 4d. Record

From each report:

- `git log --stat -1 <commit>` matches `changed:` — a report whose files did not
  move is not `done`, whatever it says.
- `done` → `done`. `unverified` → **repair**: re-dispatch with the failing line,
  at most twice; still failing → `blocked`. `blocked` → `blocked`, with what it
  waits on. `needs-decision` → §5.
- `sensitive: yes` → add `- **sensitive:** yes` to that task's block; the final
  review seats the security reviewer from it.
- `learned:` lines → append to `## Learned during build` in `context.md`.
- Write all of the wave's statuses in **one** edit of `tasks.md`.

**Do not read the diffs yourself.** The final review does that.

### 4e. Full check

Run the **full** check from `context.md` once per wave, output reduced to
failures and the summary line. Red → attribute each failure to a task of this
wave by its paths and repair it (re-dispatch with the failure, at most twice).
Failures that belong to no task of this feature → §7.

Overwrite `verification/full-check.md` with one line:
`<pass|fail> @<fingerprint> — <summary line>`, the fingerprint taken as the
protocol describes. Validation reuses the result while the code is unchanged.

**`deep` only:** when the wave is green, dispatch `sddx:sdd-qa-engineer` in the
background on the wave's diff (`git diff <wave base> HEAD -- <paths>`), review
file `reviews/qa-wave-<n>.md`. Never wait for it and never act on it here — the
final review reads it.

Then the next wave. Tasks blocked after repair do not stop the run while other
waves remain runnable; they are listed at the end.

## 5. Decisions — decide what you can, log it, keep going

An implementer reports `needs-decision` with the question and options.

- **The choice changes no acceptance criterion, no scope boundary, and nothing
  irreversible** (data migration on real data, security posture, external cost,
  a public API others consume) → choose the option most consistent with the
  spec, `context.md` and the code around it. Log it in the decision log as
  `[assumption] <question> → <choice>, because <reason>`, and re-dispatch the
  task with the decision. The assumptions go in the PR for the user to review.
- **Otherwise** → it is a stop condition (§7). Propose the spec amendment.

## 6. Validate, fix once, open the PR

When every task is `done` or `dropped`, tick the `building` gate.

1. **Validate.** Invoke the `sddx:qa` skill with the argument `autopilot`. It
   checks every criterion, drives the `(manual)` ones itself when it can, runs
   the final review, writes `validation.md`, and either sets phase `done` or
   appends a **fix batch** (`F1`, `F2`…) to `tasks.md` and sets phase back to
   `building`.
2. **Fix batch.** Run the `F` tasks as waves, exactly as §4. One batch, once.
3. **Re-check.** Full check, then re-dispatch only the seats whose blocking
   findings were fixed, in one message, with the diff since the batch's base,
   the finding list and `reviews/<persona>-recheck.md`. One round, never more.
   Pass → tick `validation`, set phase `done`, update `validation.md`. Blocking
   findings left → they go to the PR as open, and the report says so (§7).
4. **The PR.** If `.sdd/` is tracked, commit its changes as
   `sddx(<slug>): ledger`. Push `sddx/<slug>` and open a **draft** PR against the
   build base with `gh pr create --draft`. The body, in the user's language,
   from `validation.md` and the decision log:
   - one line per acceptance criterion — PASS / FAIL / UNVERIFIED and its evidence
   - the `[assumption]` decisions taken during the build
   - non-blocking findings, and blocking ones still open
   - what a human should still look at, if anything

   No remote or no `gh` → leave the branch and give the user the push and
   `gh pr create` commands.

**Never merge.** The PR is where the user takes over.

## 7. Stop conditions

Stop and report only when:

1. **A decision changes the contract** — an acceptance criterion, the scope, or
   something irreversible (§5). Propose the amendment; the user decides.
2. **Everything remaining depends on a `blocked` task**, after repair.
3. **Checks fail for a reason that is not this feature** — a pre-existing break,
   a flaky suite, the environment.
4. **Uncommitted changes nobody explains** (§1).
5. **You reached the `through` target**, or ran the single named task.

Blocking findings left after the one fix round are **not** a stop before the PR:
open it as a draft with them listed first. Never carry on past a real stop
condition because the remaining work looks easy.

## 8. Report

One line per task — ID, title, status, a clause on what it did — grouped by wave.
Then: the validation result per criterion in a line each, the assumptions taken,
what the final review fixed, what is still open, and the PR link. The shape of
the run and its exceptions, not a narration.

End with the next action: review the PR, and `/sddx:archive` after it merges.
On a stop, the condition that fired and the single next action instead.

## On parallelism

Tasks in one wave have no dependency between them and touch disjoint files —
`/sddx:plan` guarantees it. Each runs in its own worktree, so nothing else edits
its tree while it works, and the merge is mechanical. A conflict means the plan
was wrong about disjointness: the task re-runs on top of the merged result
rather than being resolved by hand.
