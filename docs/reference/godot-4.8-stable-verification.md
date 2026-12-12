# Godot 4.8 stable verification

The engine pin moved from 4.8 rc2 (`4.8.rc2.official.5ba7e0ac4`, pinned 2026-12-07) to 4.8 stable (`4.8.stable.official.6b1d9928d`, released 2026-12-10) on branch `godot-4-8-stable` (2026-12-12). The game code did not change; the only test change drops a 4.7 workaround. Raw logs are kept outside the repository (private run folder `godot-48-stable`). Labels below: **verified** (a command ran and its output is quoted), **failed**, **unverified** (not run, with the reason), **n/a**.

## Version inventory

| Component | Before | After | Configured in | Status |
|---|---|---|---|---|
| `godot` on the Mac's `PATH` (agent zsh and fish alike: `/opt/homebrew/bin/godot`, a link to `/Applications/Godot.app`) | 4.8 rc2 until 2026-12-12 11:45 | 4.8 stable | Homebrew cask `godot` (machine-wide, not changed by this task; another project on this Mac already asks for 4.8 stable) | verified: `--version` prints `4.8.stable.official.6b1d9928d`; the binary's SHA-256 equals the one in the release's `Godot_v4.8-stable_macos.arm64.zip` |
| RC2 app for comparisons and rollback | `/Applications/Godot-4.8-rc2.app` | kept | by hand | verified: `4.8.rc2.official.5ba7e0ac4` |
| Mac export templates | folder `4.8.rc2` | folder `4.8.stable` (both kept) | editor template manager | verified: all 36 files equal the release `.tpz` contents by SHA-256 |
| CI engine, Linux and Windows | rc2 archives | `Godot_v4.8-stable_linux.x86_64.zip`, `Godot_v4.8-stable_win64.exe.zip` | `.github/workflows/ci.yml` matrix, cache keyed by archive SHA-256 | verified: CI run (below) |
| CI and release export templates | rc2 `.tpz` | `Godot_v4.8-stable_export_templates.tpz` (`b8469c09…`) | `TEMPLATES_SHA256`, cache key carries it | verified in CI's export jobs |
| Release workflow | rc2 | stable, the same archive as CI's Linux entry | `.github/workflows/release.yml` | unverified: no release in this task; `tools/test_godot_pin.py` checks it equals CI's values |
| Capture image | `wargrid-capture:4.8-rc2`, built by hand | `wargrid-capture:4.8-stable` from `tools/capture/Dockerfile` | tracked Dockerfile, checksum checked in the build | verified: the image's `godot --version` is `4.8.stable.official.6b1d9928d` |
| Cloud VM `wargrid-lab-c4d` | 4.8 rc2 at `~/bin/godot` (private notes, 2026-12-08) | unchanged | by hand | unverified: stopped (TERMINATED), not started for this; the `tools/*.sh` wrappers there now refuse the RC2 binary |
| Cloud VM `wargrid-lab` | 4.7.2 at `~/bin/godot` (private notes) | unchanged | by hand | unverified: stopped, as above |
| Steam Deck | exports only, built on the Mac | the next export | `tools/export_build.sh` | unverified: SSH timed out on 2026-12-12 |
| Raspberry Pi | 4.7.2 and a broken binary in two old scratch folders, none on `PATH` | unchanged | by hand | verified inactive (`--version` read over SSH) |
| Live web build (`wargrid.blackcindergames.com`, release 0.20.0) | 4.7.2 | unchanged until the next release | `release.yml` | verified: its `GODOT_LICENSES.txt` begins `Godot Engine 4.7.2-stable (official)`; RC2 was never released |
| Playtest web app | 4.8 rc2 | unchanged until the next test deploy | `tools/deploy_web.sh` (exports through `export_build.sh`, so the pin check applies) | verified: its `GODOT_LICENSES.txt` begins `Godot Engine 4.8-rc2 (official)` |
| GDExtension, Rust bindings, addons, test framework | none | n/a | | n/a: the project has no `addons/`, no `.gdextension` and its own GDScript test runner |
| PWA, service worker, custom HTML shell | none (`progressive_web_app/enabled=false`, only `html/head_include`) | n/a | `game/export_presets.cfg` | n/a |

