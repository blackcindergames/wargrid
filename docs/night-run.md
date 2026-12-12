# Night run

`/prepare-night-run` turns an evening into a ready unattended run: the work picked, readiness checked, a handoff with one start line. `/start-night-run <handoff>` checks the machine and coordinates the run until morning. Design: [night run commands](superpowers/specs/2026-11-12-night-run-commands-design.md). One-time setup: `/config` "Push when actions required" on, so questions reach the phone.

## Prepare

Runs while the user is reachable, at the PC or on the phone.

0. Before picking work, run the previous-run check below (the same as Start step 2). Open items of an earlier run are raised first, so a new run never buries them.

1. Read the session notes (`~/projects/wargrid-private/docs/session-notes.md`: Next action, Deferred experiments and research) and [packages](packages.md). Offer two or three candidates ranked by `AGENTS.md` [How a package runs](../AGENTS.md#how-a-package-runs) step 5 (no playtest, no visible window except on the Steam Deck; push only as the working agreement and step 5 allow, so a hardening night pushes its merge); the user picks.
2. Pick one or two small independent backup tasks (research, reruns, tooling) for when the main task ends or parks.
3. Write the task from the package's one page (`AGENTS.md` [How a package runs](../AGENTS.md#how-a-package-runs) step 1; a plan only for work larger than a day) so a coordinator on any model can run it: exact paths, verify commands, stop conditions. A run that ends at an owner look prepares a [War Room](../warroom/README.md) round for it (YAML in `warroom/rounds/`), not a loose page. The coordinator may run on Opus (user, 2026-11-18: the pump night's coordinator ran on Opus despite `/model sonnet`; accepted).
4. Check it for vague steps and missing paths; only a plan gets a fresh Opus (high) readiness review (user, 2026-11-22). When the task refines an outside brief, list the brief's goals and deliverables and keep each or record why it does not fit; the final gate review runs against the brief, not only against the handoff (adopted by the user 2026-12-12, memory notes round; the 2026-11-08 performance spike lost "propose revised thresholds" in refinement, and reviews against the refined handoff did not notice).
5. The night runs in auto mode under the day's rules ([working agreement](../AGENTS.md#working-agreement)); `~/projects/wargrid-overnight-work/night-settings.json` adds only `denyInsteadOfPrompting` and the extra directories. Add a directory the run needs there yourself, and drop entries whose path no longer exists (user, 2026-12-07). Offscreen captures use the commands under [Offscreen captures](guide/13-testing-and-tooling.md#offscreen-captures) with `godot --path game`, `--audio-driver Dummy`, rendered to files only (user, 2026-11-22).
6. Write the handoff to `~/projects/wargrid-private/docs/<task>-prompt.txt`: the task and its one page or plan, the backups in order, the run's ledger path (resume record, rulings, morning summary beside it), run-specific rules, the deliverable and stops (`AGENTS.md` [How a package runs](../AGENTS.md#how-a-package-runs) step 6), and the start line:

   ```text
   claude --model <model> --effort <level> --remote-control --settings ~/projects/wargrid-overnight-work/night-settings.json --permission-mode auto
   /start-night-run ~/projects/wargrid-private/docs/<task>-prompt.txt
   ```

