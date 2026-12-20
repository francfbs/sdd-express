# Artifact formats

Reference for the `sdd-protocol` skill. Read it when writing or restructuring a
feature's artifacts. Starting templates for `progress.md`, `questions.md`,
`spec.md` and `tasks.md` are in `templates/` beside this file; `progress.md` is
described in the core protocol.

## questions.md — the interview record

Two sections: **Open** and **Resolved**.

An open question says why it blocks — which downstream choice depends on it —
and is marked `blocking` or `non-blocking`. Only blocking questions gate
discovery; a non-blocking one is recorded and proceeded without.

A resolved question carries the answer, the date and the reasoning, including
the options considered and rejected. Move questions from Open to Resolved;
never delete them. The rejected options are often the most useful thing in the
file six months later.

## spec.md — the contract

What is being built, for whom, how we know it works, and what is out of scope.
Not a design document and not a plan — no file names, no library choices.
Required sections:

- **Problem** — what is broken or missing today, in the user's terms
- **Users and context** — who does this, when, under what pressure
- **Behaviour** — what the system does, as observable statements
- **Acceptance criteria** — numbered `AC-1`, `AC-2`…, each independently
  verifiable. This is what `/sddx:qa` checks. A criterion nobody can test is not
  a criterion
- **Non-functional requirements** — performance, security, accessibility,
  retention; only what applies. Omit the heading otherwise
- **Out of scope** — specific. This is what stops scope creep
- **Open risks** — what could make this wrong

Write criteria as outcomes, not steps: "a receptionist can cancel an appointment
up to 2 hours before it starts, and the patient receives a WhatsApp notification
within 60 seconds" — not "add a cancel button". Undecided but non-blocking calls
are written in and marked `[assumption]`.

## tasks.md — the plan

```markdown
### T3 — Cancel endpoint enforces the 2-hour window
- **status:** todo | in-progress | done | blocked | dropped
- **wave:** 2
- **depends on:** T1, T2
- **touches:** src/api/appointments.ts:40-95, src/domain/cancellation.ts
- **satisfies:** AC-4, AC-5
- **acceptance:** Cancelling inside the window returns 422 with code
  `CANCEL_WINDOW_CLOSED`; outside it returns 200 and emits `appointment.cancelled`.
  Covered by a test that fails before the change.
```

This file is the only place task status lives. The build adds
`- **sensitive:** yes` to a task whose diff changed authorization, policies,
auth, secrets, payments, upload or an untrusted input surface.

**Waves.** Tasks with the same `wave:` run at the same time, each in its own
worktree: no dependency between them, no file in the `touches` of two of them,
at most one touching a shared registry (manifest and lockfile, sequential
migrations, schema, route or DI registry, barrel file). Dependencies point to
earlier waves. Fewer waves is a faster build; a wrong wave costs a conflict and
a re-run.

**Fix batch.** The final review appends a `## Fix batch` section with tasks
`F1`, `F2`… in the same format — one per area, not one per finding — whose
acceptance names the review finding or criterion each resolves.

**A task is sized to one implementer dispatch.** A fresh subagent holding only
`context.md`, this block and the criteria it satisfies must be able to finish it
and verify it. That is the limit — not a file count.

**Within that limit, prefer fewer, larger, vertical tasks.** Every task pays a
fixed overhead — claim, dispatch, record — whatever its size, so five thin
horizontal tasks cost far more than two slices that each run end to end, and
the slices demonstrate something working earlier. The size table in the core
protocol gives the target count. Split a task only when one criterion cannot
verify it, or when it mixes two things that could fail for unrelated reasons.

**Acceptance, cheapest proof first:** a unit or component test, then an
integration test, then a command whose output changes. A criterion that only a
running app can show — a visual state, a real third-party round trip — is marked
`(manual)` in the acceptance line. The implementer proves what a test can and
defers the rest to the single pass `/sddx:qa` makes through the running app.
Keep `(manual)` rare; each one is a human step at validation.

**`touches` is what the implementer reads**, and nothing else by default. Give
line ranges where a file is large and only part of it matters.

A task may only depend on tasks above it.

## verification/ — the evidence

Agent-only, in English. One file per task, `verification/<ID>.md`, written by its
implementer and replaced when the task is re-dispatched — one file each, so
parallel implementers never write the same file:

```
### T3 — done
- AC-4: `<command>` → 6 pass; "<test name>" failed before the change
- AC-5: manual — <what needs the running app>
- not run: full suite, e2e
```

`verification/full-check.md` holds one line, overwritten by the build after each
wave's full check: `<pass|fail> @<fingerprint> — <summary line>`.

Reviewers read these instead of re-running the checks; validation uses them as
the map from criterion to test, and drives the running app only for the
`manual` lines.

## validation.md — the verdict

Written by `/sddx:qa`, in the user's language, and used as the PR body: one line
per acceptance criterion — PASS, FAIL or UNVERIFIED with its evidence — then
what needs the user (a fix that would change the spec), the human checks, the
`[assumption]` decisions from the build, and the non-blocking findings.

## context.md — the briefing

Written by `/sddx:spec` before the first panel dispatch, from the reading that
drafting the spec already required. Every subagent in every later phase reads it
instead of the codebase — so anything missing from it, every one of them pays to
rediscover.

In English. **Extended, never rewritten**: `/sddx:plan` adds the check commands
and patterns, implementers append what they learn. Keep it under ~1,500 words.
Past that it is turning into a copy of the codebase; cut back to what bears on
this feature.

```markdown
# Briefing — <feature>

## Stack and conventions
Versions, frameworks and the local rules that constrain this feature. Quote the
relevant CLAUDE.md lines rather than pointing at the file.

## How this project is checked
- targeted: the command that tests one file or area, with quiet output
  (e.g. `npx vitest run <path> --reporter=dot`)
- full: the whole suite, lint and type check, output reduced to failures
- how to confirm a test fails before a change, if the project has a convention
- worktree setup: what a fresh `git worktree` needs before the targeted check
  runs (e.g. `ln -s <repo>/node_modules node_modules && cp <repo>/.env .env`),
  tried once by `/sddx:plan` — or `none — run waves serially`, with why

## What already exists
Files this feature touches or reuses: path, the line range that matters, one
line on what it does.

## Configuration that bears on this feature
The actual auth setup, policies, schema, env contract — pasted, not referenced.

## Decisions already settled
The decision-log entries that close questions, so nobody re-opens them.

## What we deliberately do not know yet
Open non-blocking questions, so nobody reports them as findings.

## Learned during build
One line each, appended by the build from implementers' `learned:` lines: a gotcha, a helper that exists, a
command form that works. Only what the next task would otherwise rediscover.
```
