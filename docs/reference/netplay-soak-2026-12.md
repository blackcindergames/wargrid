# Netplay soak spike (December 2026)

Evidence file of the spike branch `spike-netplay-soak` (tree over `68092936`, P9's last green, with commits `29b34519` to `424898b7`). Nothing here is a package decision; the owner decides at harden whether the pacing change and the tools join P9.

## Question

Does a three-seat online match across continents, played at a real player's pace through the P9 test relay, hold: command latency, waits, drops and desyncs? Until now every netplay scenario ran `--uncapped` on one machine, almost always over loopback (a match can name another relay with `WARGRID_RELAY_URL`) ([netplay-stress.md](netplay-stress.md)).

## Setup

- **Seats:** the host in Frankfurt (GCP `europe-west3`, c4d-standard-2), a guest in Northern Virginia (`us-east4`, c4d-standard-2) and a guest in Hamina (`europe-north1`, e2-standard-2). Godot 4.8 stable, headless, the tree imported on each VM.
- **Relay:** the P9 test relay, a Fly app separate from production.
- **Match:** Ashfall, seed 7, three humans (seats 1 to 3) with `--seat-script opponent`, three bots on players 4 to 6 (`china`, `frc`, `usa`), host on `--pump`, `--stop-at-tick 54000` (30 minutes at 30 Hz), wrapper cap 45 minutes.
- **Pacing:** capped, real time. On this branch the headless client steps like `OnlineDriver`: one tick per physics frame plus its bounded catch-up (`_pace_credit` in `game/scripts/net/headless_client.gd`, using `OnlineDriver.MAX_CATCH_UP_CREDIT` and `CATCH_UP_STEPS`). No `--uncapped`.
- **Telemetry:** each client writes `telemetry-seat<N>.json` on every `_finish` end (not when a client is killed or sent SIGTERM, and only with `--report-dir`): `seat`, `end`, `reason`, `tick`, `connected_ms`, `command_n`/`command_p50_ms`/`command_p95_ms` (command latency, from issue to execution), `rtt_n`/`rtt_p95_ms`, `waits` (episodes where `take()` blocked on a peer frame), `wait_p95_ms`, `waits_over_100ms`, `longest_wait_ms`, `frames_sent`, `frames_received`, plus map, seed, starts, seats, bots and teams.
- **Oracle:** `tools/soak_report.py` replays the host's command log offline with the recorded setup to the host's end tick and compares state hashes row by row, each seat pairwise against the oracle up to the shorter of the two logs.

## The three distance runs

All three had equal hashes on every compared row (seats and oracle); no run ended in a desync. Cmd is command latency p50/p95 in ms, wait columns are `waits` / `longest_wait_ms`.

| Run | Tree | Seat (city) | Cmd p50/p95 | RTT p95 | Waits / longest | End | End tick |
|---|---|---|---|---|---|---|---|
| 1 | `29b34519` | 1 Frankfurt | 167.7 / 179.2 | 7.5 | 0 / (none) | ended_left, "player 3 disconnected" | 3972 |
| 1 | | 2 Virginia | 165.2 / 172.2 | 96.7 | 2 / 9798 | ended_left, "player 3 disconnected" | 3972 |
| 1 | | 3 Hamina | 164.5 / 171.7 | 36.9 | 3929 / 4998 | ended_relay, "connection to relay lost" | 3977 |
| 2 | `29b34519` | 1 Frankfurt | 169.7 / 178.0 | 7.0 | 0 / (none) | match_over | 31508 |
| 2 | | 2 Virginia | 164.3 / 171.5 | 94.3 | 67 / 200 | match_over | 31508 |
| 2 | | 3 Hamina | 163.8 / 170.5 | 50.0 | 46 / 200 | match_over | 31508 |
| 3 | `36c7fa1a` | 1 Frankfurt | 169.7 / 177.4 | 6.9 | 10 / 4927 | ended_relay, "connection to relay lost" | 14660 |
| 3 | | 2 Virginia | 164.7 / 172.2 | 93.4 | 7 / 9860 | ended_left, "player 1 disconnected" | 14655 |
| 3 | | 3 Hamina | 163.5 / 171.2 | 39.2 | 129 / 9806 | ended_left, "player 1 disconnected" | 14655 |

| Run | Wall time | Rows compared (3 seats + oracle) | Result |
|---|---|---|---|
| 1 | 2.5 min | 133 | hashes equal |
| 2 | 17.6 min, tps 29.6 to 30.0 | 1051 | hashes equal |
| 3 | 8.4 min | 489 | hashes equal, `SOAK OK` |

Run 3 also records `waits_over_100ms` (Frankfurt 3, Virginia 2, Hamina 4) and `wait_p95_ms` (Hamina 34.7).

**Caveat on waits.** Runs 1 and 2 ran before the wait-count fix. Run 1 counted a fake wait on every frame after a hiccup (Hamina's 3929 waits in 3977 ticks) and pump seats always reported 0 (Frankfurt). Only run 3's wait counts are trusted; runs 1 and 2 are good for latency, RTT, end reasons and hashes. Run 3's seat 3 count (129) is far above the others (10 and 7) and has not been explained. Commit `424898b7` (worker-pump wait counting) does not touch run 3: the VMs ran the inline pump (`run_soak.sh` unsets `WARGRID_SIM_THREAD`).

Command latency sits at 163 to 170 ms p50 on all seats regardless of RTT: the relay's `inputDelay` is 4 ticks (`relay/room.go:23`, 133 ms) plus about one tick of quantisation is about 167 ms, so it is the input delay window, not the network, while RTT stays inside that window.

## The relay-drop finding

Two of three matches (runs 1 and 3) ended early without a desync. In both, one seat most likely hit the client's 5 s silence limit (`SILENCE_USEC`, `game/scripts/net/relay_transport.gd`) and ended "connection to relay lost": its longest wait was 4998.5 ms and 4926.7 ms, which matches the limit, but the end reason does not tell silence from a close (`headless_client.gd:353`, `lockstep.gd:243`). Where it was measured (run 1 Virginia; run 3 Virginia and Hamina; run 1's pump seat counted no waits), the other seats waited about 9.8 s, which matches the relay's 10 s silence deadline (`WARGRID_SILENCE_MS`, default 10000, `relay/main.go:226`, armed at a seat's first tick frame, `relay/room.go:430`), so the path probably went dead both ways. Run 2 played the whole match clean. The seat that dropped differed (Hamina, then Frankfurt), and Hamina's log shows no error before the drop in run 1.

