---
description: Turn the approved spec into ordered tasks, grouped into parallel waves, with verifiable acceptance criteria
argument-hint: "[autopilot — when invoked by /sddx:build]"
---

Read the `sdd-protocol` skill, then its `artifacts.md` reference.

`$ARGUMENTS` is `autopilot` when `/sddx:build` invoked you: then you ask the user
nothing, and return to the build instead of handing off (§5).

## 1. Gate

Read `.sdd/ACTIVE` and `progress.md`.

- No active feature → `/sddx:new`. Stop.
- `spec.md` is not `approved` → say so, point at `/sddx:spec`. Stop. Planning
  against a draft is how the plan and the contract drift.
- Already `building` → point at `/sddx:build` or `/sddx:status`. Stop.

## 2. Ground the plan

Start from `context.md`; the spec phase wrote it so this phase does not repeat
that reading. Fill only what planning needs and the briefing lacks, and
**append it to `context.md`** — every implementer will read it:

- **the check commands** — the targeted form for one area and the full form,
  both with quiet output. Implementers cannot verify anything without these
- **the worktree setup** — what a fresh `git worktree` of this repo needs before
  the targeted check runs: installing or linking dependencies, copying env
  files. Try it once in a scratch worktree (`git worktree add`, run it, run one
  targeted check, `git worktree remove --force`). If it cannot work, write
  `worktree setup: none — run waves serially` and say why
- the existing patterns for this kind of work
- what already exists that this feature should reuse — it shapes the tasks more
  than anything else

## 3. Write the tasks

Write `tasks.md` from the template, sized as `artifacts.md` describes: **one
implementer dispatch per task, and as few, as vertical, as that allows.** The
size table in the protocol gives the target count; every task carries fixed
overhead whatever its size.

- **Every task maps to at least one criterion**, and **every criterion is covered
  by a task.** A task satisfying none is scope creep or a missing criterion —
  resolve which, out loud.
- **`touches` with line ranges** where files are large. It is what the implementer
  reads — and what decides which tasks can run in parallel.
- **Acceptance is verifiable, cheapest proof first** — a test that fails before
  and passes after, a command whose output changes. For UI, a component test
  that renders the state beats driving the app. Mark `(manual)` only what truly
  needs the running app; validation drives those once, nobody earlier.
- **Order by dependency**, with something demonstrable working early.
- Include the unglamorous work — migration, rollback, telemetry, docs — when the
  non-functional requirements imply it. Fold it into the slice it belongs to
  rather than giving it a task of its own.

### Waves

Give every task a `wave:` number. Tasks in one wave run at the same time, each in
its own worktree, so a wave must satisfy all of:

- no task in it depends on another in it — dependencies point to earlier waves
- **no file appears in the `touches` of two tasks in it**
- at most one task in it touches a shared registry: the dependency manifest and
  lockfile, migrations with sequential names, a schema file, a route or
  dependency-injection registry, a barrel `index` file

When in doubt, a later wave. A wrong wave costs a conflict and a re-run; a
missing wave costs only time. The plan is as fast as its number of waves, not its
number of tasks — shape the tasks so the waves are few.

## 4. Review the plan

Read `panel.md` for the plan seats. `express` has none: check the two coverage
invariants and the wave rules yourself and say you did. Otherwise dispatch as
`panel.md` describes, with review files `reviews/<persona>-plan.md`, and
consolidate — fixing what you can yourself.

No second round at planning. A plan that needs one has a spec problem — say that
instead. In `autopilot`, a spec problem is a stop: return it to the build.

## 5. Close planning

Tick the `planning` gate, set phase to `building`, update `updated:`. Task status
lives in `tasks.md` only; do not copy it into `progress.md`.

**In `autopilot`:** return the task list in one line per task — ID, wave, title,
what it satisfies — and nothing else. Ask nothing; the build continues.

**Invoked by the user:** show the tasks the same way, grouped by wave, with the
count and the critical path. For `standard` and `deep`, ask once whether the
order is right — they often know a sequencing constraint you cannot see. Then
point at `/sddx:build`, which carries it to a draft PR, after a `/clear`.
