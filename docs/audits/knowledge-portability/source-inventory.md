# Source inventory

Every place that holds Wargrid knowledge, as found on 2026-12-10 from the repository at `f341fc5a` (branch `knowledge-portability`, clean tree). Sizes are measured unless marked "about". Part of the [knowledge portability audit](README.md).

**Inspection levels.** *Full*: every file read. *Digest*: reduced by a script to the owner's typed text and selector answers, then read. *Classified*: file heads and headings read, bodies sampled. *Sampled*: selected files or keyword hits only. *Listed*: names and sizes only. *Not opened*: deliberately or for lack of time.

**Portability.** *Portable*: plain files in this repository; any agent with a clone has them. *Owner-only*: plain files outside the repository; an agent on the owner's machine can read them, a cloud agent or reviewer cannot. *Harness*: loaded or readable only by one agent product.

## 1. This repository (portable)

| Location | Type | Size | Inspected | Relevance |
|---|---|---|---|---|
| `AGENTS.md`, `CLAUDE.md` (one line, `@AGENTS.md`) | agent entry point | 21 KB, 78 lines | Full | The only file every harness loads. About 8 to 9 KB applies to every task, about 12 KB is situational. |
| `docs/development.md`, `docs/STATUS.md`, `docs/packages.md`, `docs/blueprint.md`, `docs/agent-map.md` | setup, state, scope, design, area map | 41, 141, 177, 129, 6 KB | Classified (searched for every finding; not read end to end) | Authoritative per `AGENTS.md`. |
| `docs/kickoff.md`, `docs/wrapup.md`, `docs/night-run.md`, `docs/milestone-prompt.md`, `docs/roadmap-wording.md` | process | small | Full | Process contract; depends on files outside the repository (see [gaps](knowledge-gaps.md#a-the-operating-contract-lives-partly-outside-the-repository)). |
| `docs/guide/` | codebase guide, 13 chapters and a README | 770 KB | Classified; 25 code claims spot-checked (22 confirmed) | Best onboarding source; footers cite branch revisions. |
| `docs/reference/` | evidence, decisions, verification, research | 119 files, about 4.1 MB | Classified; `design-answers-2026-11-08.md` (387 KB) about 12 % read; verification files classified only | Decision log and evidence. |
| `docs/questions/` | open and answered design questions | 31 files | Classified; README status column checked | Status column is stale (SC-14). |
| `docs/superpowers/specs/`, `docs/superpowers/plans/` | package designs and execution plans | 64 and 76 files, about 3.9 MB | Classified; rejected alternatives sampled | Holds rejected alternatives found nowhere else; no index file. |
| `docs/art-direction/`, `docs/images/` (notes files) | art bible, round notes | not measured | Sampled | Art bible conflicts with a later round (SC-07). |
| `docs/design-evals/` | design-director baselines; includes `baseline-00/knowledge-audit.md` (24 KB, 2026-12-07) | small | Head read | A prior audit of product-design knowledge; not linked from any index. |
| `.claude/agents/` (2), `.claude/commands/` (5), `.claude/workflows/rts-research.js`, `.claude/settings.json` | Claude Code project harness | small | Full | Tracked, but in a Claude-only format. |
| `warroom/rounds/*.yaml` | owner decision rounds | 34 files | 1 read, 33 listed | Picks themselves are not tracked (KG-10). |
| `tools/check_public.sh` | public-repository check | small | Full | Defines what may be written into tracked files. |
| Git history | 31 remote branches, 244 remote tags, 18 local `archive/*` tags | n/a | Tag lists compared with the remote | 11 `archive/*` tags are local-only (KG-09). |
| Branch-only documents on unmerged worktree branches (8 worktrees) | docs not on this branch | n/a | Not diffed | Unknown amount of branch-only knowledge. |

## 2. Private notes repository (owner-only)

`~/projects/wargrid-private/`, a separate git repository (377 commits). `AGENTS.md` makes it the home of session notes and handoffs.

| Location | Type | Size | Inspected | Relevance |
|---|---|---|---|---|
| `docs/session-notes.md`, `session-notes-archive.md` | resumable working notes, "Pending user action", Deferred | not measured | Read for structure and open items | The only record of what waits for the owner (KG-01). |
| `docs/*-prompt.txt`, one-page notes, night handoffs | handoffs | 208 files | About 42 full, 8 partly, 25 keyword-sampled, about 130 not read | Operational recipes repeated per run (KG-03 to KG-08). |
| `docs/projects.md` | reference-engine lookup table with licences | small | First 60 lines | `AGENTS.md` line 70 sends agents here (KG-04). |
| `docs/agy-handoff.md`, `docs/codex-handoff.md`, `review-bench/` | second-family reviewer recipes and benchmark | small | Codex handoff full, agy handoff partly, bench README read | Required by a gate step in `AGENTS.md` (KG-03). |
| `docs/research/` | engine reviews, reference sweep, perf investigations, RTS research base | 272 Markdown files, 5.2 MB | About 30 read substantially, about 90 heads only, the rest not opened (raw research, workshop sheets) | Design inputs for packages not yet built (KG-11, KG-28, KG-29). |
| `docs/retro-*.md`, morning summaries | retrospectives, night results | small | Two retros read; morning summaries not opened | Rationale for current process rules. |
| `audio/` | licensed sound packs | binary | Not opened | Must never enter the public repository (KG-12). |
| `public-denylist.txt` | seven words the public check refuses | tiny | Not opened (by design) | Checked by `tools/check_public.sh`. |
| `backups/` | git bundles, including one for the parity-harness branch | small | Listed | Possibly stale (SC-34). |

## 3. Claude Code (harness)

| Location | Type | Size | Inspected | Relevance |
|---|---|---|---|---|
| `~/.claude/projects/<wargrid project dir>/memory/` | auto-memory: `MEMORY.md` index and 51 notes | 52 files, 75 KB | Full, every note | The index is complete: every note is indexed, no dead entries. Per-note findings in [gaps](knowledge-gaps.md) and [stale](stale-and-conflicting-knowledge.md#b-agent-memory). |
| Memory directories of the other 65 Wargrid project directories (worktrees, the private repository) | auto-memory | 0 files (three directories exist and are empty) | Listed | No historical worktree holds memory; all notes are in the main directory. |
| Subagent memory | n/a | none found | Searched | Subagents keep no persistent memory here. |
| Session transcripts, 66 project directories | JSONL transcripts | 348 sessions with owner text, 2026-11-10 to 2026-12-10; main directory 257 files, 2.4 GB | Digest (2.5 M characters of owner text and selector answers, read in eight date ranges) | Source of decisions that never reached a file. |
| `~/.claude/history.jsonl` | typed prompt history | 1.7 MB | Digest of 1,142 prompts from 2026-11-03 to 2026-11-09 | Only source for the first week: transcripts before 2026-11-10 no longer exist. |
| Subagent transcripts, `tool-results/`, `workflows/` inside session directories | agent work | several GB | Not opened | Research output that was summarised into sessions; raw form unread. |
| `~/.claude/CLAUDE.md` (a link to a global agent file shared with Codex) | global instructions | 8 KB | Full | Holds the Autonomy policy, code style, default loop (KG-02). |
| `~/.claude/rules/model-routing.md`, `macs.md` | Claude-only rules | small | Full | Model routing is cited by `AGENTS.md` line 43 but reaches only Claude Code. |
| `~/.claude/settings.json` | permission policy, plugins | 6 KB | Full (no secrets) | Guard rails that exist only as harness policy (KG-02). |
| Plugins: ponytail, superpowers, review toolkit | always-on injected behaviour | n/a | Hook text read | Changes agent behaviour invisibly from the repository (SC-39). |
| `~/.claude/plans/` (5 files), `~/.claude/haiku-trial.md`, user skills (`catchup`, `grilling`) | plans, a trial note, skills | small | Heads read | Three finished Wargrid plans and one trial result orphaned outside any repository. |

## 4. Codex (harness)

| Location | Type | Size | Inspected | Relevance |
|---|---|---|---|---|
| `~/.codex/AGENTS.md` | global instructions | same file as Claude's global file | Full | Codex receives the global policy but not the Claude-only rules, memory, commands, agents or workflow. |
| `~/.codex/memories_1.sqlite`, `goals_1.sqlite` | memory and goal stores | 45 and 32 KB | Schema and row counts | Every table is empty: Codex holds no Wargrid memory. |
| `~/.codex/history.jsonl` | prompt history | 31 prompts about Wargrid | Prompt openings read | Nothing found that is not in the repository or private notes. |
| `~/.codex/state_5.sqlite`, `sessions/`, `thread_history_1.sqlite` | thread index and rollouts | about 125 threads in Wargrid directories | Counts only; rollouts not read | Reviews and research Codex wrote; results were returned to Claude sessions, raw form unread. |
| `~/.codex/config.toml`, `rules/default.rules` | config, exec policy | small | Full minus secrets | Five allow rules date from milestone M1 and are stale. |

## 5. Antigravity `agy` (harness)

| Location | Type | Size | Inspected | Relevance |
|---|---|---|---|---|
| `~/.gemini/antigravity-cli/brain/`, `conversations/` | reports and conversations | not measured per project | File names only; three Wargrid reports identified, not read | Gate-review output; findings were recorded in verification files. |
| Gemini settings | model and trusted folders | tiny | Full | No global instruction file exists for this harness: it sees only the repository. |

## 6. Other locations outside the repository (owner-only)

| Location | Type | Size | Inspected | Relevance |
|---|---|---|---|---|
| `~/projects/wargrid-*-work/` (12 directories) | untracked scratch: night ledgers, morning summaries, benchmark logs, frame-goal runs, night permission settings | about 40 GB | Top-level names only | Raw evidence behind ledger rows and night results; not under version control anywhere. |
| `~/projects/` reference engine checkouts | third-party source | n/a | Not opened by this audit | One checkout carries non-upstream changes (KG-32). |
| Remote machines: the low-end test device, a spare worker, cloud lab machines, deployed War Room and relay | state, picks, benchmark setups | n/a | Not reachable | Deployed War Room picks may exist nowhere else (KG-10). |
| GitHub settings: rulesets, environments, secrets | hard limits | n/a | Not checked | `AGENTS.md` relies on them as the hard limit for agent autonomy. |
| Local-only git state: 11 `archive/*` tags, branch `wargrid-parity` in the reference fork | spike evidence, parity harness | n/a | Tag list compared with the remote; fork not opened | Evidence cited by tracked docs that a fresh clone cannot read (KG-09). |

## 7. Coverage limits a reviewer should know

1. **Owner text only.** Transcript digests keep what the owner typed (cut at 1,500 characters per message) and selector questions with answers. Agent answers, compaction summaries, images and long pastes are not in the digests. A decision the owner accepted by silence is invisible.
2. **No transcripts before 2026-11-10.** The first week (milestones M0 to M7) is covered by typed prompts alone.
3. **"Documented at" means a keyword hit**, in most findings, not a wording comparison. "Not in the repository" means the listed search terms returned nothing.
4. **Unread bulk:** about 130 of 208 handoffs, most of the private research bodies, 33 of 34 round files, about 88 % of the design answers file, every Codex rollout, every `agy` conversation, every subagent transcript, the 40 GB of scratch directories.
5. **Nothing was run.** No test, benchmark, conformance suite or build; code claims were checked by reading.
6. **Reference-engine claims were not re-verified** against the engine checkouts.
7. **Not checkable from here:** remote machines, quotas and credits, GitHub settings, the private word list, whether deployed War Room picks exist.
8. **Method.** The memory notes were read directly. Eighteen research passes (one per source group) each wrote a report with its own coverage section; their findings were reconciled, and the claims this audit ranks highest were re-checked in the tree at `f341fc5a`. Three agent claims did not survive that re-check and are recorded as such (see [stale notes](stale-and-conflicting-knowledge.md#e-checked-and-not-a-problem)).
9. **Independent review.** A second-family reviewer with only the checkout then checked the first version; a quarter of the re-checked findings needed correction and eleven gaps turned out to be tracked in places this audit had not read ([README](README.md#independent-review)). Expect the same rate in what it did not check: findings that rest on private notes, memory and conversations.