Upstream tags: `godotengine/godot` has only the stable tag; pre-release tags live in `godotengine/godot-builds`, so the RC2 to stable comparison is by commit, `5ba7e0ac4...6b1d9928d`. `SHA512-SUMS.txt` of the stable release is byte-identical in both repositories, and every downloaded archive passed `shasum -a 512 -c` against it.

## Upstream changes from RC2 to stable

39 commits, 53 files (`gh api repos/godotengine/godot/compare/5ba7e0ac4...6b1d9928d`), RC3 (`3977c58c2`, 2026-12-08) included. Most are translations, the changelog, the Android editor, 3D import and the VisualShader editor. The engine changes and what they mean here:

| Change | Wargrid |
|---|---|
| [#126173](https://github.com/godotengine/godot/pull/126173) GDScript: detach orphaned lambdas when their script is destroyed (`modules/gdscript/gdscript.cpp`; a lambda callable could outlive its script and touch it after free) | Lambdas are common here, scripts are freed only at exit or reload: at most a rarer crash at shutdown. No simulation change; the traces below agree. |
| [#126253](https://github.com/godotengine/godot/pull/126253) GDScript: null dereference in the custom iterator error message (`gdscript_vm.cpp`, debug only) | No script defines `_iter_init` or `_iter_next`: not affected. |
| [#126181](https://github.com/godotengine/godot/pull/126181) macOS: window size rounded up to the nearest DPI pixel | A size not divisible by the screen's scale now rounds up instead of down (on a 2x screen, odd sizes grow by one point); the benchmark and capture sizes are even. |
| [#126179](https://github.com/godotengine/godot/pull/126179) ScrollContainer drags with emulated touch | Only events from mouse-to-touch emulation, which `project.godot` leaves off: not affected (the launcher's team list and the playtest overlay scroll). |
| [#126306](https://github.com/godotengine/godot/pull/126306) SubViewportContainer minimum size reverted | No `SubViewportContainer` in the project: not affected. |
| [#126227](https://github.com/godotengine/godot/pull/126227) `debug/export_debug_symbols` defaults to No (PC and macOS exports) | The presets do not set it and every build exports with `--export-release`; export sizes below. |
| [#126086](https://github.com/godotengine/godot/pull/126086), [#126137](https://github.com/godotengine/godot/pull/126137) shader cache recompile and Metal surface ownership | RenderingDevice renderers only; Wargrid draws with the Compatibility renderer: not affected. |
| [#126175](https://github.com/godotengine/godot/pull/126175) texture streaming free during a reload | Module not used: not affected. |
| `version.py`: status `rc` to `stable` | The engine's version string appears only in benchmark headers, `GODOT_LICENSES.txt` and the pin check (`--version`); the relay's build string is the game version (plus the commit on `-dev`), never the engine. |

Nothing in WorkerThreadPool, `Thread`, `Mutex`, `Semaphore`, the WebAssembly platform, input, navigation, physics, resource formats or the export pipeline (beyond the default above) changed. `platform/web/detect.py` and the upstream web CI file are unchanged, so the Emscripten requirement in the development notes still holds.

Workarounds: `test_launcher.gd` LL18 set `gui_embed_subwindows = false` for a 4.7 bug that disconnected popup signals in the Linux release templates, fixed by [#123998](https://github.com/godotengine/godot/pull/123998) ("Fix inconsistent hashing of CallableCustomMethodPointers", merged 2026-11-10 as `e9f569b48`, already in rc2), so the workaround was dead since the rc2 pin. Dropped on this branch; the exported Linux and Windows suites in CI are the check. No other code names an engine bug; the cloud VM's one-core import pin was measured under 4.7.2 and stays until it is measured under 4.8.

## Implementation

- `ci.yml`, `release.yml`: version, archive names, SHA-256 of both archives and of the templates, template folders.
- `tools/check_godot.sh` accepts only `<pinned version>.official.*`, so a custom or Mono build of the same version is refused; `WARGRID_GODOT_OVERRIDE=<exact --version line>` admits that one engine for a comparison, with a warning, and `run_benchmark.sh` on it records no ledger row (and says so). The check now also runs in `run_bench_pairs.sh` (after its Python probe), `run_bot_lab.sh`, `run_game.sh`, `run_profile.sh`, `run_scaling.sh`, `run_team_match.sh`, `run_worker_digests.sh`, and in `run_pump_faults.sh`, `run_netplay.sh` and `replay_session.sh` when they run the editor rather than an export; `desync_bisect.py` and `check_reference.py` still do not check; before, only the suite, warnings, benchmark and export wrappers had it, so the bot lab or a profile on a lab machine would have run any engine.
- `tools/run_tests.sh` writes the importing engine's `--version` into `game/.godot/wargrid-imported` and imports again when it differs: before, switching engines reused the other engine's import cache.
- `tools/run_bench_pairs.sh` takes `PAIR_REF_GODOT`: the reference runs use that engine, and it requires `PERF_REF` so one tree is timed under two engines.
- `tools/capture/Dockerfile` replaces the hand-built capture image (base image pinned by digest and watched by Dependabot; the Godot archive is downloaded and checked against a pinned SHA-256).
- `tools/test_godot_pin.py` fails until every copy of the pin agrees with `ci.yml` (both workflows, the Dockerfile, the README, the development notes, the guide's capture tag) and tests the check's accept and refuse cases; `test_shell_traps.py` and `test_perf_charts.py` cover the engine-aware stamp and the override's missing ledger row (both fail on the previous scripts). The tool fixtures' fake engines now answer `1.0.official.0`.
- `tools/run_game.sh` starts the engine by its resolved path (see Performance).
- Decided against: one version file read by every consumer (the workflows' matrices are static, so it would need a setup job; a consistency test catches the same miss), and putting the engine into the relay's build string (see below).

## Validation matrix

On the Mac (Apple M6, 12 cores) unless named; RC2 on `main` at `3a414789`, stable on this branch. The run was cut down on 2026-12-12 (user): RC2 to stable is a release-candidate step, and the determinism and upstream evidence were in before the speed and image comparisons.

| Check | RC2 | Stable | Status |
|---|---|---|---|
| Suite, fresh import | 2445 cases, 175648 checks, 0 failures | the same | verified |
| Suite with the simulation on its worker thread (`WARGRID_SIM_THREAD=1`) | not run | 2445 cases, 175641 checks, 0 failures; `SIM PUMPS worker=1438 forced=611 fallback=18 inline=0`, `LIVE 0` | verified |
| Worker digests | not run | `WORKER DIGESTS MATCHED 4`, 5 of 5 runs | verified |
| Pump fault cases | not run | `PUMP FAULTS PASSED 14`, 2 of 2 runs, no crash lines | verified |
| CI, Linux and Windows (editor and exported suites, netplay, tools) | run 48977032132 | run 48990279548, 18 of 18 jobs green | verified |
| Exports, all 6 presets | exit 0 | exit 0; sizes equal, Linux 4 KB larger | verified |
| Netplay, the 28 CI scenarios with the exported macOS build | not run | 28 of 28 `NETPLAY PASSED` | verified |
| One match with both engines (match, rematch, team, trio-play-on; RC2 seat first, then stable seat first) | | 8 of 8 passed; the launch logs show both exports in every scenario | verified |
| Web, threaded export in headless Chromium 160 (served with COOP and COEP) | boots, 0 console errors | the same | verified |
| Web match bench (match screen and SimPump, inline and worker arms) | 14 digests | the same 14 digests; the same 12 console errors under both (`keyboard_get_label_from_physical` is not supported by the web display server) | verified |
| Offscreen captures in the Linux container (orders, minimap, placement, marks, README clip) | ran | ran, the same shot counts | verified that they run; pixels not compared (cut) |
| HUD capture in the container | exit 1 | exit 1 | failed under both engines; not diagnosed |
| Real browser by hand, Steam Deck, cloud VMs | | | unverified: not run (Deck offline, VMs stopped) |

## Determinism

The suite's four replay traces (movement, economy, combat, team) are byte-identical between RC2 and stable on the Mac, and the Mac's stable traces match RC2's CI traces from Linux and Windows (`REPLAYS MATCHED 1200` three times, team 100). The 18 trace files of CI run 48990279548 are byte-identical to RC2's run 48977032132. No golden was touched.

## Threading

Covered by the worker-thread suite, the worker digests and the fault cases above, all under stable. The web match bench ran its worker arm in Chromium on SharedArrayBuffer under both engines with identical digests. No upstream commit in the range touches threads.

## Multiplayer and rollout

The relay matches rooms by the game's build string (the version for releases, version plus commit for `-dev`), never by engine. RC2 and stable clients play one match without a desync (above), so the engine needs no place in it. Rollout: CI and local tools move with the merge; the playtest web app at its next test deploy; players at the next release, which takes them from 4.7.2 (release 0.20.0) to 4.8 stable directly.

## Performance

- Engine pair on one tree (`PERF_REF=HEAD PAIR_REF_GODOT=<RC2 app>`), quiet host (load 1.3 to 2.1): `PAIR GATE PASSED 3`, stable against RC2 median ratios 1.005 to 1.013 on `open`, `dense` and `hordes300`, p95 and p99. verified.
- An earlier pair under another program's load (3.3 to 4.0) failed `dense` (p95 1.034, p99 1.074; single runs from 0.95 to 1.10): load noise, superseded by the quiet run.
- Benchmark row "Godot 4.8 stable": `BENCHMARK PASSED 2`, `COMBAT BENCHMARK PASSED 10`, `PAIR GATE PASSED 3`, `LOCKSTEP BENCHMARK PASSED 1`, `PROFILE COMPLETE 12`, and `BUDGET EXCEEDED hordes300` (p95 2.914 ms against 1.82), as on RC2 `main` the same day (`1e4b73e2`, 2.907): not caused by the upgrade.
- Rendered (`movement_benchmark.tscn`, 1280x720, vsync off, worker arm), one tree, RC2 at 17:54 and stable at 18:19: both `RENDERED BENCHMARK PASSED 4` and `RENDERED TEAM2V2 PASSED 1`; Ashfall guards RC2 against stable G1 1.775 and 1.779 ms, G2 1.442 and 1.440 ms, G4 p99 1.831 and 1.846 ms; frame interval p95 lower under stable on every layout, p99 mixed. verified.
- The first stable rendered runs drew about a third of the frames (open frame p95 2.47 ms against RC2's 0.39). Interleaved open-layout runs of the stable binary, through Homebrew's `godot` symlink, by its path and through the symlink again (p95 2.49, 0.32 and 2.37 ms; RC2 by its path 0.32), put it on the launch path, not the engine. `run_game.sh` now starts the resolved path, and the performance ledger lists the symlink under invalid rendered rows; the mechanism is not established.
- Not run (cut): the match bench and script timing A/B per engine, startup time, the Deck frame goal.

## Review

One fresh Opus review of the whole branch, no blocking finding. Fixed from it: the override dropped the ledger row silently and for any engine (now only on the overridden engine, with a message; tested); the docs said every script checks the pin (narrowed); the fault cases checked the editor while running an export; `PAIR_REF_GODOT` without `PERF_REF` mixed two variables (now refused); the capture base image was not pinned; the engine stamp had no test; this note's #123998 and #126181 lines; the guide footer. The `run_game.sh` launch-path fix came after the review. No second reviewer: tooling and docs only, under 500 lines.

## Remaining risks

- The cloud VMs and the Pi still carry RC2 or 4.7.2; the wrappers refuse them, so the next lab run starts by installing 4.8 stable.
- The Deck frame goal and a real-browser pass are not rerun; the first release on 4.8 should carry them, since players jump from 4.7.2.
- The HUD capture fails in the container under both engines.
- `desync_bisect.py` and `check_reference.py` run whatever `godot` is on `PATH`.

## Rollback

Revert the branch's squash commit on `main` (or check out `3a414789` before the merge): the workflows, the pin check and the docs return to rc2 together. Locally, run with `GODOT_BIN=/Applications/Godot-4.8-rc2.app/Contents/MacOS/Godot` (kept installed, with its `4.8.rc2` export templates), or reinstall it as `godot`; `run_tests.sh` re-imports on the engine change by itself. The capture image `wargrid-capture:4.8-rc2` and the lab VMs' RC2 binary are kept. Released builds are unaffected: the live release is 0.20.0 on 4.7.2.

## Future upgrades

The procedure is in the [development notes](../development.md#setup-and-commands), "Engine upgrade".
