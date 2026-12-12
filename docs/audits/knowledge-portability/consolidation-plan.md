# Consolidation plan

Written as a proposal: the audit itself changed no existing document, memory note or configuration. The owner approved it on 2026-12-10 and its documentation actions and the memory notes' disposition were carried out by 2026-12-12 ([what was carried out](README.md#carried-out)); the tooling actions are parked. Revised on 2026-12-10 after an [independent review](README.md#independent-review). Part of the [knowledge portability audit](README.md); findings are in [gaps](knowledge-gaps.md) (KG) and [stale and conflicting](stale-and-conflicting-knowledge.md) (SC).

## Target architecture

**The repository is the authority, with the private notes repository as an accepted second source for what the owner keeps private. Everything an agent product stores on its own is a cache that may be deleted at any time.** The owner ruled on 2026-12-10 that every agent product runs on the owner's machine and can read the private notes, so private files need a pointer by name, not a public copy. A cloud agent or the CI review sees the repository alone; that is accepted. Three layers, all of which exist today:

| Layer | Files | Loaded | Holds |
|---|---|---|---|
| 1. Entry | `AGENTS.md` (`CLAUDE.md` stays a one-line import) | every session, by every agent product | Intent, limits that protect the owner and the repository, the commands, an index of where each kind of knowledge lives. Target: under 10 KB, short lines. |
| 2. Topic | `docs/development.md`, `docs/STATUS.md`, `docs/packages.md`, `docs/blueprint.md`, `docs/agent-map.md`, the process documents, `docs/guide/`, the current-rule files in `docs/reference/` | when the task touches the topic | Current rules, state and how-to. Each fact has one home; other places link. |
| 3. Record | verification files, specs and plans, the design answers, the performance archive, `docs/audits/` | on demand, by search | Dated evidence and history. Never the only home of a rule that is still in force. |

Rules for the layers:

1. `AGENTS.md` names every private file an agent needs by file name, marked "private", and says what to do when it is absent. It never points at one agent product's own instructions or memory.
2. A rule is written by role and intent. Product words (a slash command, a model name, a tool name) appear in one mapping table, so a second agent product is supported by adding a column, not by rewriting rules.
3. A decision that reverses an earlier one adds "superseded by" at the old place in the same commit.
4. A trial carries its end date and gets a verdict or is removed.

**Not proposed: a memory server, a vector index or any new tool.** No concrete need was found. The one measured cost of knowledge handling was a long session re-sending its own context, not search (KG-33); `rg` over Markdown answers the lookups this audit needed; and a store outside git would recreate the problem this audit describes: knowledge that one product can read and another cannot. Revisit only if a cold-start check (below) fails for lack of retrieval.

## Actions, file by file

Priority: **P0** unblocks agents that have only a clone and is documentation only; **P1** removes traps and preserves rationale; **P2** is tooling or housekeeping. Each action cites the findings it closes.

### Existing files