Cause unknown: the relay side (the relay's own log, the Fly proxy) was out of bounds during the unattended run, so where the 5 s gap starts (relay, proxy or network path) is open. Next check: read the P9 test relay's log for the drop times (run 1 gap from about 22:22:17Z, Hamina ended 22:22:23Z; run 3 gap from about 23:24:24Z, Frankfurt ended 23:24:30Z; both 2026-12-13, from the clients' own end lines), and rerun with a ping or frame timestamp trace on the dropped seat. Until then it is an open item for the friends' match, not a closed one.

## B4: trio-ai sweep on one machine

The `trio-ai` scenario of `tools/run_netplay.sh` runs the trio-bots setup with `--seat-script opponent` on all three seats, so every player gives orders, with hashes compared across seats and an offline oracle. It runs `--uncapped` (`run_netplay.sh` starts every client so), so it tests determinism and end rules, not pacing. Job shape: seeds 1 to 400, maps ashfall and flashpoint, five bot faction sets, 3000 and 9000 ticks, five matches in parallel (`xargs -P 5`) on one 16-vCPU lab VM (GCP `europe-west1`, c4d-standard-16). Each match writes a row to `results.tsv` (code, DESYNC count, seconds, verdict); failed matches keep their logs.

The job stopped at its 03:00Z time cap after 2607 matches: every one passed (`NETPLAY PASSED`, exit 0), with 0 desyncs and no failure logs. Ashfall ran 1307 and Flashpoint 1300; the 3000-tick and 9000-tick lengths ran 1304 and 1303; each of the five faction sets ran 520 to 522. Seeds 1 to 131 of the planned 1 to 400 were reached. The matches' wall seconds summed to 73390 s (not game time), on tree `ae84f8e0`. The job script is private and not in this repository.

## Cost

All figures are estimates from list prices. The first set of distance VMs ran 22:17 to 22:47Z for runs 1 and 2 (about 0.5 h), the second 23:14 to 23:27Z for run 3 (about 0.2 h); together roughly EUR 0.4. The lab VM ran about 4.2 hours at about EUR 0.85 per hour, about EUR 3.5; the night came to about EUR 3.9. The night's stop was EUR 30.

## Batch not used

GCP Batch was not used: the project's 24-vCPU quota already fits the sweep on one 16-vCPU VM, and Batch would need the tree and Godot staged on each job VM and the results collected.

## How to rerun

```sh
# Local three-seat match through a local relay (about 5 s at the default 900 ticks, about 25 s at 9000 on a Mac, 45 s on average on the lab VM; env: NETPLAY_MAP, NETPLAY_SEED, NETPLAY_FACTIONS, NETPLAY_TICKS)
NETPLAY_TICKS=9000 sh tools/run_netplay.sh trio-ai

# Distance run: the tree in ~/soak and ~/bin/godot must already be on every VM
sh tools/run_soak.sh --run NAME --relay URL --cap-min 45 \
  --host VM:ZONE --guest VM:ZONE --guest VM:ZONE \
  --args "--map ashfall --seed 7 --seat-script opponent --stop-at-tick 54000" \
  --host-args "--seats 3 --bots 4:china,5:frc,6:usa --pump" --out build/soak

# Report on a copied run directory (the wrapper calls it itself)
python3 tools/soak_report.py build/soak/NAME
```

`soak_report.py` exits 1 on a hash difference, a failed oracle, a seat in the host's seats without telemetry or an `ended_desync`, and writes `soak-summary.json`.
