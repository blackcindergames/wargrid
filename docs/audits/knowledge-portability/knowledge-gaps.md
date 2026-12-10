# Knowledge gaps

Knowledge that an agent needs and that is missing from this repository, or present only as a pointer to a place another agent cannot read. Each finding states the knowledge itself, so this file still works if the source disappears. Checked against the tree at `f341fc5a`. Part of the [knowledge portability audit](README.md); sources are described in the [source inventory](source-inventory.md).

**How to read a finding**

- **Class:** *owner decision* (the owner chose it), *verified fact* (measured or read from source by an agent; revision given where known), *agent inference* (a conclusion an agent drew), *unverified* (nobody checked).
- **Confidence** is this audit's confidence that the statement is true today: high, medium, low.
- **Repo:** what the tracked files say. "Not found" lists the search terms; it is a keyword result, not proof of absence.
- **Sources:** `memory:<note>` is a note in the Claude auto-memory directory; `private:<path>` is relative to the private notes repository's `docs/`; `session <8 hex>` is the start of a Claude session id with its date.
- Dates written "(user, DATE)" repeat an owner decision as the source records it. This audit adds no decisions.

Findings are ordered by section, and inside a section by loss impact. Revised on 2026-12-10 after an [independent review](README.md#independent-review): where the reviewer found the knowledge already tracked, the "Repo" line now says where, and the gap is what remains.

## A. The operating contract lives partly outside the repository

These block an agent that has only a clone: the repository tells it to do something and keeps the how, or the what, elsewhere.

### KG-01 What waits for the owner is recorded only in private session notes
- **Knowledge:** The list "Pending user action" in the private `session-notes.md` is the single record of open owner decisions, owed matches, unanswered rounds and unreviewed night summaries: about 15 items on 2026-12-10, the oldest from 2026-12-01. Items on that date included a blocking wording round for the stall notice, a listening round for a laser sound, an artillery-look refresh, two cursor and marker rounds, a one-page note with failing tests for a small order-feedback package, and a one-page note for syncing War Room picks. `STATUS.md` has no column or section for "waits for the owner".
- **Sources:** `AGENTS.md` line 7 ("what waits for the owner in the private session notes' Pending user action"); `docs/kickoff.md` steps 1 to 3; `docs/wrapup.md`; private:`session-notes.md`; private:`p35-harden-night-prompt.txt`.
- **Class:** verified fact (structure), unverified (the item list was not compared line by line with `STATUS.md`). Confidence high.
- **Repo:** by design absent. Only `docs/kickoff.md` says what to do when the notes are missing.
- **Why it matters:** an agent without the private notes cannot know that three package branches wait (the cap in `AGENTS.md` that forbids starting a new build), and may start work the owner has not released. `AGENTS.md` says the notes "do not override authoritative docs", yet for this one question they are the only authority.
- **Home:** a short "Waits for the owner" list at the top of `docs/STATUS.md` (CP-03). Working notes stay private.

### KG-02 Autonomy limits, code style and the default loop are in a personal global file
- **Knowledge:** `AGENTS.md` line 43 says "Follow the personal code-style, default-loop and model-routing instructions" and line 78 says git work "follow[s] the global Autonomy policy (user, 2026-12-07)". The substance, which a clone does not contain:
  - *Autonomy.* Routine engineering needs no question: branches, commits, worktrees, rebases, force-with-lease on non-default branches, merges and pushes to `main` once the task's own gate passed, tags, branch cleanup, tests, builds, test deploys, refactors in scope. Starting a task authorises its mechanics. Ask the owner only for: taste and player experience, play results, scope, architecture with long consequences, trade-offs without a clear winner, money beyond known credits, credentials or private data, changes to these limits, destroying work that exists nowhere else (tag it `archive/<branch>` instead). Never delete `main` or rewrite its published history. Never ask twice for one decision. No permanent rule for an isolated mistake: first establish that the problem recurs, that the rule hits the root cause, and whether technical enforcement works better.
  - *Guard rails that exist only as one harness's permission policy:* production deployments are off limits to agents; a release starts only when the owner's message names the exact version; cloud spending stays inside the trial limits; secrets are never printed.
  - *Code style.* Small functions. Comments only for the why, one line, none by default. Commit messages: a subject and at most three lines of reason. Pull-request text short: problem, fix, trade-offs, how to test, reproduced or not.
  - *Default loop.* Smallest working version first; reproduce before fixing and say "not reproduced" otherwise; name the check that would kill a hypothesis and run it first; one reviewer per branch at the end; builds and tests write to a file and are judged by exit code; subagents never commit or push and never run `git lfs install`.
  - *Model routing* (one harness only): cheap models scout and run checks, the mid tier builds, the top routine tier plans and reviews a branch once, the strongest model judges contested calls.
- **Sources:** the shared global agent file (loaded by Claude Code and Codex); `~/.claude/rules/model-routing.md` (Claude Code only); `~/.claude/settings.json`; sessions `0787ec0e` (2026-11-28), `7f212d69` (2026-12-07).
- **Class:** owner decision. Confidence high for the text; the trial of the 2026-12-07 policy runs until about 2026-12-14 with no recorded verdict.
- **Repo:** `AGENTS.md` line 78 restates only the merge and release part. Not found: "isolated mistake", "force-with-lease", "Ask me only".
- **Why it matters:** Codex gets the global file but not model routing; `agy` gets no global file at all; a cloud agent or an outside reviewer gets nothing. Each then either asks about every push or assumes limits that do not exist. The hard limits are said to be enforced on GitHub, which this audit could not check.
- **Home:** a short "Working agreement" section in the repository (CP-02), with the personal parts (communication style, shell, tools) left in the global file.

### KG-03 The second-family gate review is mandatory and its recipe is private
- **Knowledge:** `AGENTS.md` step 3 requires a Gemini review through `agy` on branches that touch simulation, netplay, relay, protocol, input or HUD, or change more than about 500 lines. What an agent must know to run it:
  - Pin the model with its effort suffix and do not also pass an effort flag (the pair exits 1). Run from inside the repository: there is no working-directory flag.
  - With session-only settings, file reads are denied and the answer comes back **empty with a success status** unless read rules for the named paths are added. Never pass an empty allow list. The model cannot list directories: name every file in the prompt.
  - Deny writing, commands, MCP and URL tools; forbid web search in the prompt because the deny rules do not cover it.
  - An answer under ten lines is a failed review, never "no issues".
  - Codex is consulted, once per decision, for ambiguous player-facing design, consequential architecture, a bug that survived one investigation, determinism or multiplayer risk, and performance work resting on assumptions (owner decision, 2026-12-07). It runs read-only, never with the sandbox bypassed, one call at a time; an empty answer is never "no issues"; its result is a second opinion, not an authority. Its cost limits stay private.
  - Why these reviewers: a nine-case review benchmark (2026-11-21, judged by one Claude model, so biased toward its own family and small) ranked a second-family reviewer above the in-family one and the pair above either alone; two other reviewer products scored clearly lower and were dropped (owner decision, 2026-11-22). An earlier night showed that per-task reviewers found weak tests but missed the one real bug, which only the whole-branch pass found.
- **Sources:** private:`agy-handoff.md`, private:`codex-handoff.md`, private `review-bench/README.md`; `memory:second-family-reviewers`, `memory:codex-worker`; sessions `15e59029` (2026-11-21), `49cc428b` (2026-11-15).
- **Class:** verified fact (the traps were hit live), owner decision (the gate and the drop). Confidence medium: tool versions drift and were not re-tested.
- **Repo:** `AGENTS.md` line 32 names the step. Not found: `agy-handoff`, `read_file(`, `codex exec`.
- **Why it matters:** a wrong setup yields an empty review that looks like a pass. A Codex session cannot run a gate whose recipe it cannot read.
- **Home:** new `docs/reference/outside-reviewers.md` (CP-05), linked from `AGENTS.md` step 3 and the agent map.

### KG-04 The reference-project table and its licence verdicts are private
- **Knowledge:** `AGENTS.md` line 70 sends agents to a private `projects.md` for "area → projects, licence, earlier notes". Licence verdicts that decide what may be ported and that the repository does not state:
  - stratagus: GPL-2.0-only at file level. Read for ideas, never port.
  - Hypersomnia: AGPL. Port nothing.
  - One Bohemia-derived project: GPL-3-or-later with additional terms including indemnity. Treat as read-only.
  - StarRuler2: code permissive, art CC-BY-NC. No art.
  - shapez.io, Mindustry: GPL-3 with no "or later" statement found. Check before porting.
  - OpenTTD: check whether a file is GPL-2-only before porting.
  - Engines already swept on 2026-11-25 (eleven, at Wargrid `ad533e47`), with the revision read per engine, so a new task can read the earlier notes first.
- **Sources:** private:`projects.md`; private:`research/reference-sweep-2026-11-25/licenses.md`; `memory:reference-sweep-2026-11-25`; session `1e10c51c` (2026-11-29), where the owner asked for the table so that agents without memory can steer research.
- **Class:** verified fact for the licence texts as read on 2026-11-25; not re-checked. Confidence medium.
- **Repo:** `AGENTS.md` line 70 names four GPL sources that may be ported and says "check the licence of any other project".
- **Why it matters:** the table was created for agents without memory and then stored where those agents cannot read it. A wrong port from a GPL-2-only file is a licence violation in a public repository.
- **Home:** new `docs/reference/reference-projects.md` (CP-06): project, upstream, licence, port rule, areas, earlier notes. Local paths and pull dates stay private.

### KG-05 The low-end device frame-goal rerun has no tracked runbook
- **Knowledge:** `AGENTS.md` step 3 requires a Steam Deck frame-goal rerun when a package changes simulation or presentation. The procedure is a private script set copied and renamed per package: a 15-step runbook, an arms file with the control and branch revisions, six pages per arm run alternately with the control first, an extract script. Rules inside it: the local steps (dry run, exports, headless match bench) never overlap another suite, benchmark, capture or trace compare; the device steps may. Jobs on the device run as user service units with a fresh browser profile per page carrying the runner's preferences (a default profile stalls vertical sync for 60 to 120 ms at start), a sleep inhibitor, and the page served from the device's own localhost, which the threaded build needs for cross-origin isolation. Cleanup touches only units and directories with the run's own prefix. Rows are comparable only if the recorded clock differs by at most 10 % and the boosted share stays under 0.25 (this rule is coded in `tools/worker_ab.py`).
- **Sources:** private:`p35-harden-night-prompt.txt`, `p33-night-prompt.txt`, `p40-night-prompt.txt`, `sb6-prep-2026-12-01.md`.
- **Class:** verified fact; the procedure ran at least six times through 2026-12-10. Confidence high.
- **Repo:** results are in `docs/reference/perf-history.csv` and `docs/reference/performance.md`. No runner under `tools/`.
- **Why it matters:** a gate step no agent can run from a clone; each night re-copies and re-renames the scripts, which is a known error source.
- **Home:** tracked runner under `tools/` with label and revisions as parameters, and a runbook section in `docs/reference/performance.md`, which already holds the device setup (CP-08, CP-14).

### KG-06 Cloud lab machine rules exist only in handoffs and memory
- **Knowledge:** Heavy headless work may run on a rented cloud machine shared between sessions (owner decision, 2026-12-05). Rules repeated in every handoff that uses it: only the coordinating agent starts or stops it; start only if it reports stopped, otherwise another session is using it; the first remote command arms a dead-man shutdown; long jobs run detached with a done-marker; every stop path (done, cap, park, token alarm, compaction) stops the machine and confirms it. The machine has no repository checkout: ship a `git archive`. **A Godot import there must be pinned to one core, with up to three tries: unpinned imports crashed 6 of 9, pinned ones passed 16 of 16** (a font reimport fault). Rendered captures work under a virtual display with software rendering, but those timings are never comparable with ledger rows. The full test suite takes about 369 s there against about 78 s on the development machine. It is not a benchmark host.
- **Sources:** private:`p32-night-prompt.txt`, `p33-night-prompt.txt`, `p40-night-prompt.txt`; a memory note on the cloud machine; sessions `48ab3b8d`, `7f212d69`.
- **Class:** verified fact and owner decision. Confidence medium (live state not checked).
- **Repo:** not found: `taskset`, `dead-man`, `Xvfb` outside the capture lines.
- **Why it matters:** a cost-bearing shared resource; an agent without the rules can leave it running or lose a night to import crashes.
- **Home:** a "Cloud lab" subsection in `docs/development.md` without account, project or address details (CP-09).

### KG-07 The offscreen capture image is not buildable from the repository
- **Knowledge:** Captures run in a container image. Guide chapter 13 line 224 names the image for Godot 4.7.2; nights use one for 4.8-rc2, built by hand from the older image plus the release binary with a checksum check. No Dockerfile is tracked. Traps: the `xvfb-run` wrapper hangs in this image, start `Xvfb` directly; a `git archive` tree has no import cache, so import first and retry once on exit 134; a capture counts only with exit 0, the script's DONE line with the shot count, the expected file names and pixel size. On macOS a Godot capture window cannot be hidden: it flashes for about 0.7 s (accepted by the owner, 2026-11-16).
- **Sources:** private:`p40-night-prompt.txt`, `p35-harden-night-prompt.txt`; `docs/reference/p2.2-verification.md` lines 112 and 129 for the flash.
- **Class:** verified fact. Confidence high.
- **Repo:** partly: the run command at guide 13 line 224 (stale tag) and `docs/images/p35-pair-look/gate-sizes.md` (current tag).
- **Home:** a tracked Dockerfile and three lines in guide chapter 13 (CP-10).

### KG-08 Unattended-run rules learned the hard way are restated per handoff
- **Knowledge:** (a) Permission rules for unattended runs match literal command text: they do not expand `~` or variables and cannot see inside scripts. So every command starts with `cd <literal absolute path> &&`; multi-step jobs go into a script that one agent writes, another reads in full, and a runner executes unchanged; a refused command is never retried in another spelling; commit subjects avoid words the deny rules match. (b) A tool that switches worktrees waits for an approval that never reaches a remote owner: handoffs name an existing worktree path instead. (c) `tools/run_game.sh` is an ask rule, so night captures call the engine binary directly (owner decision, 2026-11-22). (d) Subagents receive no completion notices: a long wait inside a subagent must be a bounded blocking loop. (e) Over ssh to Linux, a process search by name matches its own shell; bracket the first letter. (f) The night token alarm in `AGENTS.md` step 6 says about 100M; since 2026-11-26 the owner set 150M to 300M per run and runs used 104M to 156M, so 100M stops a normal night.
- **Sources:** private handoffs (`relay-guards-night`, `p32`, `p33`, `p35-harden`); `memory:workflow-agents-block-on-waits`, `memory:remote-pgrep-self-match`; sessions `6d9a5feb`, `c328b0c5`, `5ba37aca`, `bee88784`.
- **Class:** verified fact; (a) to (d) are specific to one harness. Confidence medium: the night settings changed at least once.
- **Repo:** `docs/night-run.md` lines 37 to 53 cover the coordinator; (e) is at line 31. Not found: the command-form rules, the worktree trap, the alarm practice.
- **Why it matters:** handoffs have grown to 24 to 33 KB because half of each restates standing process that has no tracked home, against the rule in `AGENTS.md` that handoffs never restate it.
- **Home:** `docs/night-run.md`, in a clearly marked harness-specific block (CP-11).

### KG-09 Spike evidence sits on tags that a fresh clone does not get
- **Knowledge:** 18 `archive/*` tags exist locally; **11 are not on the remote**: `archive/spike-avoidance`, `spike-pathing`, `spike-horde`, `spike-horde-native`, `spike-native-sim` and its `-t2`, `-t3`, `-t6`, `-t7`, `perf-spike-parallel`, `spike-more-maps-pre-rebase`. The owner kept them local (2026-11-15) because their old documents contain home and scratch paths. `docs/agent-map.md` line 27 tells agents to read the avoidance evidence "on tag `archive/spike-avoidance`": that file, `docs/reference/unit-avoidance-spike.md`, exists in no tree on the remote. Its substance as summarised elsewhere: two prototypes (yielding in the style of Zero Hour, cell reservation in the style of OpenRA); neither met the owner's cap of +0.5 ms on the tick p95. The native simulation spike measured four ratios instead of "is Rust faster": language gain, hand-off cost, effective gain and a template cost of about 7 times; the owner was disappointed with the effective gain. Parallel movement gained 2 to 3 % on four threads. The per-variant numbers and failure conditions are only on the tags.
- **Sources:** `git tag -l 'archive/*'` against `git ls-remote --tags origin` (checked 2026-12-10); session `f1ef1260` (2026-11-15); guide chapter 12 lines 99 to 114 and 204 to 214; `docs/reference/native-sim-spike-verification.md`.
- **Class:** verified fact (tag state), owner decision (keep local). Confidence high.
- **Why it matters:** the next agent asked about avoidance, native code or parallel movement cannot read why the earlier attempts failed and may repeat them. There is no single list of experiments tried and rejected.
- **Home:** new `docs/reference/experiments.md` (CP-07), one row per experiment with the result, the failure condition, the revision and where the evidence is; the avoidance note copied into the tree after a path cleanup.

### KG-10 War Room picks are untracked until wrap-up copies them
- **Knowledge:** Owner picks are stored in `picks.json` and `picks.jsonl`, both ignored by git (`warroom/.gitignore`), per worktree, or on the deployed instance's volume. The tracked mirror is the design answers file, written at wrap-up. `tools/warroom_open.sh` reports unrecorded rounds but needs Go, `jq` and the local file. Picks made on the deployed instance, and playtest files from other players' browsers, may sit where no session reads them; the owner was unsure on 2026-12-07 whether such picks exist. A sync design was agreed in outline and not built: an in-game button uploads a sitting, one command pulls picks and sittings at kickoff and wrap-up.
- **Sources:** `warroom/.gitignore`; `warroom/README.md`; sessions `bfd71323` (2026-12-07), `5ba37aca` (2026-12-09).
- **Class:** verified fact (storage), unverified (whether unsynced picks exist). Confidence high.
- **Why it matters:** the 2026-12-07 retrospective named "picks lost at package boundaries" as its main cause; the storage is the mechanism.
- **Repo:** where picks live is stated (`docs/agent-map.md` line 43, `warroom/README.md`). The gap is the missing sync, not the description.
- **Home:** the sync as a package row in `docs/packages.md` (CP-13).

### KG-11 The research workflow depends on a private knowledge base
- **Knowledge:** `.claude/workflows/rts-research.js` and the `rts-research` skill read and write `research/rts/` in the private repository: method, catalogue of topics, findings, about 42 ideas rejected by a critic stage with "owner approval pending". Research order is package-driven: run a topic before the package that needs it, after one sweep of what is already built (owner decision, 2026-12-06). Reviews cited by a decision are public, the rest stay private. One engine named in the method was not read, and one topic's assignments were lost to a safeguard stop and stay unexplored.
- **Sources:** `docs/agent-map.md` lines 45 to 47; private `research/rts/README.md`, `rejected-ideas.md`; sessions `8daf1f1f`, `74f35dc4`.
- **Class:** owner decision (split and order), verified fact (dependency). Confidence high.
- **Why it matters:** a tracked workflow that fails without an untracked directory; rejected ideas are exactly the knowledge that stops repeats.
- **Home:** owner decision Q4 in the [plan](consolidation-plan.md#owner-decisions): keep private and say so in the agent map, or publish the method and the rejected-ideas list.

### KG-12 Licensed audio: what may be shipped and what may never be committed
- **Knowledge:** One sound source is CC BY 4.0 and needs attribution. Two paid packs may be distributed only inside a compiled game: never as loose files, never in the public repository, never as a CI artifact. The owner accepted the risk that the web build's pack file is extractable (2026-11-24). One music pack is not used: its store licence forbids combining the assets with GPL-licensed code. The release workflow fetches the packs from the private repository with a deploy key (`.github/workflows/release.yml` lines 41 to 52). `tools/run_game.sh` copies the licensed folder into a new worktree by itself; a start that bypasses the script plays placeholder sounds.
- **Sources:** private:`licensed-audio-prompt.txt` and notes (outcome notes not opened); `memory:licensed-audio-in-new-worktrees`; `docs/packages.md` line 128; `docs/development.md` lines 110 and 168; sessions `dbb3cc99`, `cb03a677`.
- **Class:** owner decision; licence reading by an agent from the licence texts, two licence files were missing at the time. Confidence medium.
- **Repo:** mostly recorded, in a package row: `docs/packages.md` line 128 gives the licence reasons (no raw files outside a compiled game; the music pack parked), `docs/development.md` lines 110 and 168 the folder and fetch. Not found: "never as a CI artifact" and the accepted extraction risk. The agent map's Sound entry points at none of it.
- **Why it matters:** a legal constraint on a public repository that an agent would only discover by breaking it.
- **Home:** a pointer from the agent map's Sound entry to the package row, plus the two missing rules (CP-12); licence texts stay private.

### KG-13 Source availability constrains repository visibility and store releases
- **Knowledge:** Released builds satisfy the GPL's source requirement by pointing at the public repository. So the repository must not be made private, and a release must not be deleted, before a source archive for every published build exists elsewhere. A release on a commercial store is gated on a list of legal questions being answered first (owner decision, 2026-11-30).
- **Sources:** private IP notes (about 20 % read); `LICENSE`.
- **Class:** agent inference from the licence text (first sentence), owner decision (gate). Confidence medium; not legal advice and not reviewed by counsel.
- **Home:** one line in `docs/development.md` under releases (CP-09). The strategy notes stay private.

### KG-37 Other instructions that only work on the owner's machine
- **Knowledge:** Beyond KG-01 to KG-13, tracked files send agents to resources a clone does not have, without saying what to do when they are absent: the Zero Hour data dumps (`AGENTS.md` lines 71 and 72) need retail game data; the parity harness (line 65) needs a local fork branch (SC-34); the art entry of the agent map (line 15) cites a provenance file in a home-directory archive; the sound entry (line 19) a voice source directory; kickoff step 2 (`docs/kickoff.md` line 6) night ledgers and playtest folders; the performance ledger (`docs/reference/performance.md` line 225) an ssh host alias. `AGENTS.md` already says CI must work without sibling projects or retail data; nothing says the same for an agent.
- **Sources:** the lines named; found by the independent review, confirmed in the tree.
- **Class:** verified fact. Confidence high.
- **Why it matters:** an agent without these either stops or, worse, guesses. Only `docs/kickoff.md` step 1 has an "if present".
- **Home:** one sentence in `AGENTS.md` ("a resource outside the repository is used when present; otherwise say 'not verified from a clone' and continue") and "if present" at the lines named (CP-01, CP-04, CP-12, CP-14).

## B. Engineering and performance knowledge

### KG-14 When a rendered benchmark row is invalid
- **Knowledge:** A rendered run is worthless when (a) the window is covered, unfocused or minimised: frame times rise about five times (2026-11-30: frame p95 12.1 and 18.4 ms against 3.3 with the window in front); (b) the display sleeps: macOS stops drawing, so keep the display awake, not only the system; (c) another Godot process runs; (d) the machine is busy with browsers, indexing or sync. A sanity run first: an Ashfall frame p95 far outside the band of recent quiet pairs (3.0 to 3.9 ms in early December, a time-bound number) means a dark or covered window. **Host load:** two memory notes give opposite defaults. The older says do not start when the load average exceeds 2.5. The later one (2026-11-29) says load is context, not a verdict: the agent's own jobs and background daemons on efficiency cores inflate it; settle "host or code" with a back-to-back A/B of base against branch. The later rule is the owner's correction of the earlier habit of blaming the host.
- **Sources:** `memory:load-average-not-a-verdict` and the older host-load note; private:`p33-night-prompt.txt`; sessions `97992563` (2026-11-12), `6da1367a` (2026-11-30), `e5a5fbb0` (2026-11-29).
- **Class:** verified fact; the load default is an unresolved owner question (Q7). Confidence high.
- **Repo:** partly: `docs/reference/performance.md` line 119 (covered window), lines 117 to 122 (the pair gate) and line 155 (a busy host broke even an A/A pair). The 2.5 threshold is itself tracked for the post-merge benchmark (`docs/development.md` line 195, `docs/wrapup.md` line 5), so the conflict is between tracked text and the later note (SC-23). `docs/night-run.md` line 34 keeps only the system awake (SC-04). No quiet-host checklist.
- **Home:** one checklist paragraph in `docs/reference/performance.md` (CP-14).

### KG-15 What the Mac rendered benchmark actually measures
- **Knowledge:** On the development Mac the rendered Ashfall benchmark measures the operating system's presentation path as much as the game: a stall in the window server per display refresh dominates. Under a frame cap or vertical sync the main and worker threads run mostly on efficiency cores (about 90 %), so an uncapped benchmark overstates real headroom by three to four times; with a 60 fps cap the tick work median was about 6 ms. Measured at `74e6ad74` with Godot 4.8-rc2 on one machine; seven of eight capped runs overlapped another Godot process, so the ratio is indicative.
- **Sources:** private:`research/perf/f100*`; `docs/STATUS.md` F100 (open).
- **Class:** verified fact with a stated weakness. Confidence medium.
- **Repo:** partly: `docs/STATUS.md` line 173 records F100; the consequence for reading every earlier uncapped row is not in the ledger.
- **Home:** a caveat line in `docs/reference/performance.md` beside the Mac rendered rows (CP-14).

### KG-16 Hosts that cannot serve as benchmark hosts
- **Knowledge:** A throttled micro-VM was tried for the benchmark pair gate and rejected: 8 of 18 gate medians failed on identical code (`1b5ed323`). Such VMs also pause after about 30 s idle, detached jobs included, and killed a template build. The cloud lab machine with software rendering is not comparable either (KG-06). Benchmarks stay on the development machine and the low-end device.
- **Sources:** private:`research/sprite-benchmark-noise*`; two memory notes on that VM service.
- **Class:** verified fact. Confidence high.
- **Repo:** `docs/packages.md` line 142 mentions a trend series on that VM; the rejection as a gate host was not found.
- **Home:** `docs/reference/experiments.md` (CP-07).

### KG-17 Performance method rules the owner set
- **Knowledge:** (a) When performance blocks, profile to name the mechanism first; benchmark rows confirm a fix, they do not find one (owner decision, 2026-12-02, after rows were added without progress). (b) The Steam Deck running the web build in a desktop browser is a **low-end proxy, never a target platform**: separate artefacts of that setup from problems a player would have. (c) Measure and test Wargrid's own code first; other engines are one input, not the deliverable (2026-11-11). (d) Verdict rows are judged at forced High and forced Low quality separately. (e) Never loosen a budget to pass (already in `AGENTS.md`).
- **Sources:** `memory:profile-before-benchmarks`, `memory:deck-is-a-low-end-proxy`, `memory:own-measurements-over-engine-surveys`; private:`worker-go-blockers-prompt.txt`.
- **Class:** owner decision. Confidence high.
- **Repo:** (b) appears once at `docs/reference/sim-boundary-verification.md` line 1501 and `performance.md` line 193. Not found: "profile before".
- **Home:** "How to investigate" paragraph in `docs/reference/performance.md` (CP-14).

### KG-18 Release builds hide script errors
- **Knowledge:** In an exported release build a GDScript runtime error inside a job is not reported and `assert` does nothing (read in Godot 4.7.2 `ed1daf0b` and 4.8-rc2 `5ba7e0ac`). A worker job that fails in release therefore fails silently; the owner accepted this as a known limit at the worker flip (2026-12-09) because the inline path behaves the same.
- **Sources:** private:`research/worker-fault-research.md` (first third read); private:`worker-flip-one-page.md`.
- **Class:** verified fact (engine source), owner decision (accepted limit). Confidence medium.
- **Repo:** the accepted limit is in `docs/STATUS.md` F80; the engine finding behind it was not found.
- **Why it matters:** tests that rely on `assert`, or error paths checked only in debug builds, prove nothing about the shipped build.
- **Home:** one paragraph in guide chapter 13 (CP-15).

### KG-19 Building web templates that can be profiled
- **Knowledge:** Official web export templates carry no function names, so a browser profile shows only numbers. Build threaded and unthreaded templates with profiling function names and a small build-script patch that stops the linker stripping the name section. Godot 4.7.2 builds with Emscripten 4.0.20, Godot 4.8 with 6.0.12; several SDK versions coexist and are selected per command. Build on the development machine (about 2.5 minutes).
- **Sources:** private:`worker-go-blockers-prompt.txt`.
- **Class:** verified fact as of 2026-12-02. Confidence medium.
- **Repo:** `docs/development.md` line 71 has the 6.0.12 pin only.
- **Home:** profiling subsection of guide chapter 12 (CP-15).

### KG-20 CI behaviour agents keep rediscovering
- **Knowledge:** `ci.yml` does not run for pushes that change only `docs/**`, `**.md` or `warroom/**` (verified in the workflow's `paths` list; Markdown under `game/**` does start it), and cancels an older run on the same branch. A docs-only tip therefore has no run: start one by hand with `gh workflow run ci.yml --ref <branch>`. A cancelled run on an older commit is not a failure. Known flakes on the Windows editor suite are recorded under F67.
- **Sources:** `.github/workflows/ci.yml` lines 3 to 10; private:`p35-harden-night-prompt.txt`.
- **Class:** verified fact. Confidence high.
- **Repo:** the skip rule is stated (`docs/development.md` line 104, guide chapter 13 line 275); flakes are in `docs/STATUS.md`. Not found: what a skipped or cancelled run means for an agent waiting on it. Low impact.
- **Home:** CI paragraph in `docs/development.md` (CP-09).

### KG-21 Web load time on the low-end device
- **Knowledge:** Cold load to the launcher took 3.33 s on the low-end device (`ee6d1211`); the game's pack file was 77 % of the transfer. The measurement is the baseline for any load-time work.
- **Sources:** private:`research/deck-load-time*`.
- **Class:** verified fact, one device, one browser. Confidence medium.
- **Repo:** not found in the ledger.
- **Home:** a History row in `docs/reference/performance-archive.md` (CP-14).

### KG-22 Testing rules that are practised and not written
- **Knowledge:** (a) No byte-exact golden files for drawing (owner decision, 2026-11-11, after one proved brittle). (b) Reference-trace parity gates apply only to units that change how movement feels. (c) Living documents cite code by symbol; dated logs pin the revision ("at `2fbdd4e`") and get a "superseded" note when the code changes (owner decision, 2026-11-17). (d) A refactor package stays behaviour-neutral; fixes found on the way become tasks after its gate (2026-11-14). (e) A bot change is evaluated with rows that show wave composition, vehicle share and "beats one defence tower", and gets a short owner match right after its first rule: aggregate rows once hid infantry-only waves for nine hours. (f) A filtered test run (`WARGRID_TEST_ONLY`) does not check the "no live pumps" line; only the full run does. (g) An untracked `*.uid` file makes an export stamp itself as dirty. (h) Scratch Godot projects outside the repository crashed the engine at exit with a dialog; put probes under `build/`. (i) Images in the repository are lossless WebP unless PNG is better and the reason is stated (owner preference, 2026-11-13).
- **Sources:** `memory:lossless-webp-over-png`; sessions `ea992379`, `1ef37d72`, `65ae8bf4`; private:`p7-retro-prompt.txt`, `sb6-prep-2026-12-01.md`.
- **Class:** owner decision (a to d), agent inference from a measured failure (e), verified fact (f to h). Confidence medium.
- **Repo:** (a), (b) and (c) are recorded in the decision log only (`docs/reference/design-answers-2026-11-08.md` lines 415, 416, 424), not in the testing guide or `AGENTS.md`; bot evaluation rows are described in guide chapters 9 and 13. Not found as statements: (d), (f) to (i).
- **Home:** guide chapter 13 for (a), (b), (f) to (h); guide chapter 9 for (e); `AGENTS.md` documentation bullet for (c) (CP-15).

## C. Game design and product direction

### KG-23 The scope split behind "inspired by Zero Hour"
- **Knowledge:** Gameplay rules and numbers default to Zero Hour, read from source and data before being offered as choices. UI, HUD and controls do **not** follow it: the owner wants modern RTS conventions, and key bindings follow current RTS practice. Bots are a deliberate departure: Zero Hour's are only a baseline. Where Zero Hour's behaviour is a bug or unfinished, departing is fine but needs extra care and extra review. A rule in a plan that departs from its cited reference, or is marked untraced, is a question for the owner before the plan is approved, never an item under "Decided for you" (2026-12-04, after one such rule reached a build). Feel numbers come from the reference engines' standard measured like for like; the owner's "feels fine" is one data point (2026-11-30: the zoom range had been set from a misread unit and was corrected to the median of four engines, after which it "felt much more familiar").
- **Sources:** `memory:defaults-from-zero-hour`, `memory:reference-standard-over-feel`, `memory:reference-departures-go-to-owner`; typed prompts of 2026-11-03 to 2026-11-09; sessions `9442f128`, `bdc1f14d`.
- **Class:** owner decision. Confidence high.
- **Repo:** `AGENTS.md` line 5 gives the feel goal and "bugs are not requirements". The split is stated in the blueprint (`docs/blueprint.md` line 76, "Gameplay vs interface (user, 2026-11-09)"; line 578, modern keys), not in `AGENTS.md`. The departure rule and the like-for-like rule are not stated in general form (zoom only, in `docs/questions/zoom-levels.md`).
- **Why it matters:** an agent reading "inspired by Zero Hour" copies its HUD, or offers its key letters, or treats a reference departure as a detail.
- **Home:** a link from `AGENTS.md` "Intent and scope" to blueprint line 76, and two sentences there for the departure and like-for-like rules (CP-01).

### KG-24 Exploration is a goal, and it collides with "do not scaffold"
- **Knowledge:** The owner stated (2026-11-16) that the project is also a place to explore architecture: over-engineering is acceptable when it teaches something. For the relay, availability means "there is always a server to start a game on"; a running match surviving a server crash is optional. Rejected for that reason: restart recovery, external room state, fetching server addresses at run time. `AGENTS.md` says "do not scaffold future systems or generic frameworks", and every implementation ends with a review that cuts over-engineering. Both stand; nothing says which wins where.
- **Sources:** `memory:architecture-exploration-goal`; session `ae2a0145`; `docs/reference/relay-scaling.md` line 150; `docs/reference/design-answers-2026-11-08.md` lines 1038 to 1054.
- **Class:** owner decision; the tension is this audit's inference. Confidence high.
- **Repo:** the relay goal is documented; the general exploration goal is not.
- **Home:** owner decision Q1; then one sentence in `AGENTS.md` "Intent and scope".

### KG-25 Bot invariants
- **Knowledge:** Bots should play like humans and be better than other RTS bots; fairness is an aspiration, not a 100 % rule (owner decision, 2026-11-28). No cheats by default. A bot's units may differ from a human's only through orders a human can also give: the group-speed order was added as a command for both after a stop-and-wait rule failed in play (2026-11-22). Bot wave size is counted by unit cost, not unit count. In a real match a bot seat runs with the controller value `"human"`. Two players found the bots strong in a 2026-11-27 match ("no need to change anything yet"), against an earlier note that they build too little.
- **Sources:** `memory:bot-goal-great-bots`; sessions `40fb7445`, `5706959b`; `docs/reference/p7-verification.md` lines 157 and 399 to 418.
- **Class:** owner decision. Confidence high.
- **Repo:** mostly recorded: the goal and "the same information, resources and game mechanics, no cheating" at `docs/reference/design-answers-2026-11-08.md` lines 1125 to 1129; levels and the fairness suite in `docs/blueprint.md` lines 744 to 750; guide chapter 9. Not found: the cost-based wave size and the controller value. Low impact.
- **Home:** a link from the blueprint's bot section to those lines (CP-16).

### KG-26 Art, frame rate, platform and readability bars
- **Knowledge:** The geometric art stays: over budget means a performance investigation or an explicit budget change by the owner, never thinner art (2026-11-09). No 30 fps cap: players have high-refresh displays. The browser build is the main build because players use a link and nobody installs releases; desktop builds exist mainly for the owner. Small marks must read very well on a 24 to 27 inch monitor and well on a 16 inch laptop; the low-end device is a performance proxy and art is not sized for it (2026-12-07). The owner's stated playtest population is the owner and close friends, so untested browsers and small helper bugs are recorded and accepted, not blockers (2026-11-17).
- **Sources:** `memory:art-not-negotiable`, `memory:playtesters-are-friends`; sessions `2e6ee6ca`, `391d55bb`.
- **Class:** owner decision. Confidence high.
- **Repo:** `docs/blueprint.md` line 860 (browser is the main target). The readability bar is recorded for the minimap package only (`docs/packages.md` line 43, design answers line 1999); accepted browser limits appear in one finding (`docs/STATUS.md` F45). Neither is stated as a general rule.
- **Home:** `docs/art-direction/ART_DIRECTION.md` for the readability bar if the owner means it game-wide (Q12); blueprint platform section for the rest (CP-16).

### KG-27 Economy and combat rulings with their reasons
- **Knowledge:** (a) Cash inflow should be roughly equal across factions "as the base of the economy", even where the original differed (2026-11-12). (b) Several workers do not speed up one building: checked in Zero Hour source, the idea was dropped; without the record it returns from memory. (c) F47, the USA defence being too strong against infantry: in Zero Hour that defence misses running infantry because it fires at a point they already left; Wargrid's instant hit never misses. The owner chose to wait for the package in which all rockets and shells travel, not an interim penalty (2026-11-24). (d) Heavy Tank hit points: 320 paired bot matches per arm showed no difference beyond the interval between 550 and 587 (USA wins 89 against 98 of 320, sign test p 0.12); the pending item closes on that. (e) The earlier answer that tank shells can be dodged came from wrong research; shells bend toward a moving target (corrected at design answers line 179).
- **Sources:** sessions `2a860474`, `1100f595`, `4046fd4a`; private:`p40-night-prompt.txt`.
- **Class:** owner decision (a, c), verified fact (b, d, e). Confidence medium: (d) was not re-run.
- **Repo:** (a) is in `docs/reference/faction-income-parity.md` line 7, not in the blueprint. (c) is recorded with its reason at `docs/STATUS.md` line 121 (F47). (b) and the numbers in (d) were not found.
- **Home:** blueprint economy section (a); the P15 one-page note or the design answers (b, d) (CP-16).

### KG-28 Ideas rejected after the engine reviews
- **Knowledge:** After reviewing four reference engines (2026-11-16) the owner dropped: desync repair by snapshot (it hides bugs; detect and stop stays for friends' matches), mid-match join (seats are fixed), keyed randomness (revisit only if draw order breaks digests in an experiment), settings saved as a difference, replay checkpoints, and a collector-under-attack alert (not among Zero Hour's announcer lines). On 2026-11-27 the owner chose to evict a strict minority of desynced players at the relay after a warning window, against an earlier client-local proposal; a desynced bot host still ends the match.
- **Sources:** session `39651571` (2026-11-16), `5706959b` (2026-11-27); private engine reviews.
- **Class:** owner decision. Confidence high.
- **Repo:** partly: `docs/packages.md` lines 59 and 63; the keyed-randomness drop at design answers line 1071, which a later package input may reopen (SC-44). The other drops and reasons were not found.
- **Home:** `docs/reference/experiments.md` as a "decided against" table (CP-07).

### KG-29 Design inputs from the reference sweep for packages not yet built
- **Knowledge:** From eleven engines read on 2026-11-25 (Wargrid `ad533e47`), inputs for the reconnect, adaptive-delay and lighter-frame packages:
  - Restore from a snapshot needs a round-trip test (save, load, digests equal) before anything depends on it.
  - Adaptive input delay as one engine does it: delay in ticks `ceil(rtt / tick) + 2`, round-trip time clamped at 240 ms, median of five pings, raise by 2 quickly and lower by 4 slowly, change at most every 500 ms.
  - Empty-frame and several-ticks-per-frame encodings cut bytes on the wire.
  - Keyed randomness has traps: one engine's XOR key scheme collides, and GDScript's right shift is arithmetic.
  - The relay renews its read deadline on `ping`, so a stall clock for reconnect must run on tick progress, not on socket silence.
  - Several engines' advertised features are stubs: one lockstep never runs in its shipped worker path, one defaults to rollback, one's bots bypass fog. Do not cite them as proof that a design works.
  - A table of how ten engines handle desync stands behind the eviction decision in KG-28.
- **Sources:** private:`research/reference-sweep-2026-11-25/report.md`; `memory:reference-sweep-2026-11-25`.
- **Class:** research by an agent from source; not re-verified by this audit. Confidence medium.
- **Repo:** `docs/packages.md` line 59 cites the sweep; the inputs are not in the package rows.
- **Home:** the P8 and neighbouring rows in `docs/packages.md`, in the "decisions owed" form the rows already use (CP-16), if the owner releases the sweep (Q4).

### KG-30 Fog rules and accepted leaks live only in a plan-era spec
- **Knowledge:** The standing fog rules are in `docs/superpowers/specs/2026-11-29-p22-fog-of-war.md` lines 64 to 87 and 127 to 130, and only in fragments elsewhere (guide chapter 7 line 118 has the hidden-target refusal, `docs/blueprint.md` line 724 the fogged-pile leak): sight per kind from the larger of two reference ranges; a building is visible when any footprint cell is lit; build placement needs every footprint cell lit (a departure from Zero Hour, so the preview leaks nothing); a grace of 7 ticks for orders on fogged targets; hidden ids give the same refusal whether or not they exist. Accepted small leaks, parked for a bot-leak checklist: gather refusals and collector auto-pick read live piles in fog; a deleted pile unblocks cells; routes plan around never-seen enemy buildings; a dying unit fades for a third team. The owner kept the grey start (terrain visible, enemy hidden) after a survey of how other games start.
- **Sources:** the spec named above (tracked).
- **Class:** owner decision and "decided for you" items. Confidence high.
- **Why it matters:** specs read as history; nothing tells an agent that this one is the current rule book for fog. The same holds for other rejected alternatives that exist only in specs: movement core (per-rectangle parked cost and mesh carving rejected), quick rematch (client-driven restart rejected because the relay's order check would refuse it), snapshot cost (a live view reference rejected), launcher (scene per page rejected because the connection must outlive page changes), build stamping, the opponent-only scan.
- **Home:** fog rules move to guide chapter 7 or its fog chapter; a `docs/superpowers/README.md` says which specs still carry live rules (CP-17).

### KG-31 Distribution direction beyond the browser
- **Knowledge:** The owner likes the browser build for reach and dislikes its limits; liked the idea of a self-updating desktop shell that fetches content at start; and holds that a desktop build may render differently (another renderer, anti-aliasing) as long as simulation and replay are identical. A desktop channel is deferred until desktop players exist, with a demand test first.
- **Sources:** session `e9f870cf` (2026-11-10); private:`session-notes-archive.md`.
- **Class:** owner direction, not a commitment. Confidence medium.
- **Repo:** implied by the canonical-snapshot text at `docs/blueprint.md` line 397; not stated for dual render paths.
- **Home:** one sentence in the blueprint's platform section (CP-16).

### KG-32 One reference checkout is not upstream
- **Knowledge:** The local Warzone 2100 checkout contains pathing additions (a congestion overlay, backend flags) that are not upstream and whose origin the owner did not know (2026-11-14). Tracked documents cite that checkout as upstream revision `b904885ff`, for example `docs/questions/next-economy-late-income.md` line 41.
- **Sources:** session `1daa6509`.
- **Class:** verified fact (agent observation), unknown provenance. Confidence medium; not re-checked.
- **Why it matters:** a behaviour cited from that checkout may not be Warzone's.
- **Home:** a caveat in the reference-projects table (CP-06).

## D. Process knowledge and its rationale

### KG-33 Why the review and research set looks the way it does
- **Knowledge:** One measured night (about 183M processed tokens: coordinator 29M, 42 subagents 153M) showed: per-task reviews by the strong model cost about 7 % and caught all eight test gaps, so they stayed; research notes for four packages ahead cost 11 % and only the next one or two were used, so research is limited to the next one or two packages; subagents with about 180 requests re-read their growing context each time, so big tasks are split. A session that grew from 54k to 219k tokens of context showed that the cost of long sessions is re-sent conversation, not file size: hence fresh sessions per deliverable with handoff files. Two tools were evaluated on that basis and not adopted (2026-11-16): a memory store was rejected and a code index deferred; neither was actually run, and the repository has grown since.
- **Sources:** sessions `1ef37d72`, `0c47303e`; private evaluation note of 2026-11-16.
- **Class:** verified fact (measurements), agent inference (conclusions). Confidence medium: one night, one session.
- **Repo:** the rules are in `AGENTS.md` and `docs/night-run.md`; the evidence is not.
- **Home:** three lines in `docs/night-run.md` under the rules they justify (CP-11). Relevant to this audit's own recommendation against a memory server.

### KG-34 How the owner wants unclear choices handled
- **Knowledge:** When a selector does not fit, the owner answers with a request, not a choice: look at how the reference engines solve it, and ask the player-experience reviewer or the game director when in doubt (at least eighteen times between 2026-11-17 and 2026-12-09). Agents are expected to bring the engines' consensus before proposing a rule. Decision rounds open in one War Room tab, never as loose images, and never in a browser without asking. An owner input that came from another AI is an outside view: check it point by point against the owner's original goal (a refinement once dropped the goal itself).
- **Sources:** sessions `2abb8c28`, `48813b8b`, `4cab9313`, `f26f9054`; `memory:refinement-keeps-original-goals`, `memory:many-easy-questions`.
- **Class:** owner decision (repeated preference). Confidence high.
- **Repo:** `AGENTS.md` has the selector and reviewer rules; the "survey first, advisers on doubt" expectation is not written.
- **Home:** one sentence in `AGENTS.md` beside "Ask the owner only for" (CP-01).

### KG-35 Trials and audits whose outcome was never recorded
- **Knowledge:** (a) The 2026-11-22 retrospective set two experiments to judge about a week later. No verdict exists. The kickoff lane table had a keep criterion (40 %) and measured 24, 22 and 37 % and "changed no choice"; it is still in `docs/kickoff.md`. (b) The 2026-12-07 autonomy policy is a trial ending about 2026-12-14. (c) A small-model trial for scouting ended 2026-11-20: it scored below the mid tier on the widest task and was dropped; the result is one line in a home-directory file. (d) The same retrospective picked "one status file"; it was neither adopted nor parked until a later retrospective deleted it. (e) An archive of about 1,074 web sources cited by private research was planned for 2026-12-04 and its directory does not exist.
- **Sources:** `memory:retro-2026-11-22-experiments`, `memory:autonomy-policy`; sessions `d130fc94`, `74f35dc4`; private:`web-archive-prompt.txt`.
- **Class:** verified fact (absence of a verdict). Confidence high.
- **Home:** `docs/reference/experiments.md`, process section (CP-07); (a) and (b) are owner decisions Q6.

### KG-36 A prior knowledge audit exists and is not linked
- **Knowledge:** `docs/design-evals/baseline-00/knowledge-audit.md` (2026-12-07, at `9cc9193f`) audits product-design knowledge from the repository alone and separates decided from built. It is the nearest thing to an onboarding summary of the intended player experience and no index links to it.
- **Class:** verified fact. Confidence high.
- **Home:** link from the index in `AGENTS.md` (CP-01).

## E. Intentionally outside the repository

No action; listed so a reviewer does not count them as gaps. The substance is deliberately not repeated here.

| Topic | Where | Why it stays |
|---|---|---|
| Accounts, credits, quotas, subscription and billing facts | memory notes, private notes | Personal; `AGENTS.md` forbids them in tracked files. |
| Host names, addresses and ssh aliases of the test devices and cloud machines | memory notes, private notes | Forbidden by the public-repository rule. |
| Licensed audio files and licence texts | private repository | Licence terms (KG-12). |
| Legal and IP strategy notes; one commercial topic the owner asked not to record yet | private notes | Owner's word. |
| A side-track design brainstorm unrelated to this game's scope | private notes | Owner's word: not for public files. |
| Raw prompts, handoffs, session notes, morning summaries | private repository | `AGENTS.md`: working files are private. |
| Owner communication preferences (reply style, shell, tools) | global agent file | Personal, not project knowledge. |
| Raw reference research not cited by a decision | private `research/` | Owner decision 2026-12-06 (KG-11). |