7. Commit the repository changes this preparation made (pre-authorized, user 2026-11-12); a branch may be pushed; `main` as the [working agreement](../AGENTS.md#working-agreement) allows (user, 2026-12-07, replacing "`main` never" of 2026-11-28).
8. End with the start line to paste, always with the coordinator's model and effort spelled out (default `--model claude-opus-5-5 --effort high`; user, 2026-11-27).

## Start

Runs at the PC, in the session started with the handoff's start line, inside the run's own worktree. Never dispatch a writer from `claude agents` (agent view): its sessions branch from a fresh `origin/main` and are told to commit and push without asking; only background (`/bg`) a session already in its worktree and watch it there (user, 2026-11-16).

1. The argument is the handoff path. Missing or unreadable: say so and stop.
2. Previous-run check (user, 2026-11-15): every `morning-summary.md` under `~/projects/wargrid-overnight-work/*/` needs an Investigations entry in the session notes (add missing ones as open, see [kickoff](kickoff.md)); list each open one with its morning items; they do not block the run (user, 2026-11-22). Also list unresolved gates of Pending user action that name a branch, push or deploy the run could touch.
3. `ps -o args= -p $PPID` must contain `--remote-control` and `night-settings.json`. If either is missing, name it, print the handoff's start line and stop. A hybrid start (attended settings first) only when the handoff says so.
4. `pgrep -fl 'godot|generalszh'`: list processes of other sessions, never kill them. Tick-based work continues; stop only if the handoff runs benchmarks. Over ssh (Deck, Raspberry Pi) `pgrep -f NAME` matches its own remote shell, so write `pgrep -f '[N]AME'` (wrongly skipped a Deck rerun twice).
5. Keep the host awake: `caffeinate -ims -w $PPID` with `run_in_background` (system awake, display may sleep; other tools' assertions are harmless). A rendered step on the Mac runs only when the handoff carries the owner's yes for it, and then under `caffeinate -dims`: rendered rows were only ever validated on a lit, unlocked display (a rendered benchmark under display sleep was never measured). Report the `pmset -g assertions` lines that keep the display on.
6. Post the Task / What / Status table, then coordinate under the rules below and the handoff.

## Coordinator rules

- **Coordinator** (the main session) reads only `AGENTS.md`, the handoff and the resume record. It never reads suite logs, diffs or task bodies.
- **One fresh subagent per task** (model per the handoff's routing). Its brief names paths, not content: the resume record and the task's heading in the one page or plan. It runs session start steps 1–4 of the [milestone prompt](milestone-prompt.md), does the task test-first, runs lint and warnings, updates the resume record and verification rows, and returns at most ten lines: `GREEN` with counts, exit, marker and changed paths, or `BLOCKED` with the question, the options and its recommendation. It never commits.
- **After `GREEN`** the coordinator checks `git status --short` against the reported paths, gets the per-task review a simulation, netplay, `relay/`, `protocol/`, input or HUD diff needs, makes the local commit if the handoff pre-authorizes it, and dispatches the next task.
- **Diagnose before asking.** Before asking a question that a default or a rule can decide, dispatch an Opus (high) agent to diagnose and recommend (G3.5: five phone questions in 30 minutes). Ask only for what stays a real choice, with the diagnosis and options.
- **Questions may go unanswered overnight** (user, 2026-11-12). `AskUserQuestion` blocks until answered, so a night run never calls it. Instead send a `PushNotification` with the question, the options and the choice taken, write it to the ledger, and keep working: a reversible choice takes the recommended option as `Ruling: <what> — <why> — <cost if wrong>`; an irreversible one parks the task and the run takes the next backup. A reply sent to the session overrides the ruling; continue a blocked subagent with `SendMessage` so its context is kept.
- **Stop conditions are never ruled on.** The [milestone prompt](milestone-prompt.md#stop-conditions) stop conditions (budget exceeded, assertion weakened, contract change, pinned outcome change) park the task for the user; the run takes the next backup.
- **Unblock once.** On any block (parked task, busy port, failed step), dispatch one fresh Opus (high) agent to diagnose and find a legitimate way around it before parking; once per block (user, 2026-11-19). On a stop condition it may only search the handoff and recorded decisions for an existing approval, never rule or loosen anything (user, 2026-11-20).
- **Backups.** When the main task ends, parks or reaches its stop gate, take the handoff's backups in order.
- **No leftovers.** A subagent stops every loop or watcher it started before it returns; after each task the coordinator checks `pgrep -fl 'godot|generalszh'` and closes what the run started with `TaskStop` on its own background task (no `kill` at night, user 2026-11-19; the night settings no longer enforce it, Prepare step 5), never another session's processes.
- **Long commands.** Every suite, benchmark, netplay, lint and parity call passes `timeout: 600000`; the benchmark gate takes about 7 min on a branch that touches `game/` (it adds a pair step), so run it alone. Anything longer runs in the background; wait only for the completion notification or a `Monitor` with an until-loop, never `sleep N; cat`.
- **Opus work stays on Opus.** Plan or outline expansion, diagnosis and gate reviews go to an Opus (high) subagent even when the coordinator runs on Sonnet.
- **Task size.** The handoff splits a task known to be big into short subagents (docs, gate run and benchmark apart): cost grows with requests times context (user, 2026-11-17, after night 7).
- **Reviews** follow `AGENTS.md` [How a package runs](../AGENTS.md#how-a-package-runs) step 3.
- **Compaction.** If the coordinator compacts, it writes the resume record and ends; the user starts it again. The record is the handoff; the conversation is not.

## Harness notes (Claude Code)

Traps of one agent product's permission and tool setup; another product needs the same care only where it has the same mechanism.

- **Literal command forms (only under rule-based permissions).** Until 2026-12-07 nights ran under deny and ask rules that match the command text: no `~` or `$VAR` expansion, nothing inside a script, and a refused command is never retried in another spelling. The night settings carry no command rules now (Prepare step 5), so this matters only if such rules return.
- **Scripts across agents.** A multi-step job goes into a script: a designer agent writes it, the coordinator reads it in full, a runner agent runs it unchanged, and any edit goes back for a fresh read.
- **Waits in subagents.** A subagent gets no completion notice and its turn ends when it stops calling tools: any wait inside one is a blocking loop with a deadline, and its report is written before it returns.

## Morning

The run ends with a final message and a morning summary file beside its ledger: results, every ruling with its cost, what waits for the user, and the run's processed-token total from `python3 tools/session_usage.py` on the coordinator and subagent session files, so workflow changes can be compared night to night (user, 2026-11-16). `/kickoff` asks the open choices as a questionnaire.
