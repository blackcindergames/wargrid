# SB6 Decision rows: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Status:** Proposed (revision 1, 2026-11-29) for the night lane. Approval does not start implementation; the run starts from its handoff (private), after the owner answers "For the owner" 1 to 7.

**Goal:** One verdict, GO, PARK or DROP, for the simulation worker thread, from interleaved Steam Deck Firefox rows on one build, judged by the spec's go rule with the owner's limits, plus the report-only rows the GO needs (Mac no-harm, native Deck, release Web fault probe).

**Architecture:** No new runtime system. The merged match bench (`match_bench.gd`, `match_bench_screen.gd`, `bench_loads.gd`) gains the Web page half (query arguments, POST to the existing `tools/serve_web_bench.py` collector), an automatic-quality arm and a fault probe; `tools/worker_ab.py` gains the guards whose limits the owner sets; the Deck runs pages over SSH as the SB5a Task 13 rider and the sb5b night's Deck baseline did. The four SB6 pump riders land beside it.

**Tech Stack:** Godot 4.7.2 typed GDScript, Web exports (threads and no-threads templates), Python 3 (`worker_ab.py`, `serve_web_bench.py`), Firefox flatpak on the Deck, `systemd-run --user` jobs over SSH.

**Spec:** [SB6 row and go rule](../specs/2026-11-15-sim-boundary-design.md#package-cut) (the SB6 row), [critique review](../../reference/design-answers-2026-11-08.md#sim-boundary-critique-review-user-2026-11-18), [low-end decisions](../../reference/design-answers-2026-11-08.md#low-end-report-loose-ends-user-2026-11-20), [SB5b plan Task 5](2026-11-25-sim-boundary-sb5b.md) (the Web bench and release fault probe it handed to SB6), [verification SB5a and SB5b](../../reference/sim-boundary-verification.md#sb5a). Research input (private): `sb6-protocol-sketch-2026-11-25.md` (run matrix, schema, Deck steps).

## Labels

- **[owner]** a dated scope or gate decision. **[proposed]** an implementation choice, reversible on the owner's word. **[probe]** needs an observation from a real export, browser or Deck; an empty row stays open.

## Target revision

Inspected `main` `38dde7f8` (SB5b squash `2871d40e` in it). As built there:

- `match_bench.gd` reads only `OS.get_cmdline_user_args()`; it has no Web query path, no POST, no `UA` line and no `quality=auto` (SB5a Task 12 dropped the Deck patch's auto pick; `auto_pick_p95_ms` is always null).
- `match_bench_screen.gd` `_bench_result` ends `result.merged(_queue_rows())`. `merged` does not overwrite, so `queue_stats()`'s Web handshake `start_ms` (SB5b Task 4) is dropped behind the frame-start summary of the same name; `start_frames` survives.
- `game/export_presets.cfg` has no `Web Match Bench` preset and `project.godot` no `run/main_scene.wargrid_match_bench`. The sb5b night's Deck baseline ran scratch exports from a patched tree outside the repository (`~/projects/wargrid-overnight-work/sb5a-night/logs/closeout/deck/tree`, private), whose diff (presets `Web Match Bench NT` and `Web Match Bench T`, the feature override, `_emit` and the POST) is the model for Task 2.
- `worker_ab.py` has `--max-refusal-share`, `--min-worst-pace`, `--tick-rate-tolerance` (all unset by default); no limit on `refusal_streak_max`, no job p99 limit, no hard 29.7 floor (printed as a reference only), no cap-3 refuter line; it groups by `(load, export, arm)` and needs one `build` per load.
- `sim_pump.gd`: `MAX_QUEUED = 3`, `WAIT_MSEC = 5000`, a test-only cap seam `_cap_test`; `queue_stats()` keys as in the sketch plus `start_frames`, `start_ms`.

Task 1 re-takes these on the run's base and records the SHA.

## One page

- **What the owner will notice.** A verdict line `VERDICT GO|PARK|DROP` (or `NO VERDICT` with reasons) from the Deck rows, a table per quality, and the report-only rows beside it, in the verification note; on GO a separate plan for the day release that turns the worker on.
- **What would refute a GO.** On `team` or `skirmish3v3`, the worker's `cpu_ms.p95` gain over either inline arm is not more than twice the larger run range, or any guard fails on a worker run; unequal digests or a missing field make the rows invalid.
- **Existing data first.** The sb5b night's Deck baseline (team at tick 10200, quality high, 3 runs per arm, digests equal) already shows the shape: no-threads inline cpu p95 34.00 ms, threads inline 35.62 ms, threads worker 18.46 ms; missed share 0.489, 0.643, 0.0002. It is not re-run: it is a different build, so `worker_ab.py` cannot mix it with SB6 rows, and Task 8 uses it as the drift check.
- **First evidence (headless).** Task 6: both arms of the new bench run headless on the Mac on `team`, `WORKER BENCH DONE`, equal digests in `worker_ab.py report`.
- **Out.** The day release that turns the worker on, the desktop default and F62's owed desktop items (a `template_release` probe, Linux and Windows probes, the relay's reaction to the missing close frame); a cap-2 queue seam unless the refuter trips (For the owner 2); `bot decision` and `defence scan` job tags; hidden-tab rows; the `run_profile.gd` loop bound unless the owner rules it in (For the owner 7); any change under `game/scripts/simulation/`, `game/scripts/net/`, `relay/`, `protocol/` or `game/scripts/presentation/`.

## Global Constraints

- **[owner, 2026-11-20]** SB6's Deck rows run over SSH without the owner, windowed in the Deck's desktop session; this overrides the spec row's "attended". The Deck address is only in the private notes (`deck-address.txt`, private); tracked files say "the Deck over SSH".
- **[owner, 2026-11-28]** The simulation worker is on by default in the Web build (`SimSettings.load_worker` reads a missing key as on); desktop stays off until F62's probes. Bench arms are forced per run (`force_mode_for_test`), so the default does not decide an arm.
- **[owner, 2026-11-18]** PARK or DROP: production stays on the no-threads Web build, the flag code stays and CI keeps the suite under the flag. GO: the worker on by default on desktop builds too, re-measured at the P6 and fog gates and at P9.
- **[owner, 2026-11-27]** The team load starts at tick 10200 (window 10500 to 12300) and requires shots, deaths and bot commands above 0.
- **[owner, 2026-11-22]** D3 and D4: the Deck real-scene goal row is the match bench page in Deck Firefox at team load; per-frame CPU p95 at most 16.7 ms, p99 at most 33.3 ms, at least 57 frames per second, at most one long frame per second.
- Every run is 300 warm-up plus 1800 measured ticks with the scripted input track (a move every 60 ticks, a build every 600); offline rows use the 300-tick digest; the online cadence (digest every 30) is its own row.
- Simulation code is untouched ([determinism rules](../../reference/determinism-rules.md)); new tests use only the [simulation interface](../../reference/sim-interface.md); a new pump seam beyond the existing test seams is a stop.
- Suite, benchmark, netplay, fault, lint and parity calls pass Bash `timeout: 600000`; quiet logs to files, judged by exit code and final marker.
- No window on the Mac without the owner's yes (Task 9 batches them); no `sh tools/run_game.sh` at night.

## Model routing and reviews

| Task | Builder | Effort | Per-task review |
|---|---|---|---|
| 1 Entry checks and the name map | Sonnet | medium | none |
| 2 Web bench pages | Sonnet | high | none (debug tooling) |
| 3 `worker_ab.py` guards | Sonnet | high | none |
| 4 Release fault probe | Sonnet | high | Opus high (pump failure paths) |
| 5 Pump riders | Sonnet | high | Opus high (concurrency) |
| 6 Exports, smoke, Deck job script | Sonnet | low | none |
| 7 Deck rows over SSH | Sonnet | low (runs and digests the output) | none |
| 8 Verdict and evidence | coordinator, Opus | high | none |
| 9 Attended batch | coordinator with the owner | - | - |
| 10 Harden and the GO ask | coordinator, Opus | high | gate reviews below |

A block or a failed diagnosis goes to one Opus high unblock attempt. Gate (Task 10): one fresh Opus high whole-branch review whose brief names, per new test, the production change that makes it fail (an empty or one-line report is a failed review and gets a narrower second one); Gemini 4 Neon (high) through `agy` as the second gate reviewer, because the branch touches the pump (skip and say so when `agy` is missing or out of quota). No player-experience pass: no UI, HUD, control or player-facing text changes (bench output only); a task that ends up touching one adds it.

## Decided for you

1. **[proposed] The sb5b baseline is the drift check, not a row.** `worker_ab.py` rejects more than one `build` per load, so SB6 measures its own `team` rows on its build. If SB6's threads-worker team `cpu_ms.p95` at the quality the baseline used differs from 18.46 ms by more than twice the larger run range, Task 8 stops and reports before any verdict.
2. **[proposed] One verdict per quality.** Pages at `quality=auto` and `quality=low` go to separate result folders and `decide` runs once per folder. If every `auto` page reports `quality_used=low`, the `low` job is skipped and the `auto` rows stand for both.
3. **[proposed] Stress loads at one quality.** `hordes300` and `late_game_3v3` run at `quality=auto` only, 2 runs per arm (the PARK test needs only their range).
4. **[proposed] Memory, honestly named.** In place of the sketch's `wasm_mem_mb`, the row gets `mem_static_mb` (`OS.get_static_memory_usage()` at the window start and end) and `mem_peak_mb` (`OS.get_static_memory_peak_usage()`), Godot's own allocations, on every platform. The rematch question is one page per run index on `team` (Task 7 Job C), report-only.
5. **[proposed] No hidden-tab rows.** The Deck pages stay in front; `hidden_fps` and `hidden_tps` are out.
6. **[proposed] The Deck job script stays private** in the run directory (`~/projects/wargrid-overnight-work/sb6-night/deck/`), copied from the close-out script with only the folder, query strings and port changed; its isolation grep already accepts `1` or `true`.
7. **[proposed] Native Deck rows** use a new `Linux Match Bench` preset (release template with the `wargrid_match_bench` feature), so they measure a release build, not the editor binary SB5a's rider had to use; report-only, they feed the performance direction (For the owner 3).
8. **[proposed] The online cadence row is report-only** (`worker_ab.py report`), because the go rule names `team` and `skirmish3v3` offline.
9. **[proposed] F34** (one tick in 150 never shown at 30 fps or slower) is named in the SB6 notes so its judder is not read as a worker gain or loss.

## Owner gates

- **G1, before Task 3's limits are used (Task 8):** answers to For the owner 1 to 7. Without them Tasks 1 to 7 still run; Task 8 prints `decide` with the guards unset and reports "limits pending", never a verdict.
- **G2, Task 9:** one yes for the batch of visible windows on the Mac (Mac Firefox and native rows, Safari and Chromium report rows) and the attended looks: offline placement with the worker on (spec row) and the D14 look on the Deck (visible judder, input feel, Game Mode, the 60 Hz panel, audio under load). D14 placed that look before SB6; this plan proposes it before the GO, not before Task 7, since it cannot change a Deck number **[proposed]**.
- **G3, Task 9:** the mixed online match, one Web peer on `test` (worker on by default) against one desktop peer (inline), from the next friend session; the playtest headers name both modes and no desync is reported.
- **G4, Task 10:** the GO decision itself, with D13 and D17 (whether Gaming Mode can set the OLED panel to 60 Hz and whether its limiter applies to Firefox) and the performance direction (native Deck target plus threads, 30 fps as the browser floor, decided with SB6's native and browser rows).
- **G5, Task 10:** the `DECK_NOTE` sentence in `tools/perf_chart.py` and the Deck rows in `docs/reference/perf-history.csv`, owed since 2026-11-22: Task 8 drafts both from SB6's worker team rows; the owner approves the wording.
- **G6:** merge to `main`, its push and any deploy.

## Review Focus

1. **A worker arm that silently ran inline.** A Web page whose pump fell back (`sim_mode` `inline-fallback`) or whose page was not isolated must invalidate its worker record, never count as a worker win or loss. Pinned in Task 3 (`test_web_record_validity`).
2. **The Web handshake lost behind a name clash.** `start_ms` is both the frame-start summary and the handshake; the row must carry both. Pinned in Task 2 (`test_sb6_bench_row_keeps_handshake`).
3. **A page that never posts.** A Firefox page that hangs or crashes leaves no `web-*.log`; the job must time out per page and name it, and `decide` must say `NO VERDICT` for the missing runs, not judge on fewer. Covered by the existing `run_requirements` (needs 3 or 2 runs) and the job's 900 s page bound (Task 6, Task 7 Step 2).
4. **Fault injection reaching a shipping build.** `fault=` must be refused outside the bench preset and editor builds. Pinned in Task 4 (`test_sb6_fault_param_refused_without_bench_feature`).
5. **Load on the Deck during a row.** A busy Deck skews a row without failing it; every page records `acad`, load and governor, and Task 8 tags rows from a page that started at load above 1.0.

## Files

- Bench — `game/scripts/debug/match_bench.gd`, `game/scripts/debug/match_bench_screen.gd`, `game/project.godot` (one feature line), `game/export_presets.cfg` (three presets), `game/tests/test_sim_pump.gd` (bench cases live there), `game/tests/test_map.gd` (preset count and notice checks MP5/MP9).
- Fault probe — `game/scripts/debug/bench_faults.gd` (new) and, only if the bench needs them, the two fault subclasses moved from `game/tests/pump_faults.gd` into `game/scripts/debug/` with `pump_faults.gd` preloading them (no copy).
- Extractor — `tools/worker_ab.py`, `tools/test_worker_ab.py`. `tools/serve_web_bench.py` unchanged.
- Pump riders — `game/scripts/match/sim_pump.gd`, `game/scripts/match/offline_driver.gd` (the `job.bots` copy), tests in `game/tests/test_sim_pump.gd`.
- Evidence — `docs/reference/sim-boundary-verification.md` (new `## SB6`), `docs/STATUS.md` (one line, then `python3 tools/roadmap.py`), guide chapters [12](../../guide/12-performance-and-platforms.md) and [13](../../guide/13-testing-and-tooling.md) (content and `Checked against` footers), [performance ledger](../../reference/performance.md) (the Deck goal row), [sim interface](../../reference/sim-interface.md) only if Task 5 changes a stated rule.
- Private, outside the repository — `~/projects/wargrid-overnight-work/sb6-night/` (logs, `deck/deck-job.sh`, Deck results).

---

### Task 1: Entry checks and the name map (Sonnet, medium)

**Files:** Modify: `docs/reference/sim-boundary-verification.md` (new `## SB6` with a resume record).

- [ ] **Step 1: Base.** `git rev-parse HEAD` on branch `sim-boundary-sb6` from `main`; `sh tools/run_worker_digests.sh > t1-digests.log 2>&1; echo "exit=$?"`. Expected: exit 0, `WORKER DIGESTS MATCHED 4`. Baseline `sh tools/run_tests.sh` expected exit 0, `FAILURES 0`.
- [ ] **Step 2: Name map.** For every field the go rule and the sketch name, `rg -n '<name>' game/scripts/debug game/scripts/match/sim_pump.gd tools/worker_ab.py` and record where it is emitted and read: `cpu_ms`, `missed_share`, `tick_rate`, `pace_worst_2s_tps`, `room_refusals`, `posts_attempted`, `refusal_streak_max`, `depth_at_cap_share`, `queue_cap`, `age_ms`, `job_ms`, `handoff_ms`, `main_wait_max_ms`, `start_frames`, `start_ms`, `scripted_inputs`, `isolated`, `build`, `sim_mode`, `online_cadence`, `quality_used`, `long_per_s`, `frames_per_s`. Expected: every name found, `start_ms` noted as the clash of Target revision. A missing name is a stop for the plan, not a builder fix.
- [ ] **Step 3: Templates and tools.** Both 4.7.2 Web templates (`web_release.zip` with threads, `web_nothreads_release.zip`) and the Linux release template are in the local export-templates directory. Expected: all three present; else park Tasks 6 and 7.
- [ ] **Step 4: GO prerequisites from SB5b.** `sed -n '/^## SB5b/,$p' docs/reference/sim-boundary-verification.md | rg -c 'Pending|Fail'`. Expected: a count; record it. Any non-zero row is a GO prerequisite for G4, not a stop.
- [ ] **Step 5: Commit** the `## SB6` section (branch commits need no approval).

### Task 2: Web bench pages (Sonnet, high)

**Files:** Modify `game/scripts/debug/match_bench.gd`, `game/scripts/debug/match_bench_screen.gd`, `game/project.godot`, `game/export_presets.cfg`; Test `game/tests/test_sim_pump.gd`, `game/tests/test_map.gd`.

**Interfaces — Produces:**
- `static func parse_pairs(pairs: PackedStringArray) -> Dictionary` in `match_bench.gd`: today's `_params()` defaults and key aliases, from `key=value` pairs; `_params()` feeds it `location.search` split on `&` on Web and the user arguments (without `--`) elsewhere. New keys: `quality` accepts `high`, `low`, `auto`; `fault` (Task 4) defaults to `""`.
- The `WORKER RUN` row gains `start_handshake_frames`, `start_handshake_ms` (from `queue_stats()` `start_frames`, `start_ms`), `mem_static_mb`, `mem_peak_mb`, and keeps `start_ms` as the frame-start summary.
- On Web, `_finish` posts every emitted line plus `cross_origin_isolated=<0|1>` and `UA <navigator.userAgent>` to `location.origin + "/result"` and does not quit; elsewhere it quits through `SimPump.finish_quit` as now.
- Presets `Web Match Bench NT` (`variant/thread_support=false`), `Web Match Bench T` (`true`), `Linux Match Bench`, each `custom_features="wargrid_match_bench"`, include filter with the notices and `build_commit.txt` like `Web Bench`; `project.godot` `run/main_scene.wargrid_match_bench="res://scenes/match_bench.tscn"`.

- [ ] **Step 1: Write the failing tests** in `test_sim_pump.gd`:
  - `test_sb6_bench_params`: `parse_pairs(["driver=worker", "load=team", "quality=auto"])` gives `driver == "worker"`, `load == "team"`, `quality == "auto"`, `deadline == 3000`; the `deadline-s` and `online-cadence` aliases map as today; an unknown key is ignored.
  - `test_sb6_bench_row_keeps_handshake`: a bench result from a worker pump whose `queue_stats()` reports `start_frames == 3`, `start_ms == 99.0` has `start_handshake_frames == 3`, `start_handshake_ms == 99.0`, and `start_ms` is a dictionary with key `p95`; `mem_static_mb > 0` and `mem_peak_mb >= mem_static_mb`.
  - `test_sb6_bench_auto_quality`: a headless `quality=auto` run reports `quality_param == "auto"`, `quality_used` in `["high", "low"]`, `auto_pick_p95_ms` not null.
  - In `test_map.gd`, raise the MP5 preset count by three and extend the notice check to the three presets.
- [ ] **Step 2: Run** `WARGRID_TEST_ONLY=test_sb6_bench sh tools/run_tests.sh > t2-red.log 2>&1; echo "exit=$?"`. Expected: exit 1, named FAILs in all three cases.
- [ ] **Step 3: Implement** the Interfaces above. Port the scratch tree's diff (Target revision) for presets, the feature line, `_emit` and the POST; port the auto pick from the Deck harness patch (`~/projects/wargrid-overnight-work/deck-main-2026-11-22/harness-main.patch`, private: `AUTO_PROFILE`, `_auto_pick`, the `QUALITY` line), keeping its bench-only settings file so `auto` never reads or writes a player's settings. Rename by explicit keys in `_queue_rows()`, not by flipping `merged` to overwrite.
- [ ] **Step 4: Run** the same command, then `python3 -I tools/test_deploy_web.py` and `WARGRID_TEST_ONLY=test_map sh tools/run_tests.sh`. Expected: exit 0 and `FAILURES 0` for both suites; `test_deploy_web.py` `OK` (the pairing check must not count the bench presets as deploy targets; if it does, that is a stop: the deploy pairing is SB5b's contract).
- [ ] **Step 5: Commit.**

### Task 3: `worker_ab.py` guards for the go rule (Sonnet, high)

**Files:** Modify `tools/worker_ab.py`; Test `tools/test_worker_ab.py`.

**Interfaces — Produces:** new options, unset by default and printed `unset` like the others:
- `--max-refusal-streak N` (worker `refusal_streak_max`, median per arm, at most N);
- `--max-job-p99 MS` (worker `job_ms.p99`, median per arm, below MS, on `team`, `skirmish3v3` and, when present, `late_game_3v3`; a failure on `late_game_3v3` blocks GO only);
- the tick-rate floor becomes `max(base_median - tolerance, 29.7)` whenever `--tick-rate-tolerance` is set (spec: at least 29.7);
- a `REFUTER cap3` line per load when any worker run has `depth_at_cap_share > 0.01`, printed in both modes; it does not change the verdict (the owner's cap-2 rule decides what follows);
- on Web worker rows (`web` true), validity requires `isolated` true, `build` not `none`, `sim_mode == "worker"`, `start_handshake_ms` present and `mem_static_mb > 0`; a failing row is a problem naming the field (`NO VERDICT`).

- [ ] **Step 1: Write the failing tests:** `test_refusal_streak_guard` (streak 6 against `--max-refusal-streak 5` fails the guard, 5 passes); `test_job_p99_guard` (33.4 against `--max-job-p99 33.3` fails; a `late_game_3v3` failure leaves PARK possible but not GO); `test_tick_rate_floor` (base median 30.0, tolerance 0.5, worker 29.6 fails on the 29.7 floor); `test_cap3_refuter_line` (0.02 prints `REFUTER cap3 team`, 0.01 prints nothing); `test_web_record_validity` (each of: `isolated` false, `build` `none`, `sim_mode` `inline-fallback`, no `start_handshake_ms`, `mem_static_mb` 0, gives `NO VERDICT` naming that field; the unchanged fixture still decides).
- [ ] **Step 2: Run** `python3 -I tools/test_worker_ab.py > t3-red.log 2>&1; echo "exit=$?"`. Expected: exit 1, the five new tests failing.
- [ ] **Step 3: Implement** in `compare`, `validity` and `_parser`; keep one line format and the existing guard text style.
- [ ] **Step 4: Run** `python3 -I tools/test_worker_ab.py` then `sh tools/run_python_checks.sh`. Expected: `OK`; `PYTHON TESTS PASSED`, exit 0.
- [ ] **Step 5: Commit.**

### Task 4: Release fault probe in the bench (Sonnet, high; Opus high review)

**Files:** Create `game/scripts/debug/bench_faults.gd`; Modify `game/scripts/debug/match_bench.gd`; possibly move the fault subclasses out of `game/tests/pump_faults.gd` (Files); Test `game/tests/test_sim_pump.gd`.

**Interfaces — Consumes:** `parse_pairs` (`fault` key) from Task 2. **Produces:** `fault=owner_thread|stall|dead_worker|script_error` on a worker run injects that cause once, 2 s into the window, and prints `FAULT PROBE <cause> <ms> <pass|fail>`, where `ms` is the wall time from injection to the pump's `failure()` text turning non-empty (for `script_error`, to the end of the run). Expected outcome per cause: `owner_thread`, `stall`, `dead_worker` fail the pump with the reason `run_pump_faults.sh` already checks for that cause, and the match ends; `script_error` in a release build expects no `fault` failure and a finished run (the `PumpLogger` is debug-only), in a debug build a `fault` failure. Then `WORKER BENCH DONE` (the probe is the result; no `WORKER RUN` judging).

- [ ] **Step 1: Write the failing tests:** `test_sb6_fault_param_refused_without_bench_feature` (with neither the `wargrid_match_bench` nor the `editor` feature reported by an injected feature check, `fault=stall` ends `WORKER BENCH FAILED fault probes need the bench build`); `test_sb6_fault_probe_causes` (worker forced with `SimPump.force_mode_for_test("worker")` so both suites run it, `skirmish3v3`, each cause: one `FAULT PROBE <cause>` line ending `pass`).
- [ ] **Step 2: Run** `WARGRID_SIM_THREAD=1 WARGRID_TEST_ONLY=test_sb6_fault sh tools/run_tests.sh > t4-red.log 2>&1; echo "exit=$?"`. Expected: exit 1, named FAILs.
- [ ] **Step 3: Implement** with the seams `pump_faults.gd` already uses (read it first); a new production seam in `sim_pump.gd` is a stop.
- [ ] **Step 4: Run** the same command, then headless per cause `WARGRID_SIM_THREAD=1 "${GODOT_BIN:-godot}" --headless --path game res://scenes/match_bench.tscn -- --driver=worker --load=skirmish3v3 --fault=<cause> > t4-<cause>.log 2>&1` (background, bounded at 300 s). Expected: `FAULT PROBE <cause> <ms> pass` in each log; `sh tools/run_pump_faults.sh` still `PUMP FAULTS PASSED 12`.
- [ ] **Step 5: Mutation.** Make `dead_worker` inject nothing; expected `FAULT PROBE dead_worker ... fail`. Revert with an asserted replacement, `git diff --exit-code -- game/scripts/debug/bench_faults.gd` exit 0.
- [ ] **Step 6: Opus high review** of the task diff, one fix round; **commit.**

### Task 5: SB6 pump riders (Sonnet, high; Opus high review)

The four SB5b Task 1 later items (STATUS night 6 rider, user, 2026-11-28). **Files:** Modify `game/scripts/match/sim_pump.gd`, `game/scripts/match/offline_driver.gd`; Test `game/tests/test_sim_pump.gd`.

- [ ] **Step 1: Write the failing tests:**
  - `test_sb6_job_bots_not_shared`: after one offline post, changing the driver's `bots` leaves the posted job's `bots` unchanged (red today: `job.bots = bots` shares the array).
  - `test_sb6_watch_joins_dead_thread`: after the dead-worker fault, the pump's thread is joined and counted out (`live_workers()` back to the count before the start), not left abandoned.
  - `test_sb6_lock_release_invariant`: in a debug build, a publish that leaves the accepted count above the effective cap (forced through `_cap_test`) raises the invariant error the SB5a plan's Capacity section names (count of unpublished accepted jobs at most the cap, the running job counted).
  - The `_wait_gate` read under the queue mutex is a test-seam race with no observable red from outside (as SB5a's lock-proof known limit); it gets a code-read check in the review, not a test.
- [ ] **Step 2: Run** `WARGRID_TEST_ONLY=test_sb6_ sh tools/run_tests.sh > t5-red.log 2>&1; echo "exit=$?"` and the same with `WARGRID_SIM_THREAD=1`. Expected: exit 1, the three new cases failing.
- [ ] **Step 3: Implement:** `job.bots = bots.duplicate()`; `_watch` calls `wait_to_finish()` only on a thread that is no longer alive; the debug-only invariant check where the queue mutex is released after a publish; `_wait_gate` reads `_gate` under the mutex.
- [ ] **Step 4: Run** both modes of Step 2, then `sh tools/run_pump_faults.sh` and `sh tools/run_worker_digests.sh`. Expected: `FAILURES 0` both modes, worker run `SIM PUMPS LIVE 0`; `PUMP FAULTS PASSED 12`; `WORKER DIGESTS MATCHED 4`.
- [ ] **Step 5: Opus high review**, one fix round; **commit.**

### Task 6: Exports, local smoke and the Deck job script (Sonnet, low)

- [ ] **Step 1: Export** `sh tools/export_build.sh 'Web Match Bench NT' build/sb6/web-nt/index.html`, `sh tools/export_build.sh 'Web Match Bench T' build/sb6/web-t/index.html`, `sh tools/export_build.sh 'Linux Match Bench' build/sb6/linux/wargrid_bench.x86_64`, each to its own log. Expected: exit 0 each; `rg -l 'GODOT_THREADS_ENABLED = true' build/sb6/web-t` lists a file and the same for `= false` in `build/sb6/web-nt`; each folder has `build_commit.txt` naming `HEAD`.
- [ ] **Step 2: Headless smoke on the Mac** (first evidence): `"${GODOT_BIN:-godot}" --headless --path game res://scenes/match_bench.tscn -- --driver=<arm> --load=team > sb6-smoke-<arm>-bench.log` for `inline` and `worker`, then `python3 -I tools/worker_ab.py report sb6-smoke-*-bench.log`. Expected: `WORKER BENCH DONE` in both, `DIGESTS EQUAL team`, `AB DONE`.
- [ ] **Step 3: Job script.** Copy `~/projects/wargrid-overnight-work/sb5a-night/logs/closeout/deck/deck-job.sh` to `~/projects/wargrid-overnight-work/sb6-night/deck/deck-job.sh`; change only `B=$HOME/wargrid-sb6`, the unit prefix `wgc-` to `sb6-`, the page list (Task 7) and a `native()` page that starts `build/sb6/linux` windowed (`DISPLAY=:0`, `WAYLAND_DISPLAY=wayland-0`) with `-- --driver=<arm> --load=<load>` and waits for the same markers. `sh -n` on it exits 0.
- [ ] **Step 4:** Record export SHAs and the job script's SHA-256 in `## SB6`; **commit** the note.

### Task 7: Deck rows over SSH (Sonnet, low; the coordinator judges)

One job at a time, each a `systemd-run --user` unit under `systemd-inhibit` in the Deck's desktop session, never two Godot or Firefox jobs at once. The address comes from the private notes; commands below write it as `deck@"$DECK"`.

- [ ] **Step 1: Preflight.** `ssh -o BatchMode=yes -o ConnectTimeout=10 deck@"$DECK" 'cat /sys/class/power_supply/ACAD/online; cut -d" " -f1-3 /proc/loadavg; flatpak info org.mozilla.firefox | grep Version'`. Expected: `1`, 1-minute load below 1.0, a Firefox version (record it). Else wait up to 30 min, then park Task 7.
- [ ] **Step 2: Stage** one folder `~/wargrid-sb6/` on the Deck by `scp`: `web-nt/`, `web-t/`, `linux/`, `tools/serve_web_bench.py`, `deck-job.sh`.
- [ ] **Step 3: Jobs**, pages interleaved per run index (`nt-inline-i`, `t-inline-i`, `t-worker-i`), per page a fresh Firefox profile, the server on Deck localhost, 900 s page bound, 20 s cooldown, `edges.txt` with `acad`, load and governor:
  - **Job A** (`quality=auto`): `team` and `skirmish3v3`, 3 arms x 3 runs; `team&online_cadence=on`, 3 arms x 3 runs. 27 pages.
  - **Job B** (`quality=low`): the same 27 pages; skipped per Decided 2.
  - **Job C:** `hordes300` and `late_game_3v3` at `quality=auto`, 3 arms x 2 runs (12 pages); `t-worker` fault pages `fault=owner_thread`, `stall`, `dead_worker`, `script_error` on `skirmish3v3`, one each, at least 1 s apart (4 pages); three `t-worker` `team` pages in a row for the memory rows (3 pages).
  - **Job D:** native `Linux Match Bench`, `team` and `skirmish3v3`, `inline` and `worker`, 3 runs each (12 runs).
  Estimate (not measured): about 2.5 min per page from the sb5b night (10 pages in 27 min), so A and B about 70 min each, C 50 min, D 30 min.
- [ ] **Step 4: Per job,** `scp` the logs back to `~/projects/wargrid-overnight-work/sb6-night/deck/<job>/`, then `python3 -I tools/worker_ab.py report <dir>`. Expected: every page has `WORKER BENCH DONE` (fault pages: one `FAULT PROBE ... pass`), `DIGESTS EQUAL` per load, `AB DONE`. A page with `FAILED` or `TIMEOUT` is rerun once at the end of its job; a second failure is recorded and the job continues.
- [ ] **Step 5: Clean up** only `~/wargrid-sb6`, the `sb6-*` units and their profiles (never `~/.local/share/godot`); `ssh ... 'ls ~/wargrid-sb6'` expected to fail.

### Task 8: Verdict and evidence (coordinator, Opus high)

- [ ] **Step 1: Drift check** (Decided 1) against the sb5b baseline; a drift is a stop.
- [ ] **Step 2: Decide** per quality folder: `python3 -I tools/worker_ab.py decide <A dir> <C stress dir> --max-refusal-share <Q1> --min-worst-pace <Q1> --tick-rate-tolerance <Q1> --max-refusal-streak <Q1> --max-job-p99 <Q1>`, the same for B. Expected: `VERDICT GO|PARK|DROP` or `NO VERDICT: <reasons>`, then `AB DONE`. Without G1, the same command without limits, reported as "limits pending".
- [ ] **Step 3: Report-only rows:** `report` on the cadence pages, Job D (native), the memory pages; the fault lines; `REFUTER cap3` lines (a refuter stops before any GO and goes to the owner per For the owner 2); the D4 goal row from the worker `team` pages (cpu p95, p99, `frames_per_s`, `long_per_s` against 16.7, 33.3, 57, 1); `main_wait_max_ms` for For the owner 7; the F34 note.
- [ ] **Step 4: Write** `## SB6` (tree, Firefox version, per-job loads, tables, verdict lines), the ledger row in `docs/reference/performance.md`, and a drafted `DECK_NOTE` sentence plus perf-history rows in the verification note for G5 (not applied to `tools/perf_chart.py` or the CSV). `sh tools/check_public.sh` expected `PUBLIC CHECK PASSED`. **Commit.**

### Task 9: Attended batch (owner, G2 and G3)

- [ ] Mac mini, one approved batch: Mac Firefox pages (3 arms, `team` and `skirmish3v3`, 3 runs) through `serve_web_bench.py` on localhost; native Mac `inline` and `worker` windowed (3 runs each); Safari and Chromium one `t-worker` `skirmish3v3` page each (report-only). `worker_ab.py report` on each; the no-harm bar from For the owner 3 applied in the note.
- [ ] Offline placement with the worker on (spec row) and the D14 Deck look; the owner's words recorded as the evidence.
- [ ] G3's mixed online match from the next friend session. Rows not done stay `Pending`.

### Task 10: Harden and the GO ask (coordinator, Opus high)

- [ ] **Step 1:** `sh tools/run_checks.sh` (`CHECKS PASSED 5`), `sh tools/run_tests.sh` and `WARGRID_SIM_THREAD=1 sh tools/run_tests.sh` (`FAILURES 0`; worker `inline=0`, `SIM PUMPS LIVE 0`), `sh tools/run_worker_digests.sh` (`WORKER DIGESTS MATCHED 4`), `sh tools/run_pump_faults.sh` (`PUMP FAULTS PASSED 12`), `sh tools/run_netplay.sh match` (`NETPLAY PASSED match`), `sh tools/run_conformance.sh` (`CONFORMANCE PASSED <n>`), `PERF_LABEL="Sim boundary SB6" sh tools/run_benchmark.sh` (exit 0, a new row; budgets exceeded are reported, never loosened). Presentation is unchanged, so no rendered rerun; if any task touched it, the rendered rerun joins Task 9's batch.
- [ ] **Step 2:** branch push (allowed on branches), CI on Linux and Windows green, `sh tools/compare_local_traces.sh "$RUN_ID"` (`REPLAYS MATCHED` for every trace).
- [ ] **Step 3:** the gate reviews (Model routing), one fix round; `/ponytail-review` on the diff, cuts applied and re-verified.
- [ ] **Step 4:** guide chapters 12 and 13 and footers, one STATUS line, `python3 tools/roadmap.py`, `sh tools/check_public.sh`. **Commit.**
- [ ] **Step 5:** report the verdict to the owner with G4, G5 and G6 as selector questions. On GO, the day release gets its own plan.

## Stop conditions

Stop and report (no fix by the builder) on: unequal digests between arms or against the Mac headless run; a needed field missing from the landed code (Task 1); a new production seam in `sim_pump.gd` or any diff under `game/scripts/simulation/`, `game/scripts/net/`, `relay/` or `protocol/`; the deploy pairing check counting a bench preset; drift against the sb5b baseline; a `REFUTER cap3` line; an unreachable Deck or one on battery (parks Task 7 only; Tasks 1 to 6 continue); a Firefox update between jobs (record it, rerun the affected job on one version). A task not green after two fix rounds parks and the run takes its handoff backups ([night stop rules](../../night-run.md#coordinator-rules)).

## For the owner

Each needs your answer before Task 8 gives a verdict (G1); none is decided here.

1. **Go-rule limits** (acceptance bars). Values for `refusal_streak_max`, the refused-post share, the `pace_worst_2s_tps` floor and the `tick_rate` tolerance; the job p99 bar (D12, D18); whether GO needs both qualities. **Recommendation:** streak at most 5 frames (about 55 ms at 90 Hz, under a visible hitch); refused share at most 0.01; worst two-second pace at least 28.5 ticks/s (the Mac headless rows were 29.64 to 29.74); tolerance 0.3 under the 29.7 floor; D12 (b) job p99 under 33.3 ms on `team` and `late_game_3v3` as a GO condition, the other diagnostics report-only; D18 (a) no margin inside the GO, the margin for fog, P6 and ground batch A sized as their first measurements land; GO only when both `auto` and `low` give GO.
2. **Cap 3 against cap 2.** The "clearly worse" margin for `age_ms.p95`, and whether cap 2 runs only if cap 3 trips. **Recommendation:** cap 2 only if a `REFUTER cap3` line appears (`depth_at_cap_share` above 1 %); "clearly worse" with the win rule's own test, cap 3's `age_ms.p95` above cap 2's by more than twice the larger run range. The cap-2 seam is then a small follow-up task, not built in advance.
3. **Mac no-harm bar, and native desktop in the gate.** **Recommendation:** on `team` and `skirmish3v3`, the Mac worker's `cpu_ms.p99` and `missed_share` at most the threaded inline median plus the larger range (the Deck guards' rule); native desktop is part of the gate, since a GO flips the desktop default; the native Deck rows stay report-only and feed the performance direction.
4. **Drop the `physics_cap` arm** from SB6 (the spec row lists it; the unattended no-threads Deck arms showed it did not help). **Recommendation:** drop it; the row keeps the `physics_cap` field.
5. **SB5b Task 5 scope.** SB5b merged without it. **Recommendation:** SB6 builds it (Tasks 2 and 4), without the hidden-tab rows (Decided 5).
6. **Visible Deck windows for SB6.** **Recommendation:** one approval for SB6 and its re-measurements at P6, fog and P9, as the 2026-11-20 rule already reads; the address stays in the private notes.
7. **Carried items.** (a) The `run_profile` loop bound (SB5a Owner answers 14): **recommend** leaving `run_profile.gd` out of SB6, which decides from the match bench. (b) The 5 s `WAIT_MSEC` freeze on a slow leave (Owner answers 13): **recommend** keeping 5 s unless a Deck worker row shows `main_wait_max_ms` above 100 ms, then a follow-up. (c) D15 reference Deck: **recommend** (a) the OLED, as measured. (d) D16: **recommend** (b) pull the `_decide` rewrite and the defence index ahead of the GO if the job p99 bar fails on `team` or `late_game_3v3`. (e) At the GO, D13: **recommend** (a) leave the automatic quality pick; D17: **recommend** one forced-60 Hz page in a Deck job before the GO, plus your check of Gaming Mode and its limiter.

## Review disposition

Revision 1 (2026-11-29): written from the private SB6 sketch, re-checked against `main` `38dde7f8`; found the `start_ms` name clash, the missing Web bench presets and auto pick, and the missing streak, job p99 and floor guards. Readiness review pending.