| ID | File | Change | Closes | Pri | Needs |
|---|---|---|---|---|---|
| CP-01 | `AGENTS.md` | (a) In "Intent and scope": link the scope split (`docs/blueprint.md` line 76) and add the departure rule, the like-for-like rule and the "survey the reference engines, advisers on doubt" expectation. (b) Replace the pointers to personal and global instructions in lines 43 and 78 with a working-agreement block of about twenty lines: autonomy (routine work, ask-only list, never list, with the trial's review date), code style, default loop. It stays in `AGENTS.md` because that is the only file every product loads. (c) Add a command block (tests, checks, benchmark, export) and a "where does X live" index, including the design knowledge audit in `docs/design-evals/baseline-00/`. (d) Move situational blocks to their owners and link: performance gating (lines 22, 51, 58) to `docs/reference/performance.md`; Zero Hour data tools (71, 72) to the agent map; the package process (28 to 35) shortened to five lines. (e) Line 7 stays: owner waits remain in the private session notes (user, 2026-12-10). (f) Lines 28 to 35 and 44 state rules by role; product names move to the mapping table (CP-02). (g) One sentence: a resource outside the repository is used when present, otherwise the agent says "not verified from a clone" and continues. | KG-02, KG-23, KG-34, KG-36, KG-37, SC-40 | P0 | none |
| CP-02 | `docs/development.md` | One mapping table from role to product ("builder", "branch reviewer", "choice list", "background wait" per agent product) and the sentence that plugin text never overrides tracked rules. A separate working-agreement file was proposed first and dropped after the independent review: the rules belong in `AGENTS.md` (CP-01 b). | KG-02, SC-38, SC-39 | P0 | none |
| CP-03 | none | Not adopted (user, 2026-12-10): "Waits for the owner" stays in the private session notes. What remains is in CP-04. | KG-01 | n/a | n/a |
| CP-04 | `docs/kickoff.md`, `docs/wrapup.md` | Say in each step what an agent does when the private notes are absent, not only in kickoff step 1. Remove the lane table step (user, 2026-12-10). Add the knowledge step from "Keeping it current" below. Fix the wrap-up command description (SC-21). Align `docs/wrapup.md` line 7 and `docs/kickoff.md` line 7 with the merge policy. "If present" on every home-directory path. The subagent step by role. | KG-01, KG-35, KG-37, SC-02, SC-21, SC-38 | P0 | none |
| CP-05 | `AGENTS.md` step 3, `docs/agent-map.md` | The reviewer recipes stay private (user, 2026-12-10). Name them where the gate is required: `agy-handoff.md` and `codex-handoff.md` (private), plus one tracked sentence that an empty or short answer is a failed review and that an agent without the recipe skips the step and says so. | KG-03 | P0 | none |
| CP-06 | none | The reference-project table and its licence verdicts stay private, and no "never port" line is added (user, 2026-12-10). `AGENTS.md` line 70 already names `projects.md` (private). The caveat about the non-upstream checkout (KG-32) belongs in that private table. | KG-04, KG-32 | n/a | n/a |
| CP-09 | `docs/development.md` | New subsections: "Cloud lab" (lifecycle rules, the one-core import pin with its numbers, not a benchmark host); what a skipped or cancelled CI run means for an agent waiting on it; source availability line for releases; the image convention (lossless WebP). Fix lines 14, 64, 112 and the conformance count at line 131. | KG-06, KG-13, KG-20, SC-17 | P1 | none |
| CP-11 | `docs/night-run.md` | Line 23 defers to the merge policy. Line 34 keeps the display awake when a rendered step is queued. Token alarm: about 250M as the default, a handoff may set another number (user, 2026-12-10); the same in `AGENTS.md` step 6. A marked harness-specific block: literal command forms, scripts written by one agent and run by another, the worktree-switch trap, direct engine call for captures, bounded waits in subagents. Three lines of cost evidence under the review and research rules. Model names by role. `docs/milestone-prompt.md` lines 32 and 39 aligned with the merge policy. | KG-08, KG-33, SC-02, SC-03, SC-04, SC-38 | P1 | none |
| CP-12 | `docs/agent-map.md` | Sound entry: a pointer to the licence reasons in `docs/packages.md` line 128, never upload pack files as a CI artifact, the accepted extraction risk. Research entry: the workflow needs the private base, and what an agent without it does. Performance entry, line 23: the Deck is in use. Line 27: point at the experiments ledger. Lines 15 and 19: "if present". Zero Hour data tools moved in from `AGENTS.md`. | KG-11, KG-12, KG-37, SC-15, SC-42 | P0 | CP-07 for line 27 |
| CP-14 | `docs/reference/performance.md`, `performance-archive.md` | "When a rendered row is invalid" checklist; "How to investigate" (profile first, the low-end device is a proxy, own code first, High and Low judged separately); the caveat on uncapped Mac rows; one History row for web load time; the frame-goal runbook beside the device setup, with the host alias at line 225 replaced; the host-load rule (user, 2026-12-10): never skip or dismiss a run by load alone, run a back-to-back pair, defer only when the pair's own A/A check fails; `docs/development.md` line 195 and `docs/wrapup.md` line 5 aligned to it. | KG-05, KG-14, KG-15, KG-17, KG-21, SC-23, SC-45 | P1 | none |
| CP-15 | `docs/guide/05-presentation.md`, `11-multiplayer.md`, `12-performance-and-platforms.md`, `13-testing-and-tooling.md`, `09-ai.md` | Chapter 5: the "as built" list at line 164. Chapter 11: the protocol number at line 103; one conformance count after running the suite. Chapter 12: profiling templates, rename "Proposed, not built", lines 137 and 145. Chapter 13: release builds hide script errors and `assert`; no byte goldens for drawing; filtered runs skip the pump check; the dirty-stamp and scratch-project traps; capture image tag and traps. Chapter 9: how to evaluate a bot change. | KG-07, KG-18, KG-19, KG-22, SC-02, SC-18, SC-42, SC-43 | P1 | suite run for the count |
| CP-16 | `docs/blueprint.md`, `docs/packages.md`, `docs/art-direction/ART_DIRECTION.md`, `docs/STATUS.md` | Blueprint: bot goal and the "orders a human can give" rule; equal income as a principle; platform paragraph (browser first, no 30 fps cap, desktop may render differently if simulation and replay are identical); art stays, with its date and reason. Art bible: the readability bar by display size, game-wide (user, 2026-12-10); mark colours from the rounds; lines 113 and 125. Packages: the Heavy Tank result; the sync package for picks; the keyed generator on the Cheaper step row marked as an input to that package only (user, 2026-12-10). The reference-sweep inputs stay private; the rows keep citing the sweep by name. Blueprint line 744: five play styles (user, 2026-12-10); line 760: "direction of 2026-11-09, re-decided at M9 planning" (user, 2026-12-10). STATUS F47: why the original missed and the ruling to wait. | KG-25, KG-26, KG-27, KG-29, KG-31, SC-06, SC-07, SC-10, SC-43, SC-44 | P1 | none |
| CP-18 | `docs/reference/design-answers-2026-11-08.md` | A topic index at the top (topic, heading link, date, superseded or current). "Superseded by" notes at lines 58, 161, 302, 436, 1111 and at the minimap marker entry. Record the worker-speed check. A pointer at line 1071 to the Cheaper step row. No split or rename now (user, 2026-12-10). | KG-27, SC-06, SC-09, SC-11, SC-12, SC-13, SC-20, SC-44 | P1 | none |
| CP-20 | One-line corrections | `docs/reference/determinism-rules.md` line 14; `zh-mechanics-prep.md` line 177, `zh-mechanics-systems.md` lines 111 and 141 (corrected-see notes); `netplay-reference-review.md` line 139; status labels in `m4-verification.md`, `zero-hour-verification.md` line 49; `data-layout-decision.md` to "approved as the standing direction (user, 2026-12-10)", with guide chapter 12 line 194; `docs/questions/README.md`: two rows to "partly answered"; `docs/packages.md` "Now" block; `docs/questions/next-economy-late-income.md` line 41 caveat. | SC-01, SC-05, SC-08, SC-14, SC-16, SC-17, KG-32 | P0 | none |

### New permanent files

Each is proposed only because its content has no existing home and at least one tracked rule already depends on it.

| ID | File | Content | Why a new file | How agents find it | Closes | Pri | Needs |
|---|---|---|---|---|---|---|---|
| CP-07 | `docs/reference/experiments.md` | A ledger: experiments tried and rejected or parked (avoidance prototypes, native simulation, parallel movement, horde, hosts rejected for benchmarks), ideas decided against after the engine reviews, process trials with end date and verdict. One row each: what, result, the condition under which it failed, revision, where the evidence is. Plus `docs/reference/unit-avoidance-spike.md` restored into the tree with paths cleaned; the tags stay local (user, 2026-12-10). | No list of "do not try again, and why" exists; the evidence for five spikes is on tags a clone does not get. | Agent map entries for performance and unit avoidance; `AGENTS.md` index. | KG-09, KG-16, KG-28, KG-35 | P1 | none |
| CP-17 | `docs/superpowers/README.md` | Ten lines: specs and plans of merged packages are history; unchecked boxes there are not open work; which specs still hold live rules until those move (fog, movement core); where rejected alternatives are recorded. The fog rules themselves move to the guide. | 140 files with no index and 2,218 open-looking boxes. | Directory README; `AGENTS.md` index. | KG-30, SC-19 | P1 | none |

### Tooling (not documentation; each needs the owner's go as technical work)

| ID | Change | Closes | Pri |
|---|---|---|---|
| CP-08 | Track the frame-goal runner under `tools/` with label and revisions as parameters. | KG-05 | P2 |
| CP-10 | Track a Dockerfile for the capture image. | KG-07 | P2 |
| CP-13 | The War Room and playtest sync already outlined with the owner, as its own package row. | KG-10 | P2 |
| CP-19 | Push the parity-harness branch to a private remote or refresh its bundle; check the one unverified replay defect and file it if real. | SC-34, SC-37 | P2 |

## What stays outside the repository

As listed in [gaps, section E](knowledge-gaps.md#e-intentionally-outside-the-repository): accounts, credits, quotas, host names and addresses, licensed audio and licence texts, legal and IP strategy, the side-track brainstorm, raw working files, personal communication preferences, and raw research not cited by a decision. Recommended home for the machine and account facts now spread over ten memory notes: one page in the private notes repository, so they survive a change of agent product.

## Memory notes: disposition

No note is deleted until the action it depends on has landed and been reviewed. "Retire" means delete the note and its index line.

| Disposition | Notes | Condition |
|---|---|---|
| **Move the substance, then retire** | `architecture-exploration-goal`, `defaults-from-zero-hour`, `reference-standard-over-feel`, `reference-departures-go-to-owner`, `refinement-keeps-original-goals` → CP-01. `bot-goal-great-bots`, `art-not-negotiable`, `playtesters-are-friends` → CP-16. `deck-is-a-low-end-proxy`, `profile-before-benchmarks`, `own-measurements-over-engine-surveys`, `load-average-not-a-verdict` and the older host-load note (file name withheld, it names a leisure application) → CP-14. `second-family-reviewers`, `codex-worker` → the private recipe files (CP-05). `reference-sweep-2026-11-25` → the private reference-project table (CP-06). `licensed-audio-in-new-worktrees` → CP-12. `workflow-agents-block-on-waits` → CP-11. The cloud-machine note (technical half; its credit half is in the last row, so the rows name 51 notes in all) and `lossless-webp-over-png` → CP-09. `autonomy-policy` → CP-01. | After the target action is merged. |
| **Retire as stale** | `playtest-card-never-blocks`, `ab-pages-in-firefox`, `retro-2026-11-22-experiments`. | Now, after approval. |
| **Retire as redundant with tracked files** | `many-easy-questions`, `night-review-strategy`, `night-unblock-agent`, `retro-2026-12-07`, `small-shippable-packages`, `tech-docs-style`, `ui-ux-quality-first`, `task-status-table`, `unit-avoidance-wanted`, `unattended-runs`, `in-game-ab-lab`, `zh-runs-silent-headless`, `handoff-sessions-between-tasks`, `owner-attention-routing`, `remote-pgrep-self-match`, `review-docs-with-code-claims`, `red-ci-on-branches-ok`, `check-private-notes-before-gap-claims`. | After a reviewer confirms, note by note, that the tracked wording covers the note (this audit matched by keyword, see coverage limit 3). |
| **Move to one private page, then retire** | Ten notes on hosting accounts and credits, paid-tier and model-cost preferences, access to the test devices, one VM service's behaviour, and installing local tools. Names withheld: they are account and host facts. | Owner's choice; they may also simply stay as memory. |

After this, the memory directory holds nothing an agent needs to do project work. That is the test.

## Dependencies and order

1. **Independent review:** done once on 2026-12-10; its corrections are applied.
2. **Owner decisions** Q1 to Q13: answered on 2026-12-10 (table below).
3. **P0 documentation**, one branch, one review: CP-02 and CP-05, then CP-01, CP-04, CP-12, CP-20 (pointers and corrections). No new file in this step. The autonomy text is copied in now with its review date; it does not wait for the trial's end. Move before delete: a rule leaves `AGENTS.md` only in the commit that adds it to its new home.
4. **Cold-start check** (below) on that branch. Its failures are the P1 list's priorities.
5. **P1 documentation**: CP-07, CP-09, CP-11, CP-14 to CP-18.
6. **Retire memory notes** per the table; shorten the next handoffs to state and run-specific rules, now that the standing recipes have homes.
7. **P2 tooling**, each as its own small package when the owner starts it.

The diff in steps 3 and 5 is documentation only, but it states code facts, so it takes the fresh review that `AGENTS.md` already requires for such documents, and `sh tools/check_public.sh`.

## Owner decisions

Answered by the owner in a selector round on 2026-12-10. "As recommended" means the audit's recommendation was picked.

| ID | Question | Answer (user, 2026-12-10) |
|---|---|---|
| Q1 | The exploration goal ("over-engineering is acceptable when it teaches something") against "do not scaffold future systems": which rule wins where? | Scoped, as recommended: exploration is allowed in named spikes and in the relay and netplay area; package work keeps "do not scaffold". |
| Q2 | Bot play styles: three, five, or four with raider cut? | Five, as recommended: aggressive, economic, defensive, raider, adaptive (the 2026-11-29 approval). The other two places are superseded. |
| Q3 | Is the separate lobby service still the direction, now that the live room runs in the relay? | Re-decide at M9 planning, as recommended; the blueprint line is marked as the direction of 2026-11-09. |
| Q4 | May the reviewer recipes, the licence table, the reference-sweep inputs and the research method become public documents? | **No, against the recommendation.** They stay private: the other agent products run on the owner's machine and can read the private notes. A follow-up offer of one public "never port from" line was also declined. |
| Q5 | May "Waits for the owner" live in the public `STATUS.md`? | Not asked: it follows Q4 and stays in the private session notes. The owner can reverse this. |
| Q6 | Verdicts for lapsed trials. | Lane table: dropped, as recommended. Autonomy policy: copied into `AGENTS.md` now with its review date, as recommended; verdict about 2026-12-14. |
| Q7 | Benchmark on a busy host: load threshold, or run and settle with a pair? | The pair decides, as recommended: never skip or dismiss by load alone; defer only when the pair's own A/A check fails. Correction after the review of the first documentation step: no per-run A/A check exists and no pair runs on a clean `main`; applied as "run it, say the host was busy, settle a doubtful row with a `PERF_REF` pair, rerun an INCONCLUSIVE pair". |
| Q8 | Default night token alarm. | About 250M as the default; a handoff may set another number. |
| Q9 | Status of the data-layout decision, "proposed, not approved" since 2026-11-11. | Approved as the standing direction. |
| Q10 | Rename or split the design answers file? | Index and superseded notes first, as recommended; no split now. |
| Q11 | Publish the spike evidence on local-only tags? | Restore the one avoidance note with paths cleaned; the tags stay local; a ledger carries the conclusions. |
| Q12 | Is the readability bar a rule for all marks or only for the minimap package? | Game-wide, as recommended. |
| Q13 | Keyed randomness: dropped on 2026-11-16, an input on the Cheaper step row on 2026-11-27. Which stands? | The later line stands as an input to that package only, as recommended; no general reopening. |

Consequence of Q4 and Q5: two proposed public files are dropped (CP-05 and CP-06 become pointers), CP-03 is dropped, and the plan adds two tracked files, not four: the experiments ledger (CP-07) and the index for specs and plans (CP-17). The findings KG-01, KG-03, KG-04, KG-11 and KG-29 are closed by decision: the knowledge stays in the private notes repository, which every agent on the owner's machine can read.

## Keeping it current

Four habits, no tooling:

1. **One rule in `AGENTS.md`:** "What should outlive this session goes into a tracked file in the same branch. An agent's own memory may hold only machine and account facts and pointers to tracked files."
2. **One wrap-up step:** list the memory notes created or changed since the last wrap-up (by file date; for a product without a memory directory, ask "what did this session learn that is in no file?"). Each one is moved to its tracked home, moved to the private page, or deleted. A note older than one wrap-up is a defect.
3. **Trials and supersessions:** a trial is entered in the experiments ledger with its end date; the wrap-up age check that already exists lists the overdue ones. A reversal adds "superseded by" at the old place in the same commit.
4. **Cold-start check, at each milestone or when a new agent product is added:** a fresh agent of a different product, on the owner's machine with the repository and the private notes but without any product's memory or global instructions, answers about ten questions and cites the file for each. Suggested set: What waits for the owner? May I push to `main`, and when? How do I run the second gate review, and how do I know it failed? May I port code from engine X? Which experiments on unit avoidance were rejected, and why? Is a benchmark row from a busy host valid? What do I do with licensed audio in a new worktree? Is the simulation worker on by default? Which bot play styles exist? What does "inspired by Zero Hour" mean for the HUD? Every wrong or unanswerable question is a gap to fix. This check is also the acceptance test for this plan.
