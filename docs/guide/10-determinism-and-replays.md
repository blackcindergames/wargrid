# 10. Determinism and replays

Online play sends commands and nothing else, so every machine has to compute exactly the same battle from them. One float that rounds differently, one dictionary walked in another order or one stray random number does not show up as a glitch: two players quietly play two different games. This chapter is about the three things that prevent that: a short set of coding rules, a fingerprint of the whole state that peers compare once a second, and traces that prove different operating systems produce the same state.

[Chapter 11](11-multiplayer.md) covers the network side (packets, relay, input delay). Here the question is what makes the simulation reproducible and how a failure is caught and located.

## One wrong bit ends the match

Lockstep assumes the same start, the same commands per tick and the same code. If any of those differ, nothing corrects it: the states drift apart and every later tick makes it worse. So Wargrid does not try to repair a desync. It detects one within about a second, stops the match and writes a report.

```mermaid
flowchart TD
    A["Both peers finish tick 60<br/>the tick's job digests<br/>the snapshot, finish_tick<br/>takes the digest"] --> B
    B["Each peer puts its hash<br/>into the tick packet<br/>it sends right then"] --> C
    C["Relay forwards the packets<br/>and never compares values"] --> D
    D["Receiver reaches<br/>that packet's tick<br/>_verify_hashes compares<br/>with its own for tick 60"] --> E
    E["Mismatch: status ended_desync<br/>desync report written"] --> F
    F["desync_diff.py on the<br/>two reports"] --> G
    G["First differing tick (ring)<br/>and field are printed"] --> H
    H["desync_bisect.py replays the<br/>command log, one hash per tick,<br/>and diffs the snapshot"]
    classDef sim fill:#2f5d8a,stroke:#7fb3e6,color:#ffffff
    classDef net fill:#8a5a1f,stroke:#e6b06f,color:#ffffff
    classDef ext fill:#4a4f57,stroke:#a0a7b1,color:#ffffff
    class A,B,C,D,E net
    class F,G,H ext
    linkStyle default stroke:#9aa4b2,stroke-width:2px
```

Three layers carry this, each with a different job.

- **Rules** keep the simulation reproducible in the first place (next section).
- **The digest** is a short hash of the snapshot. Every `hash_interval` ticks (default 30, one second) it is computed (online by the tick's pump job, which hands it to lockstep) and sent inside the tick packet. The relay checks only the format of the field, never its value ([digest research](../reference/state-digest-research.md), section 1).
- **Traces** are files of per-tick hashes. Tests write them, CI and a local script compare them across operating systems, and the netplay scripts compare them across live clients.

## The rules, by theme

[Determinism rules](../reference/determinism-rules.md) owns the list; read it before adding simulation code. In short, it says four things.

- **Time and randomness belong to the simulation.** Ticks are the only clock, and in-tick randomness comes from the simulation's own generator.
- **Maths stays inside what every platform computes identically.** Plain arithmetic and `sqrt` are fine; trigonometry, `exp`, `log` and fractional powers are out because libm differs per platform. Turn rates use precomputed constants.
- **Order must not depend on timing.** Commands apply sorted by tick, player and sequence ([chapter 4](04-the-tick.md)), and snapshots sort their entities by id.
- **One owner thread.** The simulation never runs in parallel with itself: one thread owns it at a time, the main thread inline or the pump's worker thread while it runs (the default in the threaded Web build, `WARGRID_SIM_THREAD=1` on desktop; SB5a, SB5b), and the pump checks the thread id on every job. Moving the simulation to the worker changes no digest: the worker and inline runs of four loads agree every 30 ticks (`sh tools/run_worker_digests.sh`), and `run_netplay.sh` keeps every headless client and the replay oracle inline. A parallel step inside one simulation would still need digest equality on native and web first.

The simulation also keeps its snapshot to plain values (numbers, strings, arrays, dictionaries with string keys). The reason is the digest, below.

Part of this is enforced rather than remembered. A Python test, `test_sim_math.py`, scans every file in the simulation folder for wall-clock calls, built-in random calls, banned maths and Godot's native hash. It runs inside `run_python_checks.sh`. Two files are exempt on purpose: `start_spots.gd` (setup-only randomness) and `state_hash.gd` (the digest itself uses Godot's hash). Sort order and the plain-values rule have no static check; tests and the digest are the safety net.

