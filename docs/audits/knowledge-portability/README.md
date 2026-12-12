# Knowledge portability audit

Audit date 2026-12-10, repository at `f341fc5a` (branch `knowledge-portability`). Question: could an agent of any product, given only a clone of this repository, do Wargrid work correctly? And what project knowledge exists only in one agent product's memory, in private files or in old conversations?

This is an audit and a plan. It changed nothing: no existing document, memory note, configuration or code. The files in this directory are its only output and are not committed.

| File | Content |
|---|---|
| [source-inventory.md](source-inventory.md) | Every knowledge location, its size, how far it was inspected, whether another agent can read it. |
| [knowledge-gaps.md](knowledge-gaps.md) | 37 findings (KG): knowledge missing from the repository or recorded where an agent would not look, with the substance written out. |
| [stale-and-conflicting-knowledge.md](stale-and-conflicting-knowledge.md) | 45 findings (SC): outdated, contradictory or hardened statements, and what was checked and found fine. |
| [consolidation-plan.md](consolidation-plan.md) | File-by-file proposal, two new files, memory disposition, 13 owner decisions with their answers, how to keep it current. |

## Assessment

**Design and state knowledge transfers well. The operating contract does not.**

What the game is, what was decided and what is built can be learned from the repository: the blueprint, the package rows, the status file, the design answers and the guide cover it, and most owner decisions found in a month of conversations are recorded there with their dates. Agent memory turned out to be a thin layer: 51 notes, 75 KB, of which about 18 repeat tracked rules, 3 are wrong today, 10 are machine and account facts, and about 20 hold something the repository lacks.

The gap is in how to work here. `AGENTS.md` delegates to files a clone does not contain: the autonomy limits and code style (a personal global file), what waits for the owner (private session notes), how to run a mandatory gate review (a private recipe), which reference projects may be ported from (a private table). An agent of another product can read what the game should be and cannot tell what it is allowed to do, what is open, or how to pass the gate.

## Most significant findings

1. **`AGENTS.md` points outside the repository for rules it makes binding** (KG-01 to KG-04). Autonomy limits, the open owner items, the second-family reviewer recipe and the reference-project licence table are all elsewhere. Two of these were created precisely for agents without memory and then stored where such agents cannot read them.
2. **Mandatory gate steps cannot be run from a clone** (KG-03, KG-05, KG-07). The reviewer recipe has a trap that returns an empty review with a success status. The low-end device rerun and the capture image exist only as private scripts and a hand-built image.
3. **Evidence for five rejected experiments is on tags a clone does not get** (KG-09). Eleven `archive/*` tags are local-only, and the agent map sends readers to a file on one of them. No list of "tried and rejected, and under which condition" exists.
4. **Operational recipes are re-typed into every handoff** (KG-06, KG-08). Handoffs have grown to 24 to 33 KB because the standing rules for unattended runs, the cloud machine and captures have no tracked home. One recipe carries a hard-won number: unpinned engine imports on the cloud machine crashed 6 of 9 times, pinned ones passed 16 of 16.
5. **A handful of tracked statements are wrong today and sit where agents look first** (SC-01 to SC-07): the determinism rules call the simulation worker "off by default"; the night-run document forbids a merge the project policy allows; a refuted claim about Zero Hour shells survives in two reference notes; the art bible prescribes mark colours a later round replaced; bot play styles are three or five, with one of the five reported cut, depending on the file.
6. **Memory contains contradictions and lapsed trials** (SC-22 to SC-33): two notes give opposite rules for benchmarking on a busy host; one tells agents to prioritise work finished in November; a one-week trial from 2026-11-22 has no verdict and became standing practice although one half missed its own keep criterion.
7. **Design principles the owner states repeatedly are not written as principles** (KG-23 to KG-26): gameplay follows Zero Hour while UI and keys deliberately do not; bots may differ from humans only through orders a human can give; marks must read on a desk monitor and a laptop, and the low-end device is a performance proxy, not a display target; exploration is itself a goal, which collides with "do not scaffold future systems".
8. **Process documents are written in one product's vocabulary** (SC-38 to SC-40). Slash commands, model names and tool names stand where roles and intents should; plugins inject instructions no tracked file shows, one of which contradicts the owner's own default loop.

Three claims made by the research passes did not survive this audit's own re-check ([section E](stale-and-conflicting-knowledge.md#e-checked-and-not-a-problem)).

## Independent review

On 2026-12-10 a reviewer from a second model family (Gemini, through `agy`, read-only, with only the repository checkout) checked the first version of these files against the tracked files. Outcome, after this audit verified each of its findings in the tree:

