<h1 align="center">Wargrid</h1>

<p align="center"><img src="game/icon.png" width="128" alt="Wargrid emblem: a navy shield with an isometric desert grid tile and blue and red chevrons"></p>

<p align="center">
  <b>A free, open-source isometric real-time strategy game with three factions.</b><br>
  Build a base, secure your supplies and outfight a bot or a friend, in the browser or on the desktop.
</p>

<p align="center">
  <a href="https://wargrid.blackcindergames.com"><b>Play in the browser</b></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/blackcindergames/wargrid/releases">Download for Linux, Windows and macOS</a>
</p>

<p align="center">
  <a href="https://github.com/blackcindergames/wargrid/actions/workflows/ci.yml"><img src="https://github.com/blackcindergames/wargrid/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI status"></a>
  <a href="https://github.com/blackcindergames/wargrid/releases"><img src="https://img.shields.io/github/v/release/blackcindergames/wargrid" alt="Latest release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0--or--later-blue" alt="License: GPL-3.0-or-later"></a>
</p>

![A match on Dry Wells: the player's blue USA riflemen and rocket troopers, selected with green markers, trade fire across open sand with red China infantry and a red tank. Supply piles sit at the top left and bottom right, credits and power run along the top edge, the selection panel at the bottom left reads 15 selected · 2 kinds with rows Rifleman 7 and Rocket Trooper 8, and the order buttons Attack move (A) and Stop (S) sit at the bottom right](docs/images/skirmish.webp)

![Ten seconds of the same fight up close: blue USA infantry advance and fire tracers at red China infantry and a tank advancing from the left; units fall on both sides](docs/images/skirmish-fight.webp)

*USA against China on Dry Wells, both sides played by the skirmish bot, four seconds after the armies first met (3:41 of game time, tick 6630). Captured by a script, so it is redone whenever the look changes.*

Wargrid is an isometric RTS written in Godot 4 and typed GDScript. It is inspired by Command & Conquer: Generals – Zero Hour (factions, base building, supply economy, combat feel and pacing); the code is Wargrid's own and leaves out the original's known bugs and slow paths. Not affiliated with or endorsed by Electronic Arts, see [License](#license).

## What's in it

- **Three factions:** USA, China and the FRC, each with its own units, buildings and supply collectors.
- **Base building and economy:** builders, power, finite supply piles and production queues.
- **Skirmish against a bot** on three maps: Dry Wells, Broken Crown and Ashfall.
- **Online 1v1** with a match code, no account needed.
- **Sound:** music, combat effects and announcer lines.
- **A geometric 2.5D look** (machines built from a few flat shapes, bright owner colours over muted terrain) is merged on `main` and ships with the next release.

## Play

- **In the browser:** https://wargrid.blackcindergames.com (verified in Safari; Chrome and Firefox untested).
- **Desktop:** Linux, Windows and macOS zips on the [Releases](https://github.com/blackcindergames/wargrid/releases) page. Builds are unsigned: on macOS 15 and later open System Settings > Privacy & Security > Open Anyway after the first blocked start (or run `xattr -dr com.apple.quarantine Wargrid.app` once); on Windows, SmartScreen needs More info, Run anyway.
- **Online with a friend:** one player picks *Host game* and shares the code that appears; the other enters it under *Join game*. The host can keep changing the map and the bots, and the friend sees each change. Once the friend is in, the host clicks *Start match*. Both need the same version.
- **From source:** Godot 4.7.2, see [setup and commands](docs/development.md#setup-and-commands).

## Status

Early development; the latest build is on the [Releases](https://github.com/blackcindergames/wargrid/releases) page. Playable today: three factions, skirmish against a bot and online 1v1 on Dry Wells, Broken Crown or Ashfall. The long-term target is 3v3 online, friends against bots; scope and milestones are in the [blueprint](docs/blueprint.md). Not accepting outside contributions; bug reports are welcome as issues.

What is done and what comes next (generated from [packages](docs/packages.md) and [STATUS](docs/STATUS.md)):

<!-- roadmap:begin -->
**23 of 49 parts done**

| | What | State |
| --- | --- | --- |
| ✅ | Move and select units | Done |
| ✅ | Build a base and mine supplies | Done |
| ✅ | Fight with infantry and tanks | Done |
| ✅ | Play online with a friend | Done |
| ✅ | Teams and big maps | Done |
| ✅ | Choose your faction | Done |
| ✅ | Releases and sound | Done |
| ✅ | Tell us what you see | Done |
| ✅ | Laborers that pay | Done |
| ✅ | You clicked, we heard | Done |
| ✅ | New launcher | Done |
| ✅ | Quick rematch | Done |
| ✅ | Notes that never block | Done |
| ✅ | See your selection | Done |
| ✅ | Build from the dock | Done |
| ✅ | Pan with the mouse | Done |
| ✅ | Know what your factory is making | Done |
| ✅ | A short Esc menu | Done |
| ✅ | Team up against bots | Done |
| ✅ | A lobby for every match | Done |
| ✅ | Know what beats what | Done |
| ✅ | Straight routes | Done |
| ⏭ | First new units | Next |
| 📋 | Fog of war | Planned |
| ✅ | A camera like Zero Hour | Done |
| 📋 | See the whole map | Planned |
| 📋 | Hear the whole battlefield | Planned |
| 📋 | Know why an order failed | Planned |
| 📋 | Read the battlefield | Planned |
| 📋 | Reconnect after a drop | Planned |
| 📋 | More maps | Planned |
| 📋 | Desync reports that send themselves | Planned |
| 📋 | You and two friends vs three bots | Planned |
| 📋 | Keep your teammate's base | Planned |
| 📋 | Units that find their way | Planned |
| 📋 | Three armies | Planned |
| 📋 | Units that make room | Planned |
| 📋 | Friends against friends | Planned |
| 📋 | Supplies you can read | Planned |
| 📋 | Three kinds of base | Planned |
| 📋 | Smooth motion | Planned |
| 💡 | Order controls | Later |
| 💡 | Smoother big moves | Later |
| 💡 | Crowds that sort themselves | Later |
| 💡 | Team up with a bot | Later |
| 💡 | Ground batch A | Later |
| 💡 | Fight over income points | Later |
| 💡 | Ground batch B | Later |
| 💡 | Bots worth playing | Later |
<!-- roadmap:end -->

<!-- perf-table:begin -->
**Does it run smoothly?** Mostly: on a Steam Deck in Firefox, the low-end target, a 3v3 match ran at 58 frames per second with 0.62 long frames a second, a visible hitch over 33.3 ms about every 1.6 seconds; the frame goal asks for at least 57 frames per second and at most 1 long frame a second, so both pass.

Its CPU work is still over both limits: in the worst run the slowest 1 in 20 frames needed 31.32 ms or more (limit 16.7 ms), and the slowest 1 in 100 needed 35.86 ms or more (limit 33.3 ms). Measured on the 2026-11-22 build, before fog of war and the new camera (median of 3 runs; CPU: worst of 3). Proposed fix, not decided: the simulation on its own thread, off the drawing thread ([lever 2](docs/reference/performance.md#decisions-and-proposals) in the ledger).

Performance in milliseconds (generated). This Mac is the developer's Mac (Apple M6). "On target" is the Mac time times about 5.5, the slowdown measured for the simulation in Firefox on a Steam Deck, the low-end device, so an estimate; no factor was measured for drawing, so drawing rows show the Mac time only. The Steam Deck rows are measured on the Deck. Simulation and the drawn frame are listed apart and never added up. 🟢 under 85% of the limit, 🟡 close, 🔴 over; the bar fills against the same limit, ▶ = over.

p95: 19 of 20 ticks or frames are faster than this; p99: 99 of 100; mean: the average. Table values are the worst of the latest runs. Recent runs: one bar per run, oldest first, each step about 5%. "Same" means the change against the median of the last 3 runs is inside the usual run-to-run spread (noise ±%).

**Budgets**

| | Simulation tick | Drawn frame |
| --- | --- | --- |
| Time available | 33.33 ms (30 ticks a second) | 16.67 ms (60 frames a second) |
| Adopted limit for the slowest 1 in 100 (p99), on target | 20 ms | 33.3 ms (Steam Deck, CPU time) |
| Proposed p99 target (a proposal, not adopted) | under 15 to 20 ms | under 12 ms |

The frame's p99 limit is two frames (33.3 ms): a frame slower than that is a long frame, a visible hitch, while 19 of 20 frames must fit in one (16.7 ms).

**Checked against the limit, drawn frame and simulation tables: 2 of 7 areas over budget, both Steam Deck rows** (the drawing rows have no on-target number yet and are not counted)

**Drawn frame (16.67 ms available)**

| Area | This Mac | On target | Limit | Of the limit | Recent runs → | vs median of last 3 runs | As of |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Steam Deck in Firefox, 3v3 match: CPU time per frame** | – | 31.32 ms 🔴 measured | 16.7 ms (p95) | ██████████▶ | ▄ | 🆕 first run | 2026-11-22 |
| **Steam Deck in Firefox, 3v3 match: CPU time per frame, slowest moments** | – | 35.86 ms 🔴 measured | 33.3 ms (p99) | ██████████▶ | ▄ | 🆕 first run | 2026-11-22 |
| Drawing the screen | 2.50 ms | not measured | 16.7 ms (p95) | – | ▄▂▄▅▂▃▅▄ | 🔺 5% slower | 2026-11-30 |
| Drawing the screen, big map (Ashfall) | 2.37 ms | not measured | 16.7 ms (p95) | – | ▄▄▃▄▃▄▅▄ | 🔻 1% faster | 2026-11-30 |

**Simulation, one tick (33.33 ms available)**

| Component | This Mac | On target | Limit | Of the limit | Recent runs → | vs median of last 3 runs | As of |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Combat, normal fights | 1.38 ms | 7.60 ms 🟢 | 10 ms (p95) | ████████░░ | ▄▄▄▃▇▄▄▄ | ➖ same | 2026-11-30 |
| Combat, normal fights, slowest moments | 2.03 ms | 11.13 ms 🟢 | 20 ms (p99) | ██████░░░░ | ▅▃▃▃▇▄▄▄ | ➖ same | 2026-11-30 |
| Unit movement | 0.89 ms | 4.86 ms 🟢 | 10 ms (p95) | █████░░░░░ | ▃▃▄▄▅▆▄▅ | ➖ same, -1% (noise ±50%) | 2026-11-30 |
| Unit movement, slowest moments | 1.55 ms | 8.50 ms 🟢 | 20 ms (p99) | ████░░░░░░ | ▁▄▅▄▅▄▄▄ | ➖ same, -1% (noise ±50%) | 2026-11-30 |
| Online play overhead | 0.07 ms | 0.37 ms 🟢 | 3.3 ms (p99) | █░░░░░░░░░ | ▄▃▅▃▆▆▄▄ | 🔻 9% faster | 2026-11-30 |

**Trend only, no verdict yet (stress tests and real 3v3 on this Mac)**

These rows have no known route to green yet, so by the owner's rule they show their trend only, no colour and no percent ([D1](docs/reference/design-answers-2026-11-08.md#low-end-report-loose-ends-user-2026-11-20), user, 2026-11-21: "a row gets a pass/fail colour only where a known route to green exists"). Stress = far more units than a real match; real 3v3 = a 3v3 team match measured on this Mac. Their limits are in the ledger.

| Area | Latest on this Mac | Recent runs → | vs median of last 3 runs | As of |
| --- | --- | --- | --- | --- |
| Background upkeep, huge crowds (stress) | mean 2.05 ms | ▄▃▄▃▆▅▅▄ | 🔻 2% faster | 2026-11-30 |
| Combat, huge battles (stress) | p95 3.20 ms | ▃▃▄▄█▅▅▅ | ➖ same, +2% (noise ±41%) | 2026-11-30 |
| Background upkeep, armies on the move (stress) | mean 1.41 ms | ▃▃▄▃▇▅▄▄ | 🔻 4% faster | 2026-11-30 |
| Combat, big armies in the open (stress) | p95 1.96 ms | ▄▃▃▃▄▅▅▅ | ➖ same, -2% (noise ±41%) | 2026-11-30 |
| Combat, big armies packed close (stress) | p95 1.87 ms | ▅▃▄▃▄▅▅▅ | ➖ same, +1% (noise ±41%) | 2026-11-30 |
| 3v3 match, background upkeep (real 3v3) | mean 1.11 ms | ▄██▇█▄▃▃ | 🔻 2% faster | 2026-11-30 |
| 3v3 match, simulation (real 3v3) | p95 2.84 ms | ▃▅▅▄█▄▄▄ | ➖ same | 2026-11-30 |
| 3v3 match, bots and simulation (real 3v3) | p95 3.17 ms | ▄▇▇▆█▄▃▄ | ➖ same | 2026-11-30 |

Not measured yet: how one tick splits into pathfinding, movement, bot decisions, combat and the rest; it needs new benchmark output and is listed in the ledger.

Details: [performance ledger](docs/reference/performance.md).
<!-- perf-table:end -->

## How it's built

- **Deterministic simulation.** Tick-based and kept apart from rendering and wall-clock time, so builds on different platforms produce identical replay traces (Linux and Windows compared in CI, macOS locally). See the [determinism rules](docs/reference/determinism-rules.md) and the [simulation interface](docs/reference/sim-interface.md).
- **Lockstep online play.** A small Go relay only forwards commands; every client runs the full simulation. The wire protocol is fixed by test vectors and a black-box conformance suite in `protocol/`. See [relay scaling](docs/reference/relay-scaling.md).
- **Tested headless.** More than 700 test cases cover simulation, replays and HUD layout; CI also runs the exported builds and netplay scenarios through a local relay.
- **Performance budgets from a measured target.** Budgets are derived from a Steam Deck running the browser build, and every measurement, passed or exceeded, is recorded in the [performance ledger](docs/reference/performance.md).
- **Checked against the original.** A [parity harness](docs/reference/zero-hour-parity-harness.md) measures the same mechanic in a source build of Zero Hour, so values are compared, not estimated.

Where things live:

- `game/`: the Godot project (simulation, presentation, scenes, tests, map data)
- `relay/`: the Go WebSocket relay
- `protocol/`: wire-protocol test vectors and the black-box conformance suite
- `tools/`: test, benchmark, release and map-conversion scripts
- `web/`: the static web server image for the browser build

Developed with AI coding agents (Claude Code) working from written plans, review gates and recorded evidence: [development notes](docs/development.md), [project rules](AGENTS.md).

## License

Code and the Wargrid logo (`game/art/logo-32.png` and the sizes derived from it): GPL-3.0-or-later, see [LICENSE](LICENSE). The Ashfall, Dry Wells and Broken Crown maps (`game/data/maps/`) are converted from Electronic Arts' GPL-3.0 map sources and keep EA's copyright line and additional terms, see the [map notice](game/data/maps/NOTICE.md). Unit and weapon numbers were researched from EA's GPL source and the retail game's configuration; no EA files, art, audio or text are copied. Wargrid is not affiliated with or endorsed by Electronic Arts; Command & Conquer is a trademark of Electronic Arts Inc. and is named only to describe the inspiration.

Released zips and the web build carry `LICENSE`, the map notice, the audio credits (`game/audio/CREDITS.md`), the font license (`game/fonts/PublicSans-OFL.txt`) and Godot's license notices (`GODOT_LICENSES.txt`); the launcher shows the license and the source link, and its Credits button lists the music, voice, map, font, Godot and Wargrid notices. Wargrid-made audio (generated effects, vocoded announcer lines): GPL-3.0-or-later. Free music: CC BY 3.0 / 4.0; released builds also carry licensed music and sound effects (Luca Baradel's ASSAULT pack and Ovani Sound packs), used under their licences inside the compiled game and not part of this repository; both credited in [game/audio/CREDITS.md](game/audio/CREDITS.md). Wargrid's own art (the art-direction sheets in `docs/art-direction/` and any later Wargrid-made art): GPL-3.0-or-later.
