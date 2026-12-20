---
description: Validate the built feature against every acceptance criterion, run the one final review, and turn what blocks into a single fix batch
argument-hint: "[autopilot — when invoked by /sddx:build]"
---

Read the `sdd-protocol` skill first. You will need its `panel.md` reference at
step 3.

`$ARGUMENTS` is `autopilot` when `/sddx:build` invoked you: you ask the user
nothing, and return to the build at step 5.

This is the **only blocking review of the build.** Nothing reviews code between
waves except the full check, so this pass reads the whole feature once, and
everything it finds is fixed together, in one batch.

## 1. Gate

Read `.sdd/ACTIVE`, `progress.md`, `spec.md`, and the task lines of `tasks.md`
(`grep -nE '^### |status:|sensitive:'`).

- Phase is before `building` → there is nothing built to validate. Stop.
- Phase is `building` with tasks outstanding, not in `autopilot` → a
  **mid-flight check**: run steps 2 and 4, report, change nothing. Say clearly
  that N tasks remain.
- Otherwise set phase `validation`.

## 2. Validate against the contract, criterion by criterion

This asks one question: **does the thing the spec promised actually happen?**
For each acceptance criterion, establish the answer from evidence, not from the
fact that a task was marked done — but do not re-gather evidence that exists:

- **Full check.** If `verification/full-check.md` records `pass` at the current
  fingerprint (computed as the protocol describes), cite it — the code has not
  moved since. Otherwise run it once, output reduced to failures and the summary,
  and record the result there.
- **Map criteria to tests from `verification/`** (or a legacy
  `verification.md`). Open a named test only to confirm it asserts the
  criterion. Search the code only for a criterion the evidence does not cover —
  a criterion with no coverage is unverified, however the code looks.
- **The `manual` lines, driven by you, once.** Start the app once — with the
  `run` skill if the session has it, a browser tool for a web UI, or the
  commands in `context.md` — and walk every `manual` line in a single pass: the
  primary flow and what each line names, no exploratory testing. Stop the app
  afterwards. Only what you genuinely cannot drive (a real payment, a phone, a
  third-party inbox) becomes a **human check**: trace it through the code and
  write exactly what a person should do to confirm it.

Also check the non-functional requirements. They are the ones that quietly go
unimplemented, because no task felt like it owned them.

## 3. The final review

Read `panel.md` for the final-review seats, say in one line who sits and who
was left out, and dispatch them all in one message. Each gets the diff of the
whole feature limited to its paths (`git diff <build base> HEAD -- <paths>`, the
base from the decision log), the full-check result in one line, the
`verification/` directory, and the review file `reviews/<persona>-final.md`.
QA also gets any `reviews/qa-wave-*.md` written in the background during the
build, to confirm or drop what they found.

## 4. Consolidate

Read the review files. Merge overlaps, drop what the decision log settles, and
sort everything — criteria and findings — into:

- **Blocking** — a criterion that FAILs or is UNVERIFIED for lack of a test, and
  every blocking review finding whose fix stays inside the spec.
- **Needs the user** — a finding whose fix would change an acceptance criterion
  or the scope. Not fixed; it goes to the PR as a question.
- **Human checks** — from step 2.
- **Non-blocking** — kept, not acted on.

A disagreement between seats that changes nothing in the spec: decide it, log
it as `[assumption]`, move on.

Write `validation.md` in the feature directory, in the user's language: one line
per criterion — **PASS** with the evidence, **FAIL** with what actually happens,
**UNVERIFIED** with what is needed — then the four lists above. Do not round
UNVERIFIED up to PASS. This file becomes the PR body.

## 5. Close or hand back the fix batch

**Blocking items** → append a `## Fix batch` section to `tasks.md`: tasks `F1`,
`F2`… in the task format, each grouping the blocking items of **one area**, with
`touches`, `wave:` numbers following the wave rules in `/sddx:plan`, and an
acceptance line that names the finding (review file and title) or criterion it
resolves and the test that proves it. As few tasks as areas, not one per
finding. Set phase back to `building` and log `final review: <n> blocking → fix
batch F1–Fn`.

**No blocking items** → tick the `validation` gate, set phase `done`, update
`updated:`, and log it. Human checks and items needing the user do not hold the
gate: they are listed for the person reviewing the PR.

**In `autopilot`:** return one line — `pass` or `fix batch F1–Fn` — plus the
counts per list. The build runs the batch, re-checks once and opens the PR.

**Invoked by the user:** report per criterion and the consolidated findings —
never raw panel output — then point at `/sddx:build`, which runs the fix batch
and opens the PR, or at `/sddx:archive` if the phase is `done` and the PR has
merged.