- **Of the 20 SC findings marked "Re-checked", 15 held and 5 needed correction:** SC-16 wrongly called the relay-scaling proposal built; SC-14 overstated (two of five question files are partly settled, three are open); SC-11 called a recorded pick unrecorded; SC-05 listed a line that was already corrected and missed one that was not; SC-03 cited a file that names no number. `AGENTS.md` line numbers in SC-40 and CP-01 were wrong.
- **Eleven KG findings were narrowed** (KG-10, 12, 14, 20, 22, 23, 25, 26, 27, 28, 30): the knowledge is tracked, usually in the decision log or a package row, and the remaining gap is that the entry points do not link to it. The pattern matches coverage limit 3: this audit read 12 % of the decision log.
- **New from the review:** four stale statements (SC-42 to SC-45), one gap (KG-37), two owner questions (Q12, Q13), sibling lines for SC-02, and one proposed file dropped from the plan.
- **The review was itself checked.** Several of its quotations do not match the audit text, and its list of unverifiable claims cites numbers that appear nowhere in these files. Only findings confirmed in the tree were applied.

The corrected files have not had a second review.

## Owner decisions

The owner answered Q1 to Q13 on 2026-12-10 ([table](consolidation-plan.md#owner-decisions)). Eleven follow the audit's recommendation. One does not, and it changes the frame of finding 1: the reviewer recipes, the reference-project licence table, the research inputs and the open owner items **stay private**, because every agent product runs on the owner's machine and can read the private notes repository. The repository therefore needs pointers by file name, not public copies, and the plan shrinks to two new tracked files. The clone-only case (a cloud agent, the CI review) remains uncovered by decision.

## Risks

- **Coverage is wide and shallow in places.** Conversations were reduced to the owner's typed text; about 130 of 208 handoffs, most private research bodies, 88 % of the design answers file, all Codex and `agy` conversation logs and 40 GB of scratch directories were not read. Nothing was run. Details in the [inventory](source-inventory.md#7-coverage-limits-a-reviewer-should-know).
- **"Not in the repository" is a keyword result.** Before a memory note is retired as redundant, its tracked counterpart needs a wording comparison.
- **Some gaps are private on purpose.** Publishing the reviewer recipes, the licence table or the research inputs is the owner's call (Q4). The audit files themselves were written to pass `tools/check_public.sh` and hold no account, quota, host or personal detail.
- **Moving rules can lose them.** The plan's order is move first, delete second, with a review between.
- **Licence statements here are an agent's reading**, not legal advice.

## Carried out

Added 2026-12-12; the sections above and the other four files describe the state on 2026-12-10 and are kept as written.

- **Documentation, first step** (`8f9c234f`, 2026-12-10): the working agreement in `AGENTS.md`, pointers by name to the private recipes, the one-line corrections.
- **Cold-start check** (2026-12-10, on `8f9c234f`): an agent of another product with the repository and the private notes, no memory, ten questions: ten right; the Steam Deck rerun took eight files.
- **Documentation, second step** (`67dc7e5f`, 2026-12-10): the Steam Deck runbook, the experiments ledger, the restored avoidance note, guide traps, the design answers' topic index.
- **Memory notes** (`e6fce802`, 2026-12-12): all 51 retired after their substance had a home; seven notes' rules went into tracked files, device and account facts into one private page, three working preferences into the owner's personal instructions ([design answers](../../reference/design-answers-2026-11-08.md#knowledge-audit-decisions-user-2026-12-10)).
- **Cold-start check repeated** (2026-12-12, on `e6fce802`, memory empty): ten right; the Steam Deck rerun took two files.
- **Reviews:** one fresh review per step, and a second reviewer of another model family over the second step and the memory step (2026-12-12, twelve findings, checked against the source and applied).
- **Not done:** the tooling actions (CP-08, CP-10) and the unverified replay defect of CP-19 are parked (user, 2026-12-12); the parity-harness bundle of CP-19 was checked and is current. The clone-only case stays uncovered by the owner's decision.

## Next steps

1. Optional: a second review of the corrected files (the first found a 25 % correction rate among re-checked findings).
2. The P0 documentation branch: the `AGENTS.md` working-agreement block, pointers by name to the private recipes, and the one-line corrections, with one fresh review. The owner starts it.
3. A cold-start check on that branch: a fresh agent of another product, with the repository and the private notes but no memory, answers ten questions; its misses set the order of the rest.
4. The P1 documentation, including the experiments ledger and the restored avoidance note.
5. Retire memory notes only after their substance has landed and been reviewed.