### Randomness

`Simulation.next_random()` is a 32-bit xorshift. Its single integer state `_rng` starts at the constant `RNG_SEED` and is part of the snapshot as `rng`, so the digest covers it: if two peers ever call it a different number of times, the next hash differs. The callers are combat scatter, the crate lifetimes and payouts in `salvage.gd`, and the horde timers' random first check.

Note the seed is a constant, not the match seed. The seed the relay announces in `start` feeds only `StartSpots.assign`, which uses Godot's own seeded `RandomNumberGenerator` to choose which map start each seat gets; starts the players took in the lobby, and the bots' starts the host chose, are kept (`MatchSettings.starts`), so the seed places only the rest. Every client runs that function itself before the simulation exists, which is why the static check exempts it. A port has to reproduce Godot's generator there or re-pin ([couplings in the rules note](../reference/determinism-rules.md#couplings-a-port-must-reproduce)).

Presentation may use any randomness it likes. `sound_director.gd` randomises its pitch with a generator it seeds from the system by default, and `launcher.gd` draws the offline match seed with `randi()`, because neither writes into the simulation.

## What the digest hashes

`StateHash.digest` takes the snapshot (a full copy of the state, see the [README terms](README.md#appendix-terms)) and returns 16 hex characters made of two 32-bit halves.

- **First half:** Godot's built-in `Dictionary.hash()` over the whole snapshot, every field at full float precision.
- **Second half:** `core_check`, a 32-bit FNV-1a over a hand-picked core: entity id, owner, hit points, both position coordinates (floats quantised to 1/1024) and each player's credits.

Not everything the simulation holds is in the snapshot. Bot memory is not, and neither are the per-player counters behind `match_stats()` (units built, units lost, buildings lost, shown on the result panel). They are display-only: they sit beside the player table and are not part of `snapshot()` or the hash ring, so adding them moved no digest and no pinned trace. They stay in step across seats and replays anyway, because they change only inside `step()`, `add_player` and the two `remove_object` paths that kill occupants (the tunnel bury, and `Containers.object_removed` → `_release` for a loaded transport), driven by the same commands on the same ticks. Two tests guard that: a lockstep pair must show equal stats at a target tick, and the command log of one seat replayed into a fresh world must reproduce them. A counting bug can therefore make a number wrong on the panel but cannot desync a match.

**Fog is hashed state (P22).** What each team can see decides which orders are accepted and what the bots read, so it must agree on every peer. The snapshot's `fog` key holds one entry per team, in team order: the cells whose grey timer is running with the tick they turn grey (`deadlines`), the remembered enemy buildings (`ghosts`, by id, with the values last seen) and the enemy units seen within the order grace (`last_seen`, id and tick). All are plain sorted arrays, so the digest's `Dictionary.hash()` half covers them; `core_check` and the per-tick ring (`_tick_hash`) do not, so a divergence in fog alone shows in the lockstep digest but not in `desync_diff.py`'s `ring_divergence`. The per-cell counters (how many of the team's viewers see each cell) are left out, and with them the state derived from viewers and counters: `TeamFog.mask` (the lit bytes), `due` (deadlines grouped by grey tick), `seen` (enemy buildings lit last pass, which decides when a ghost is recorded) and `fog.gd` `_looks` (each viewer's last disc). They follow from the current positions plus the deadlines, and hashing tens of thousands of cells per team every 30 ticks was never measured. Tests rebuild the counters from the live viewers every tick and count disagreements (`fog_mismatches()`, FOG15). The rest follows the rules above: each viewer's disc is integer maths (every cell with dx² + dy² ≤ r² + r, r = `ceil(sight)`), and the vision pass runs once at the end of `step()`, after combat. Only objects marked dirty look again in that pass (`_fog_dirty`): a unit whose cell changed in `_advance`, one that boarded or left a container, a removed object, a finished building and every new id, the way Zero Hour re-looks on a partition cell change. Last-seen ticks follow the same events plus the cells that turned lit or grey since the last pass (`TeamFog.flipped`): an enemy on a lit cell sits in `TeamFog.lit_units` and its row reads the last pass's tick, so nothing is written per visible unit per tick. A direct write to a unit's position, as some combat tests do to teleport a target, is invisible to fog; `fog_mismatches()` rebuilds both the counters and the lit-unit set from the live objects and counts it.

Two pieces of fog bookkeeping stay outside the snapshot, like the match stats: each team's last-seen supply piles (`fog.gd` `TeamFog.piles`), which only `view_state(team)` reads so a grey pile shows the amount the team saw last, and the per-team view map cache in `simulation.gd`. No rule and no bot reads either; the piles change only in the vision pass inside `step()`, so they agree across seats anyway. A bug there can show a wrong amount on a grey pile but cannot desync a match. The [determinism rules](../reference/determinism-rules.md) list the piles under display-only state.

The two halves cover different failure shapes. The built-in hash sees every field, but its value comes from Godot's implementation and from the insertion order of dictionaries. `core_check` sees little but is defined in Wargrid's own code and does not depend on Godot's hash implementation, so three tests pin its series (`S1_CORE_SERIES` over the scripted-human match up to its end at tick 10,468; `TEAM_CORE_SERIES` over the first 20,000 ticks of the 3v3 team match, which is pinned ongoing at its 45,000-tick cap; and the offline 2v2 trace's `DUO_CORE_SERIES`, TT1, to the match's end at tick 24,470). The team tests (`TEAM_CORE_SERIES`, `DUO_CORE_SERIES` and the team digests) run with fog revealed, as does the FRC skirmish match, so of the pinned matches only S1 and the China skirmish match run under fog. The tests also pin the digest itself, once on a small world and once at tick 20,000 of the team match; the research note counts four re-pins in milestone 6 alone.

**The planned own digest is not built.** [Determinism rules](../reference/determinism-rules.md#state-digest-specified-not-implemented) specifies a Wargrid-owned digest (64-bit FNV-1a over a type-tagged word stream of every field, keys sorted) and labels it "specified, not implemented". Its [plan](../superpowers/plans/2026-11-09-state-digest-golden-scenarios.md) is approved, not started. What ships is the two-half digest above, which `net/lockstep.gd` uses today.

Why the proposal exists, from the [research note](../reference/state-digest-research.md): Godot's documentation promises no stability across versions, so an engine upgrade could change every pin silently; it treats `1` and `1.0` as different values; and a port to another language would have to reproduce Godot's dictionary ordering exactly.

## How a desync is caught and narrowed down

The netplay script has a scenario that does this on purpose (`tools/run_netplay.sh perturb`). Two headless clients play a match through a real relay, and seat 2 is started with `--perturb-at-tick 40`. A test hook then adds one credit to seat 2's player directly in the simulation, bypassing the command path. Nobody sent a different command; only the state differs.

1. At tick 30 both peers hash and agree. Nothing is wrong yet.  
   `run_job (want_digest) → StateHash.digest → Lockstep.finish_tick` (the headless client still lets `finish_tick` call `StateHash.digest` itself)
2. At tick 40 the hook runs on seat 2 only, so seat 2's copy of that player has one credit more than seat 1's copy.  
   `headless_client._test_hooks`
3. At tick 60 both peers hash again, this time to different values, and each puts its hash into the tick packet it sends at that moment.  
   `Lockstep.finish_tick`
4. When a peer reaches the tick of the packet carrying that hash, it compares the sender's hash for tick 60 with its own. The values differ, so it ends the match as `ended_desync` ("hash mismatch at tick 60"). Because both sides compare, both end.  
   `Lockstep.take → _verify_hashes → _end` (`advance` in the headless client)
5. Each client writes `desync-seat<N>.json`: seat, tick, the hash rows so far, the full command log, the snapshot taken at the hash tick, the hash ring (the last 64 per-tick hashes, see below), and the match's map, seed and start choices. The headless clients write it into the scenario's report folder; in the game it goes to a `desync` folder under `user://` or, in the browser, is offered as a download.  
   `Lockstep.desync_report(sim) → headless_client._write_logs` (game: `online_driver._finish → _write_report`, whose `_report` asks the pump for the ring with a `want_ring` query job and adds it to `Lockstep.desync_report()`)
6. `tools/desync_diff.py` takes the two reports. It compares the command logs first, then the snapshots, walking dictionaries with sorted keys and arrays by index, and prints the path of the first difference. Before that path it prints the first tick at which the two hash rings differ (`ring diverges at tick 41`). It exits 1 on a difference (`RING ONLY` when only the rings differ) and 0 with `IDENTICAL` otherwise.  
   `desync_diff.first_difference → _walk`, `ring_divergence`
7. `tools/desync_bisect.py` takes one or both reports and replays the command log through the headless oracle, which writes one ring hash per tick. It names, per seat, the first tick where a hashed field of the report's ring leaves the local replay, and the first differing snapshot field. With `--client-b CMD` it replays on a second client (another platform or build of the same engine version) and compares the two ring logs; a ring that ends early on one client counts as a difference. If the oracle errors or exceeds its timeout, it writes the run's output to `oracle-<tag>.log` in the output folder and reports `BISECT FAILED` naming that file; a malformed report also ends in `BISECT FAILED` (exit 2).  
   `desync_bisect._bisect → replay, seat_verdict`

The M5 notes record what the real run printed: `snapshot.players[1].credits: 9200 != 9201` with the report tick at 60 ([M5 online](../reference/m5-online.md#desync-findings)). The scenario asserts the tick and that the output names `players`; it also asserts the ring tick (41, the first tick after the hook ran) and the bisect lines.

Two things follow from that output.

- **The digest alone resolves to the hash interval; the ring does not.** The hashes at tick 30 matched and at tick 60 did not, so the break happened between ticks 31 and 60. The report's snapshot is from the hash tick, so the field diff points at the symptom (credits differ). The ring supplies the missing tick: it hashes the live state after every tick, so the first differing ring row is the first tick a hashed field differs, 41 here, and the bisect tool replays the whole ring span. State the ring does not hash (status, combat timers and targets, paths, container ids, crates) shows up only once it reaches a hashed field, which may be later than the cause.
- **The command logs were identical**, which is what `desync_diff.py` checks first. That points away from a network or ordering problem and toward non-deterministic code or state. A real bug usually looks like this.

The same idea works on trace files. `compare_replays.py` reads two or more `tick<TAB>hash` files and stops at the first row where they disagree. As an illustration (synthetic files, not a real run), two traces hashed every 30 ticks that part ways at tick 60 produce:

```
Replay diverged at tick 60: s1.tsv=bbbbbbbbbbbbbbbb, s2.tsv=bbbbbbbb00000000
```

The tool also rejects wrong row counts, malformed rows and mixed digest widths (16 hex characters from `StateHash`, 64 from SHA-256) before comparing, so a truncated or mislabelled trace fails loudly instead of matching by accident. On success it prints `REPLAYS MATCHED` and the row count.

**The hash ring: a desync report names the first tick that went wrong, not just a 30-tick window.** Every `step` ends by hashing the live state into a 64-slot ring (`step.hash_ring`; switched off in offline matches, [chapter 4](04-the-tick.md)). The hash covers the tick, the RNG word, each unit's id, owner, hit points and position, each building's hit points, construction work and production-queue head work, each supply source's boxes and each player's credits. Floats go in by raw bits, so a change far below `core_check`'s 1/1024 still shows at its tick. It uses Godot's `hash()` over packed arrays: the same standing as `state.hash()`, so a ring mismatch is only reported, never acted on. The ring is not in the snapshot, so no digest, trace or pin changed, and it never goes on the wire. By arithmetic, 64 ticks cover the 30-tick hash interval plus the at most 33 ticks before a mismatch is noticed, so the first differing tick should be inside the ring (not measured beyond the `perturb` run).

## Replays and cross-platform traces

A **replay** here is a run reproduced from its recorded commands alone. There is no player-facing replay viewer; replays exist as test and tooling machinery in three forms.

**Same-process repeatability.** `game/tests/test_replay.gd` builds a scripted world twice, steps both for 1200 ticks and compares them every tick. Three scenarios exist: movement of twelve units under seven move commands, an economy run (build, produce, gather, cancel, remove) and a combat run to a decided match. The hash per tick is a SHA-256 of Godot's binary serialisation of the snapshot (`var_to_bytes`), which is not `StateHash.digest`. Cases check that the hash keeps full float precision (a `1e-12` change shows) and that one changed field moves it, so the comparison cannot go blind to small drift. `test_team_match.gd` adds a longer 3v3 prefix traced every 200 ticks with `StateHash.digest`.

**Cross-platform traces.** When `WARGRID_REPLAY_TRACE` and its siblings are set, the same tests write their rows to a file. CI does the following with them:

- Linux and Windows each run the suite and upload their traces; the export job runs the tests again from exported builds and uploads those. The job `godot-replays` then runs `compare_replays.py` across all of them. The export job also plays the netplay `match` and `perturb` scenarios with the exported binaries, and `godot-replays` compares the two platforms' match hash logs.
- Hosted macOS runners failed to start reliably, so macOS is checked locally: `sh tools/compare_local_traces.sh RUN_ID` downloads that CI run's Linux and Windows traces, runs the suite locally with trace paths set, compares all three, then exports a macOS build and runs a live netplay match whose hash log is compared as well.

Evidence so far: movement, economy and combat traces matched exactly on Linux x86, Windows x86 and macOS ARM ([blueprint §3](../blueprint.md#3-engine-language-tools), written at an earlier milestone), and native editor, native release and both web builds gave equal digests on eight workloads ([performance ledger](../reference/performance.md), "Technology findings").

**Live clients and the oracle.** The headless client, driven by the netplay script, can write every command it applied and every hash it computed. Given a command log (`--replay-log`), it can instead run a fresh simulation from those commands alone, the *oracle*, and write its digest rows. The `match` scenario requires both live clients and the oracle to produce identical rows, and the script pins the match's end tick. That shows a networked match equals a plain local replay of its own command stream, so the network layer changed nothing.

The oracle takes optional arguments. `--factions A,B[,C...]` builds the offline skirmish instead (the player's seat with faction A, then one bot seat per further entry, all on team 2 as `MatchSettings.teams(1, n - 1)`; an offline session row passes its bots this way and never `--bots`), `--bots PLAYER:FACTION[,..]` adds bot players 3 and up to the two seats on the 2v2 teams `[1, 1, 2, 2]` (not together with `--factions`), `--seed N` picks the start spots, `--starts A,B[,...]` instead seats player N on start A, B and so on, as the record says they played (a record from before start pick has none and follows the rule), `--oracle-ticks N` stops the replay at that tick (a 2v2 log that is cut short ends `oracle_overrun`, not `match_over`), `--state-ticks` prints one summary line per listed tick, and `--snapshot-dir` also writes that tick's full snapshot as JSON. Unless the log fails to decode, it ends by printing `ORACLE FINAL <tick> <digest>`, which a caller can compare with a recorded digest. `--ring-log FILE` also writes one ring hash per tick, which `desync_bisect.py` compares.

Playtest sessions use this. `tools/replay_session.sh` unpacks each recorded match with `tools/playtest_session.py` and replays it through the oracle, printing `REPLAY MATCHED` or `REPLAY DIFFERS`. The command-log writer `Lockstep.log_lines` is shared by the game and the headless client. Offline, the log is the commands the simulation accepted, the player's and the AI opponent's. The pump stamps the player's commands with the tick and, because the offline driver's job asks for it (`stamp_sequence`), the next sequence number; the AI sets its own. A command without a sequence that reaches the pump from any other source is refused as "Missing field: sequence", the same answer the oracle and the headless client give. The playtest record gets the log from `SimPump.record()`, a query job, and the header (mode, factions, `teams`, `bots` and `starts`, the start seat of each player as played) from a separate call that builds no log; `replay_session.sh` passes `starts` as `--starts`, and `desync_bisect.py` passes a desync report's `starts` the same way, with its `bots` as `--bots` (the online driver's report names them in a team game), so a match with picked starts replays on them. Once the pump has failed, the offline driver files its own copy of the accepted commands instead, because a stalled worker may still write the recorder's log, so a frozen match's record still replays to its last hash row (`test_sb6_stall_record_replays`). Online, the log is every command both machines applied in tick order, and in a 2v2 that includes the bot orders: the host's bots plan their orders and send them in the host's frames stamped with the bot's player, so a replay never runs bot code, it reads the bots' orders from the log like any player's (chapter 11). The header's `teams` lists each player's team (`[1, 2]` offline and in a 1v1, `[1, 1, 2, 2]` in a 2v2) and `bots` the bot players with their factions (`[]` offline and in a 1v1); `replay_session.sh` hands the bots to the oracle as `--bots`, so a recorded 2v2 replays to its `end_digest` (`test_online_2v2_record_replays`).

**A replayed session names the first differing 30-tick row, not just that it differs.** The final digest alone says "differs" and nothing more. So the offline driver also records `Simulation.tick_hash()` at every tick that is a multiple of 30: the same value a ring row holds for that tick, computed on demand, because the ring itself stays off offline (about 0.08 ms per call on hordes300, once per 30 ticks, measured in the [tooling night verification](../reference/tooling-night-verification.md)). The rows (`"<tick><TAB><16 hex>"`) go into the match's record as `tick_hashes`, beside `end_digest`. Reading them is a pure read: `end_digest` and every pinned trace are unchanged with recording on. On leave or close, `stop()` drains the stopped pump's finished notes, so the record keeps the last row that was published and that row's commands; a card filed mid-match can still lack the last one or two rows that were published but not yet drained (an accepted deviation, see the SB6 section of the [verification note](../reference/sim-boundary-verification.md#sb6)). Online matches store no rows; they keep the desync report above.

On replay, `replay_session.sh` asks the oracle for its per-tick ring (`--ring-log`) and runs `playtest_session.py --compare-hashes` over the recorded rows and the ring. Three outcomes beyond a match:

- `REPLAY DIFFERS <k> first differing row at tick 90, last equal row at tick 60 (recorded on build <build>)`: the split lies in the 30 ticks after the last equal row (ticks 61 to 90 here). The recording keeps one row per 30 ticks and the oracle's ring is the replay side only, so nothing between two recorded rows can be compared; finding the exact tick would need a rerun bisect, which was dropped ([STATUS F15](../STATUS.md)). A desync report can name the exact tick because it carries both clients' rings.
- `first differing row at tick 30, no earlier recorded row`: the very first row already differs, so suspect the start state or the hash itself (map, seed, starts, what the hash reads) before a late bug.
- `REPLAY DIFFERS <k> recorded=… replayed=…` followed by `no recorded row differs (last row tick N); the difference is after tick N or in unhashed state`: every row matched and only the final digest differs. Rows come every 30 ticks, so the cause sits either in the ticks after the last row or in the ring's blind spot (status, combat timers, paths, containers), state the hash does not read. A match with an empty row list (under 30 ticks) prints `no hash rows recorded` instead.

A recorded row beyond the replay's last tick reads `replay ended before tick T` and counts as a difference; a malformed row, a missing hash file or a crash of the compare ends as `REPLAY FAILED`. A session recorded before this change has no rows and keeps today's final-digest check. Like the ring, the rows are only compared between builds of the same engine version; a recording from another Godot version can differ at the first row.

## Engineering depth

**Floats, not fixed-point.** The simulation uses ordinary floats under the rules above, and the move to integers is tied to a port to another language ([decision](../reference/design-answers-2026-11-08.md#simulation-core-and-state-digest-user-2026-11-09-late-evening)). The bet is that the platforms Wargrid targets agree when the code sticks to basic arithmetic and `sqrt`, which the traces above support. The rules note lists the couplings that hold the bet together: `Vector2` rounds to 32-bit at construction (65 `Vector2(` sites under `game/scripts/simulation`, counted at this commit), Godot's A* breaks ties its own way, and fused multiply-add was checked absent on macOS arm64 under Godot 4.7.2. Each is a fact a native port must reproduce, and an engine upgrade must re-check.

**What the digest cannot see.** It samples once per interval, so a divergence is found at the next hash tick, not at its cause; and a desync that happens and cancels out between two samples would pass (reasoning from the design, no such case is recorded). Reducing the interval costs more digests: the research note measured one digest at about 0.14 ms p99 with 200 entities on Apple M6 and the lockstep overhead at 0.067 ms against a 0.6 ms budget on that machine ([research §1](../reference/state-digest-research.md)); the ledger owns current numbers.

**Insertion order is behaviour.** Godot dictionaries iterate in insertion order and Godot's hash includes it. The rules note lists the sites that iterate keys unsorted; two in `combat.gd` collect damage per target and rely on that order being the same on every peer. It is, as long as shots are produced in a deterministic order, which the sorted-id loops of chapter 4 provide.

**Zero Hour.** Zero Hour checksums its state too, but per class through a hand-written transfer routine, every 100 frames (`NET_CRC_INTERVAL`); Wargrid hashes the whole snapshot every 30 ticks, so a field added to the state is covered without remembering to list it. Evidence and the option comparison: [digest research](../reference/state-digest-research.md), questions 2 and 4.

**Open verification.** One mixed match has been played by hand: the WASM build in a browser against the native macOS build through the live relay, about ten minutes with fighting on both sides, and no desync ([development notes](../development.md)). That is one manual playtest, not a CI guarantee. A browser-to-browser match is still unverified, and no CI job compares runtime digests.

## Where in the code

- `game/scripts/simulation/state_hash.gd` — `digest` (the 16-character fingerprint), `core_check` (the narrow FNV series), `_mix` (float quantisation).
- `game/scripts/simulation/simulation.gd` — `next_random`, `RNG_SEED`, `_rng` (snapshot field `rng`), `snapshot`; `_tick_hash`, `hash_ring`, `HASH_RING_SIZE` (the per-tick ring), `tick_hash` (the same value on demand). `match_stats`, `_match_stats` (display-only counters, outside both). `_vision_pass`, `_fog` (the snapshot field `fog`), `fog_mismatches`, `_check_fog` (tests only).
- `game/scripts/simulation/fog.gd` — `snapshot` and `_team_snapshot` (the hashed fog), `verify` (the rebuild check), `_disc`, `_isqrt` (integer discs), `TeamFog.piles` (display-only).
- `game/scripts/simulation/start_spots.gd` — `assign`: the only seeded Godot RNG, setup only.
- `game/scripts/match_settings.gd` — `starts`: where the relay seed reaches `StartSpots`.
- `game/scripts/net/lockstep.gd` — `finish_tick` (hash on hash ticks, from the job's digest when given), `wants_snapshot`, `take` and `_verify_hashes` (a quiet take leaves a mismatch undecided), `desync_report` (carries `hash_ring` when given a simulation), `hash_rows`, `command_log`, `log_lines`.
- `game/scripts/match/online_driver.gd` — `_report` (ring from a query job), `_write_report`: writes or downloads the desync JSON.
- `game/scripts/net/headless_client.gd` — `_test_hooks` (`perturb-at-tick`), `_replay_oracle`, `_oracle_sim`, `_state_row`, `--ring-log`, `--hash-log`, `--command-log`, `--replay-log`, `--factions`, `--starts`, `--state-ticks`, `--snapshot-dir`.
- `game/scripts/match/offline_driver.gd`, `game/scripts/match/sim_pump.gd`, `game/scripts/match/match_screen.gd` — `want_tick_hash` jobs every 30 ticks, `tick_hashes` in the record; `offline_driver.record` and `_keep` (a failed pump's record takes the driver's copy of the drained commands), `stop` (drains the stopped pump's notes).
- `tools/replay_session.sh`, `tools/playtest_session.py` — `replay_rows`, `--compare-hashes`: replay a playtest session's matches through the oracle and compare the recorded hash rows.
- `tools/test_sim_math.py` — the static determinism check (`CLOCK`, `RNG`, `NATIVE_HASH`, banned maths).
- `tools/compare_replays.py` — `compare_traces`, `read_trace`: first diverging tick across traces.
- `tools/compare_local_traces.sh` — the macOS-versus-CI comparison.
- `tools/desync_diff.py` — `first_difference`, `_walk`, `ring_divergence`: first differing ring tick and path between two reports.
- `tools/desync_bisect.py` — `_bisect`, `replay`, `seat_verdict`: replay a report's command log through the oracle and name the first divergent tick and field; `--client-b` compares two clients.
- `tools/run_netplay.sh` — scenarios `match` (oracle equality) and `perturb` (deliberate desync, ring tick and bisect lines asserted).
- `game/tests/test_replay.gd` — R1 to R5: repeatability, trace output, hash sensitivity.
- `game/tests/test_state_hash.gd`, `game/tests/test_team_match.gd`, `game/tests/test_lockstep.gd` — pinned digest, team and 2v2 traces, `test_desync_detected`, `tick_hash` equals the ring row and recording changes no digest.
- `game/tests/test_playtest_replay.gd`, `tools/test_playtest_session.py` — recorded rows, the first-differing-row report and the `replay_session.sh` lines.
- `.github/workflows/ci.yml` — jobs `godot-tests`, `godot-export`, `godot-replays`.

## Further reading

- [Determinism rules](../reference/determinism-rules.md) — the rule list, couplings, and the specification of the proposed own digest.
- [State digest research](../reference/state-digest-research.md) — what the built-in hash does, the options compared, the recommendation.
- [State digest and golden scenarios plan](../superpowers/plans/2026-11-09-state-digest-golden-scenarios.md) — approved, not started.
- [M5 online](../reference/m5-online.md) — desync findings from the first online matches.
- [Performance ledger](../reference/performance.md) — native and web digest equality.
- Previous: [4. The tick](04-the-tick.md) for the sorted order the rules rely on. Next: [11. Multiplayer](11-multiplayer.md) for packets, relay and input delay.

---
Checked against the P28 hardening working tree over `89fcd7c6` (branch `p28-units-leave-door`, 2026-12-03) for the S1 and TT1 end ticks of the pinned core series; `2f20f5c2` (branch `p22-fog-of-war`, 2026-11-30) for the dirty viewers and the last-seen tracker; the P22 hardening working tree over `4e53ffc7` (branch `p22-fog-of-war`, 2026-11-30, with its staged trace pins) for the fog state, the display-only pile memory and the S1 end tick; the SB5b gate fix working tree over `ec21fac3` (2026-11-28) for the owner-thread sentence; the P20 follow-up working tree over `cc627f39` (branch `p20-followup`, 2026-11-27) for bot start placement; the P20 slice 2 gate fix working tree over `1e5caaff` (branch `p20-lobby`, 2026-11-27) for the desync report's `bots` and the one `--starts` split; the P20 slice 2 working tree over `2d5bf56d` (branch `p20-lobby`, 2026-11-27) for the chosen and closed starts, `--starts` and the header's `starts`; the P20 lobby fix round 1 working tree over `e150751a` (branch `p20-lobby`, 2026-11-26) for the `--factions` seat rule; `60b6674`; the pinned core series and the team traces against `5431c936` (branch `p7-enemy-bots`); the session hash rows and the replay compare against `7ab22353` plus the gate fix round (tooling night, merged to `main` 2026-11-21); the unhashed-counter passage against `0b1e03e`; the offline ring switch against `f46993b`; the digest and report passages for the game's online driver against `dfea626` (SB4, now merged to `main`); the stamp-on-request and log passage against `4bcdf99` (Pump hardening, on branch `pump-hardening`). Also checked against `9ff59265` (branch `p7-2-team-online`) for the oracle's `--bots`, `--seed` and `--oracle-ticks`, the record header's `teams` and `bots`, and the bot orders in the host's frames. Also checked: the owner-thread bullet against `86d4eb36` (branch `sim-boundary-sb5a`, SB5a; the docs commit follows). Also checked: the failed-pump command-log clause against the SB6 working tree over `5e693eb0` (2026-12-01), `game/scripts/match/offline_driver.gd` (`record`, `_keep`, `stop`), and the leave drain and the hash-row sentences against the same tree (`test_sb6_leave_keeps_last_hash_row`, `test_sb6_stall_record_replays`). Files: `game/scripts/simulation/fog.gd`, `game/scripts/simulation/containers.gd`, `game/scripts/simulation/construction.gd`, `game/tests/test_fog_of_war.gd`, `game/tests/test_skirmish_match.gd`, `game/scripts/match/offline_driver.gd`, `game/scripts/match/match_screen.gd`, `game/scripts/match/sim_pump.gd`, `game/scripts/simulation/skirmish.gd`, `game/scripts/simulation/state_hash.gd`, `game/scripts/simulation/simulation.gd`, `game/scripts/simulation/start_spots.gd`, `game/scripts/match_settings.gd`, `game/scripts/net/lockstep.gd`, `game/scripts/net/headless_client.gd`, `game/scripts/match/online_driver.gd`, `game/scripts/launcher.gd`, `game/scripts/presentation/sound_director.gd`, `tools/test_sim_math.py`, `tools/compare_replays.py`, `tools/compare_local_traces.sh`, `tools/desync_diff.py`, `tools/desync_bisect.py`, `tools/run_netplay.sh`, `tools/replay_session.sh`, `tools/playtest_session.py`, `tools/run_python_checks.sh`, `game/tests/test_replay.gd`, `game/tests/test_state_hash.gd`, `game/tests/test_team_match.gd`, `game/tests/test_lockstep.gd`, `game/tests/test_playtest_replay.gd`, `tools/test_playtest_session.py`, `game/tests/test_match_stats.gd`, `.github/workflows/ci.yml`
