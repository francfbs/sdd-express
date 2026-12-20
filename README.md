# sdd-express

**Spec-driven feature development for [Claude Code](https://claude.com/claude-code).**

Most AI-assisted features start with a prompt and end with a diff nobody can
explain a month later. `sdd-express` puts a workflow in between: an interview
that produces a real specification, a panel of expert critics that finds its
holes before any code exists, tasks with acceptance criteria you can actually
check, and a ledger on disk that survives compaction, a closed terminal, and a
two-week gap.

It is deliberately close to spec-driven tools like OpenSpec, with two things
added: **a phased flow with gates**, and **expert personas that argue with the
spec before you build it.**

---

## Install

From your shell, not inside Claude Code:

```bash
claude plugin marketplace add francfbs/sdd-express   # register the catalogue
claude plugin install sddx@sdd-express               # install from it
```

Both are needed on a new machine: the second command looks the plugin up in a
local copy of the catalogue that the first one creates.

Then, in a Claude Code session that is already open:

```
/reload-plugins
```

`claude plugin install` runs outside the session, so the plugin loads on your
next launch or when you reload. Confirm with `/plugin list` — you should see
`sddx`, and `/sddx:new` in the command autocomplete.

It installs to **user scope** by default, which means every project. Use
`--scope project` to install it for everyone who clones one repository (this
writes `.claude/settings.json` there, which you then commit), or `--scope local`
for just yourself in just that repository.

<details>
<summary>Installing from the <code>/plugin</code> panel instead</summary>

`/plugin install sddx@sdd-express` inside a session does **not** install on its
own — it opens the plugin's detail view, and the install only happens once you
pick an installation scope there and confirm. Leaving that panel early looks
like the command worked when nothing was written. The full path is:

1. `/plugin` → **Discover** tab
2. Select `sddx`, press **Enter**
3. Choose a scope — **User**, **Project**, or **Local**
4. Confirm
5. **Esc** to close the panel; the reload runs for you

The shell commands above avoid the interactive step entirely, which is why they
are the recommended path.
</details>

Nothing else to configure. The plugin brings its own commands, agents, skill and
hooks.

### What it writes where

**Installing writes nothing to your project.** The plugin is cloned to
`~/.claude/plugins/marketplaces/sdd-express/` and registered in your user
settings. The one exception is installing at `project` scope, which records the
plugin in `.claude/settings.json` so everyone who clones the repo gets it.

**Using it creates two things in your project**, both meant to be committed:

```
.sdd/                                ← on /sddx:new — the ledger, spec, tasks, reviews
.claude/agents/sdd-domain-expert.md  ← the domain expert distilled from your interview
```

The second one is worth knowing about: the plugin writes a subagent into your
repo's own `.claude/agents/`. That is how this project gets a domain expert that
knows your business instead of the plugin's generic one — and it is yours to
edit or delete.

### Updating

```bash
> /plugin marketplace update sdd-express   # refresh the catalogue
> /plugin update sddx                      # update the plugin
> /reload-plugins                          # apply it to the running session
```

**Auto-update is off by default for third-party marketplaces like this one**, so
nothing arrives on its own. To have it keep itself current, run `/plugin`, go to
the **Marketplaces** tab, select `sdd-express`, and choose **Enable auto-update**.
Claude Code then refreshes shortly after each session starts and tells you when
to reload.

Updates are gated on the plugin's `version`, so you only receive a release when
that field is bumped — pushing commits alone changes nothing for anyone already
installed.

---

## The flow

```
/sddx:new <feature>     discovery   Claude sizes the feature, then interviews you
                                    in short rounds of multiple-choice questions.
                         │          Answers and rejected options land in questions.md,
                         │          and the domain expert is distilled from what you said.
                         ▼
/sddx:spec                   spec   Draft → the panel critiques it in parallel →
                                    gaps come back to you as concrete questions →
                         │          spec.md, with numbered acceptance criteria.
                         ▼          ⛔ gate: you must approve it explicitly.

/sddx:build              planning   From here on it runs by itself. The spec becomes
                                    tasks grouped into waves of independent work.
                         │
                         ▼
                         building   Each wave runs in parallel, one fresh implementer
                                    per task in its own git worktree; each verifies
                         │          and commits, and the wave is merged and checked.
                         ▼
                       validation   Every acceptance criterion checked against real
                                    code, the app driven for the manual ones, and one
                         │          final review. What blocks is fixed in one batch.
                         ▼
                         draft PR   ⛔ you review it. Assumptions, open findings and
                                    anything needing a human are in the PR body.
                         │
                         ▼
/sddx:archive                done   Changelog, doc updates, and the whole paper trail
                                    moved to .sdd/archive/ for whoever comes next.
```

`/sddx:status` works at any point and tells you exactly where you are and what to
run next — written for someone who has been away for two weeks.

`/sddx:plan` and `/sddx:qa` still exist on their own, for when you want to see
the tasks before building or check a feature mid-flight; `/sddx:build` calls
both for you.

**Run each phase in a fresh session.** The ledger exists so a phase does not need
the previous phase's transcript — `/clear` between commands and the discovery
interview stops riding along through every panel dispatch that follows. Each
command tells you when it is safe, which is: always.

---

## Not every feature gets the full treatment

A workflow that costs the same for a documented integration as for a new
business rule gets abandoned, and an abandoned workflow finds no holes at all.
So `/sddx:new` **sizes the feature first** and the size governs everything after:

| Size | The feature is… | Interview | Panel | Rounds |
|---|---|---|---|---|
| `express` | a known shape with known answers — a documented integration, CRUD over an existing model, an obvious implementation | 1 round | 2 members | 1 |
| `standard` | ordinary product work in a domain the project already models | 2–3 rounds | 3 members | 1, plus 2 on trigger |
| `deep` | genuinely uncertain — a new business rule, a redesign, something regulated or irreversible | until it settles | up to 6 | 2 |

What moves a feature up is risk — money, personal data, an irreversible
migration, a user who is not yet sure what they want. Not the size of the diff,
and not how new the library is to you.

Claude says which class it picked and why, and you override it with
`/sddx:new <name> --deep` or `--express`. It can upgrade mid-flight when the
interview turns up a real unknown; it never downgrades.

```
/sddx:new supabase-login              → express: 1 round, QA + security, done before lunch
/sddx:new consultation-billing        → deep:    the rules are the feature
```

---

## The panel

Seven specialists, each a subagent with its own context window, its own
discipline and its own standards. They run **in parallel**, so a review round
costs the wall-clock time of its slowest member rather than the sum.

| Agent | Finds |
|---|---|
| `sdd-domain-expert` | Rules that do not match the real world; the vocabulary the domain actually uses; the unhappy paths practitioners hit daily. **Rewrites itself per project** — see below |
| `sddx:sdd-ux-designer` | The states nobody specced — empty, loading, stale, error, offline; the cost of each interaction; error text; accessibility |
| `sddx:sdd-systems-architect` | Boundaries, failure modes, consistency, migration and rollback, operability — and over-engineering, which it is told to call out |
| `sddx:sdd-code-designer` | Abstractions that should not exist; what already exists to reuse; where behaviour belongs; names that will outlive everyone |
| `sddx:sdd-qa-engineer` | Criteria that cannot be verified; coverage holes; and at build time, the defect the author could not see |
| `sddx:sdd-security-reviewer` | Authorization per operation, object-level access, tenant isolation, where sensitive data leaks into logs and errors |
| `sddx:sdd-tech-writer` | Ambiguity that will become a bug; and at archive time, the changelog and doc deltas |

**Seats are capped, and they are filled in order.** QA takes the first seat
always — a spec whose criteria cannot be checked fails at every later phase. The
second goes to whichever discipline carries this feature's largest risk, not
every discipline that technically applies. The domain expert takes the third
when the feature has business rules that could be wrong in a way code review
would not catch. Claude says who it convened *and who it left out*, so you can
add a seat back when you know something it does not.

Each member works to a **briefing pack** — `context.md`, written once by the main
thread with the stack, the configuration, the files that matter and the decisions
already settled — rather than exploring your repo itself. Six critics each
grepping for the same auth configuration is the same reading paid six times, and
it was by far the largest cost in this workflow.

They also work to a budget: 8 tool calls, at most three blocking findings, a
300-word review, and **one line** back to the orchestrator — verdict, counts,
path. Each agent file is a short checklist, a fixed output format and one
example of a real finding, not pages of persuasion. Finding nothing blocking is a
real outcome, and a cheap one.

**Round 2 is the exception, not the default.** It runs only when resolving round 1
changed an acceptance criterion, the scope boundary, or a decision the spec rests
on — and then only the members whose findings drove the change. Copy-edits and
added detail do not qualify.

**They critique; they never decide.** Panel members run in isolation and cannot
talk to you. Claude consolidates their findings, fixes what it can, and brings
the genuine choices back to you as a small set of concrete questions. You never
see raw panel output.

---

## Where the state lives

On disk, in your repo, in plain Markdown:

```
.sdd/
  ACTIVE                     the slug of the feature in progress
  features/<slug>/
    progress.md              phase, size, gates, and an append-only decision log
    questions.md             every question asked — resolved ones keep their rejected options
    spec.md                  the contract: behaviour, acceptance criteria, out of scope
    context.md               the briefing every subagent reads instead of your codebase
    tasks.md                 ordered tasks, dependencies, acceptance criteria — and their status
    verification/            per task, what the implementer actually ran for each criterion
    validation.md            the verdict per criterion — and the body of the PR
    reviews/                 every review, by persona and round, wave or final review
  archive/<slug>/            finished features, kept whole
```

This is the whole point. Context gets compacted and sessions end; the files do
not. Commit `.sdd/` and your team gets the reasoning behind the code, not just
the code — including the options that were considered and rejected, which is
usually the part nobody writes down.

Two hooks keep it honest:

- **SessionStart** puts the active feature's ledger header into context, so a
  fresh session knows where things stand before you type anything.
- **Stop** blocks the turn from ending if uncommitted code sits in the tree
  mid-build with no task claiming it.

---

## The gates

Each phase has a gate, and they are not decorative:

- `/sddx:spec` will not draft around an unanswered blocking question
- `/sddx:plan` refuses to run against a spec you have not approved
- `/sddx:build` will not mark a task done on code it did not verify, and will
  not change the contract without you
- `/sddx:qa` reports **UNVERIFIED** rather than rounding up to pass

You can always override a gate. Claude will say what the risk is, do what you
asked, and write the override into the decision log.

---

## Running the build

```bash
/sddx:build              # approved spec → draft PR, stopping only when the contract is at stake
/sddx:build T7           # that one task, then stop
/sddx:build through T5   # the waves up to T5, then stop, no final review
```

**Approving the spec is the last thing you have to do before reviewing a PR.**
`/sddx:build` plans if there is no plan yet, builds, validates, fixes and opens a
draft PR on a `sddx/<slug>` branch. It does not ask whether to commit, whether
the order is right, or whether to go on to the next task.

**Waves, in parallel.** The plan groups tasks into waves: tasks in a wave have no
dependency between them and touch no file in common. Each task in a wave goes to
a **fresh `sdd-implementer` subagent in its own git worktree**, which reads
`context.md` and that one task, builds it, runs the project's targeted checks —
never a dev server or browser — records what it ran in `verification/<ID>.md`,
commits, and reports back in a few lines. The orchestrator cherry-picks the
wave, runs the full check once, and starts the next wave. A merge conflict
means the plan misjudged disjointness: that task simply re-runs on top of the
merged code. Projects where a worktree cannot run the tests (the plan tries
once) run the waves serially instead.

This is what keeps a long run fast and affordable: the tenth task costs about
what the first did, and a plan with ten tasks in three waves takes three rounds
of implementation, not ten.

**Review happens once, at the end, and blocks only there.** Between waves only
the deterministic full check runs. A `deep` feature also gets a QA read of each
wave in the background, which never stops anything. When every task is done,
validation checks each acceptance criterion against the evidence, drives the
running app once for the criteria marked `(manual)`, and convenes the final
review: QA on the whole diff, security if any task touched auth, policies,
payments or upload, and the spec panel's other seats. Everything that blocks
goes back to the implementers **in one fix batch**, grouped by area and run in
parallel. A single re-check follows, never a second round.

**Small decisions do not stop the run.** When a task hits a question whose answer
changes no acceptance criterion, no scope boundary and nothing irreversible,
the orchestrator picks the option most consistent with the spec and the code,
logs it as an `[assumption]`, and carries on. Every assumption is listed in the
PR for you to accept or overturn.

It stops and asks only when:

- a decision would change the spec — an acceptance criterion, the scope, or
  something irreversible. That becomes an amendment you approve
- everything remaining depends on a task that stays blocked after two repairs
- the project's checks fail for a reason that is not this feature
- the tree holds uncommitted changes nobody can explain

Blocking findings still open after the fix batch do not stop it: the PR opens as
a draft with them listed first. **It never merges.** The PR is where you take
over; `/sddx:archive` closes the feature once it has merged.

---

## The domain expert builds itself

A generic domain expert produces generic findings, which are worthless. So the
one on the panel is not the generic one for long.

At the end of the discovery interview, `/sddx:new` **distils a domain expert from
what you just said** and writes it to `.claude/agents/sdd-domain-expert.md`.
From then on the panel convenes that one instead of the generic
`sddx:sdd-domain-expert` — nothing to register, nothing to configure, no second
interview.

It captures the things that are true about your business rather than about this
feature: the rules a newcomer gets wrong, the vocabulary the business uses
precisely, what practitioners actually do that the happy path ignores, the
regulation that applies.

**And it accumulates.** Every later `/sddx:new` enriches the same file with
whatever that interview taught, without rewriting what already works. After four
or five features it holds the domain knowledge of five interviews — which
reviews considerably better than anything you would write up front in one
sitting, because nobody knows all of it up front.

```
/sddx:new patient-timeline    → writes the expert: booking rules, no-show handling
/sddx:new bulk-export         → adds: LGPD retention, who may export identified data
/sddx:new shift-handover      → adds: who is accountable when cover staff act
```

You are shown the knowledge sections each time and asked what is wrong — a
distilled expert always gets one thing subtly wrong, and it is always there.

`express` features skip this step. They are the ones whose answers were already
known, so they have nothing durable to teach — and a padded persona is worse than
the generic one, because nobody re-reads it.

`/sddx:expert` is the manual door onto the same file: inspect what it knows,
correct it, build one up front, or add a second expert for a distinct domain
(`sdd-domain-expert-billing` alongside `sdd-domain-expert-clinical`).

---

## Customising it

**Tune the models.** Every agent defaults to `sonnet` — a critic reading a
two-page spec against a briefing pack does not need more. Set `model: inherit`
on the domain expert, architect or security reviewer to spend your session's
model on the judgement calls you care most about.

The phases want different models. `new`, `spec` and `plan` are judgement — run
them on your strongest model, because a weak spec is paid for with interest at
build. `build` only orchestrates, and its implementer's model is set in
`agents/sdd-implementer.md`: `haiku` works for mechanical tasks with a sharp
acceptance criterion, since the final review still reads everything it writes.

**Tune the budget.** The tool-call and finding limits live in each agent's
*Rules* section; the seat caps and the review during build live in the
protocol's size table. Raise them for a project where a missed finding costs more than a
long morning.

**Adjust the protocol.** It lives in `skills/sdd-protocol/`: `SKILL.md` is the
core every command loads — layout, sizing, gates, rules — and `artifacts.md` and
`panel.md` are references loaded only by the commands that need them. Commands
and agents defer to it, so that is where to make changes stick.

---

## Language

What you read is written in whatever language you speak to Claude in — the spec
for a Brazilian clinic comes out in Portuguese, and so do `questions.md`,
`progress.md` and the changelog.

What only agents read — `context.md`, the review files, the prompts between
them — is always English. Nobody reads it raw, and English carries the same
facts in fewer tokens. Code, identifiers and commit messages stay in English too.

---

## Requirements

Claude Code with plugin support. The hooks use `bash`, `git`, `sed` and `grep` —
no `jq`, no Python, nothing to install. They degrade silently outside a git repo
or a project with no `.sdd/` directory.

## Contributing

Issues and pull requests welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). The
most useful contributions are new domain-expert personas and sharper review
criteria for the existing ones.

## Licence

MIT — see [LICENSE](LICENSE).
