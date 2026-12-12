# P9 You and two friends vs three bots: slice plan (2026-12-13)

Build plan for the first playable slice in the [one page](../specs/2026-12-13-p9-three-friends-one-page.md). Branch `p9-three-friends`; citations are at `32107ad5`. Builders run on Sonnet; launcher and lobby work on Opus ([AGENTS.md](../../../AGENTS.md) "How a package runs" step 4). Relay, protocol, input and HUD diffs get an Opus (high) review per task (step 3). Test output goes to a file and is judged by its exit code. Every suite, netplay, conformance and lint call takes `timeout: 600000`.

## Before the build: owner answers

The morning selector round asks the [one page's owner questions](../specs/2026-12-13-p9-three-friends-one-page.md#owner-questions) 1-12. Each answer goes into the [design answers](../../reference/design-answers-2026-11-08.md) and the P9 row ([packages](../../packages.md):59) at once, in player words. That includes the protocol number: under question 1 b, the row's "protocol 3" becomes 4, and P8's row (:60) follows. While there, the row's `relay/room.go:213` becomes `:241`.

| Task | Waits for |
|---|---|
| 1 Per-room seat count in the relay | nothing |
| 2 Protocol number and handshake | question 1 |
| 3 Start rule and live capacity | question 2 |
| 4 G6 pins | nothing (written tonight) |
| 5 Three-human lobby | questions 2, 11; row looks re-picked at task 8 |
| 6 In-match texts, rematch line, 3-client scenario | question 10 for the rematch line |
| — cut line — | |
| 7 Empty slot to a bot | questions 2, 6 |
| 8 Pair look | tasks 5-6 (and 7 if built) |
| 9 Owner match | question 12; tasks 1-6 |

## Tasks

### 1. Per-room seat count (relay)

- `relay/room.go`: give the room its own `capacity`. A protocol 2 or 3 room keeps `cfg.seats` from `create` (`:663-674`). Admission (`:247`), the start (`:369`) and `everySeat` (`:501-512`) read the room's `capacity`, not `r.cfg.seats`.
- `relay/envelope.go`: parse the creating hello's `capacity` (`:99-109`). A join that carries one is refused, and so is a create outside 2..3; both reuse "invalid message".
- Red first, written with this task (none was written tonight, since every way to ask for a 3-human room needs the protocol number or the capacity field): in `relay/lobby_test.go`, one relay serves a 2-human and a 3-human room at once; the third join to the 2-human room gets "match full", and the 3-human room admits it and starts with `[1,2,3]`. The hello shape follows task 2.
- Stays green: T5's pin `TestLegacyRoomsKeepTheRelaySeatCount` (`relay/lobby_test.go`), `TestProtocol2WelcomeBytesUnchanged` (`relay/lobby_test.go:42`), `TestStartListsOnlyPresentSeats` (:108), every `relay/rematch_test.go` case.

### 2. Protocol number and handshake (question 1)

- Under b (protocol 4):
  - `relay/room.go:21`: add the new number beside `lobbyProtocol`; the registry gate (`:631-632`) admits 2, 3 and 4.
  - `game/scripts/net/wire.gd:3`: `PROTOCOL` becomes 4.
  - The unsupported probe moves from 4 to 99 (`protocol/conformance/conform.go:241-245`, `relay/envelope_test.go:96-97`).
- Under a (extend 3): the creator's `welcome` must carry `capacity`. When it is missing, `launcher.gd` `_welcome` (`:1380`) closes and shows `OLD_RELAY` (`:111`).
- Either way, `welcome` adds `capacity` and `seats` (`relay/room.go:261-262`), and `wire.gd` validates both, ints in range (`MAX_SEATS`, `:6-7`).
- `protocol/vectors/`: new `hello_capacity.json` and `welcome_capacity.json`, plus `invalid_capacity_*.json` for a missing, zero, fractional, string or oversized value. The existing vectors keep their bytes.
- `protocol/conformance/lobby.go`: a 3-human case beside the 2-seat one (`:53`).
- `tools/run_conformance.sh`: unchanged profiles; the new case runs in `LOBBY`.
- Tests: `relay/envelope_test.go` hostile cases for `capacity` and `seats`, and `game/tests/test_wire.gd` decode cases. These are written with the task, since the wire shape waits for question 1.

### 3. Start rule and live capacity (question 2)

- Under b (live room):
  - `relay/room.go` `onSettings` (`:296-315`) reads the message's top-level `capacity`. It refuses a value below the present count or outside 2..3. Otherwise it stores the value and forwards the settings bytes as today.
  - `onStartRequest` (`:361-372`) starts when present equals `capacity`.
- Under a (start on fill): `capacity` is fixed at create, and the room starts on admission of the last seat, like protocol 2 (`:272-278`). In that case `launcher.gd` must wait for the last guest's pick inside the start; that is a design note for the day if a is picked.
- Tests, owner-dependent and written with the task, in `relay/lobby_test.go`:
  - `TestStartWaitsForRoomCapacity`: a 3-capacity room ignores `start_request` with two seats and starts with three.
  - `TestCapacityChangeRefusedBelowPresent`.
  - `TestCapacityChangeLetsAThirdJoin`.

### 4. G6 pins (rider #81)

T5's pins `TestThreeSeatHashWithDeadSeat` and `TestThreeSeatHashAcrossMidMatchLeave` in `relay/hash_test.go` are green today and must stay green through tasks 1-3:

- a 3-seat comparison where one seat is refused (dead) mid-match, which "still counts until the socket closes" (`relay/room.go:48`);
- a 3-seat comparison across a mid-match leave, whose pending entries are cleared (`:567`).

Nothing is built for them.

### 5. Three-human lobby (launcher; Opus)

`game/scripts/launcher.gd`:

- **Friend state:** the `_friend` bool (`:154`) becomes the set of present guest seats. `_friend_in`, `_used` and `_kept` (`:322-329`) and `_set_friend` (`:1395-1403`) change with it, as do the `joined`/`left` handlers (`:1361-1367`).
- **Rows:** a friend row per slot (`:536-540`). Bots are numbered after the humans (`:541-542`, `:716`, `:1499`). `HOST_BOTS` becomes 3 (`:96-97`), so `_cap_for` becomes `mini(HOST_BOTS, starts - humans)` (`:317`).
- **Guest side:** guest rows come from the settings' humans and bot teams (`:546-554`), and `_take_settings` passes the human count (`:1416`).
- **Start gate:** Start match is enabled when present equals capacity (`:468`).
- **Texts:** `DID_NOT_JOIN`, `FRIEND_WAIT`, `INVITE_TIP` and the friend cues (`:54-56`, `:80`, `:99-100`, `:108`) become plural-safe, starting from the one page's wording.
- **Colours:** `game/scripts/presentation/palette.gd` colours the third human and the third bot (`:40`, `:50-53`), using the one page's starting values.
- **Settings:** `game/scripts/match_settings.gd` gains an explicit human count wherever the default 2 is assumed (`:46`).

Tests:

- Turns green: T5's `test_lobby_third_human_seat_fits` in `game/tests/test_launcher.gd` (guest side). At main's `SIZES` (`:42`), a guest welcomed at seat 3 with bots 4-6 on Ashfall is accepted and its page passes the layout checks. Today `_take_settings` assumes two humans (`:1416`) and refuses it with `BAD_BOTS`. It does not count human rows. If task 2 makes `welcome` require `capacity` or `seats`, only its fixture `_lobby_guest` gains those fields.
- Owner-dependent, written with the task: Host game offers a second friend slot (question 2).
- Owner-dependent, written with the task: row geometry (each friend row's height, label and action column against the bot rows), and the start gate per question 2.
- Re-pins expected: every test reading the single "Friend" row or `_friend` (find them with `rg -n '_friend|"Friend"' game/tests/test_launcher.gd`).

### 6. In-match texts, rematch line, 3-client scenario

- `game/scripts/match/online_driver.gd`:
  - `teammate()` (`:357-361`) becomes a list.
  - The waiting and out lines (`:464`, `:472-474`) name the seat.
  - `rematch_line` (`:341-347`) keeps a set of seats that pressed Play again, read from `again {seat}` (`:67-69`), and names them per question 10.
- `game/scripts/net/headless_client.gd`: `--seats` goes into the creating hello as `capacity` (`:102`, `:194`). Bots may start after the human count (`:510-511`), and the oracle takes the human count (`:258`).
- Turns green: T5's `trio-bots` scenario in `tools/run_netplay.sh`. Three clients on Ashfall with three host-run bots, stopping at tick 900. It checks for equal hashes across s1, s2 and s3, bot orders 4-6 in s2's command log, no relay `DESYNC` and no `lead bound`. Today it fails in about 22 s with "no match code": the host refuses `--bots` player 4 (`headless_client.gd:511`).
- This task adds three things: the human-count flag for the headless client and its oracle (`:258`); the oracle step in `trio-bots`, so it also compares against a replay; and the scenario in the CI loop (`.github/workflows/ci.yml:283`).
- Re-pins expected: `game/tests/test_online_scene.gd` cases reading "Your friend" or "your teammate".

**Cut line.** Tasks 1-6 make a match of three humans and three bots, with Start on a full room.

### 7. Empty slot to a bot (G2; questions 2, 6)

- `launcher.gd`: an empty friend row gets "Make it a bot". It sends `settings` with `capacity` one lower and a bot row holding the empty slot's player number, with the team question 6 sets.
- `match_settings.gd:60-67`: bot players are "every player that is not a seat", not `seat_count + 1 + i`.
- Teams travel in the settings and are read in `launcher.gd:1529`, `online_driver.gd:366-367` and `headless_client.gd:216`, `:240` through `MatchSettings.teams(..., bot_teams)` (`match_settings.gd:39-44`).
- `Lockstep.for_start` needs no change (`lockstep.gd:58-64` already hands non-seat players to seat 1).
- Tests, written with the task:
  - `test_lobby_empty_slot_to_bot` in `game/tests/test_launcher.gd`;
  - `test_bots_fill_the_missing_seat` in `game/tests/test_match_settings.gd`;
  - relay `TestCapacityLowerStartsWithPresentSeats` (seats `[1,3]`, capacity 2);
  - netplay `trio-bot-swap` (seat 2 leaves before the start, the host converts, and seats 1 and 3 play with bot player 2 to a fixed tick with equal hashes).

### 8. Pair look (step 2)

Offscreen captures at play zoom, in one batch with no visible window:

- the host lobby with two friends present, one friend missing, and (if task 7 was built) the converted bot;
- the guest lobby;
- the result panel's rematch line.

Each is captured at 1280x720 and 1920x1080 beside today's lobby at the same scale and framing, anchored on the Players heading, with the 2026-11-26 lobby-look round pictures as the reference. Each visual number from the one page gets one image with its starting value. A difference from a picked picture is reported as "differs". The player-experience reviewer runs once over the whole branch after the owner's match, not here (step 2, package branch).

### 9. Owner match

- Before the match, `sh tools/warroom_open.sh` shows no unrecorded round.
- The match brief gives:
  - the build sha;
  - the relay (question 12);
  - the decisions in the P9 row, and whether the build has each;
  - the raw picks of any round this package ran (`sh tools/warroom_open.sh <round>`).
- Three humans and three bots on Ashfall, desktop, Mac host, for ten minutes.
- Work on the package stops until the match. Measuring and polishing come after it and aim at what it showed.

## Verify (each task, then the whole branch)

```sh
cd relay && go test -race ./... > ../build/p9-relay.log 2>&1; echo "exit=$?"
cd relay && golangci-lint run > ../build/p9-lint.log 2>&1; echo "exit=$?"
sh tools/run_conformance.sh > build/p9-conformance.log 2>&1; echo "exit=$?"
for s in trio-bots trio-play-on trio-left-first trio-result lobby lobby-left lobby-pick lobby-host-leaves team rematch version; do sh tools/run_netplay.sh "$s" > "build/p9-netplay-$s.log" 2>&1; echo "$s exit=$?"; done
WARGRID_TEST_ONLY=test_launcher sh tools/run_tests.sh > build/p9-launcher.log 2>&1; echo "exit=$?"
sh tools/run_tests.sh > build/p9-suite.log 2>&1; echo "exit=$?"
sh tools/run_checks.sh > build/p9-checks.log 2>&1; echo "exit=$?"
```

Add `trio-bot-swap` to the netplay loop once task 7 is built. Run the netplay loop after every relay or launcher task, not only at the end.

## Harden once, at the end (step 3)

After the owner's match and the later P9 items it leads to:

- **Pins and traces:** the `team` digest and the match-family end tick unchanged unless re-pinned on purpose.
- **CI:** CI on Linux and Windows, plus `sh tools/compare_local_traces.sh <run id>` for macOS.
- **Reviews:**
  - one fresh Opus review of the whole branch; its brief names, for each new test, the production change that makes it fail;
  - Gemini 4 Neon (high) through `agy` as the second gate reviewer, since the branch touches the relay, the protocol and the launcher (recipe `agy-handoff.md`, private), or the reason it was skipped;
  - the player-experience reviewer once over the whole branch.
- **Benchmark:** `PERF_LABEL="P9 three friends" sh tools/run_benchmark.sh`, the rendered log recorded with `python3 tools/perf_record.py` and `python3 tools/perf_chart.py`, and a Steam Deck frame-goal rerun (presentation changes), as a night job if it does not fit the day.
- **Docs:**
  - [guide 11](../../guide/11-multiplayer.md) updated ("Seats and start" :137, "Capacity and availability" :267, the netplay scenario list :174) with its `Checked against` footer;
  - one STATUS line;
  - the P9 and P8 rows' protocol wording.
- **Merge:** squash-merge after the tag `p9-three-friends-tip`, per [AGENTS.md](../../../AGENTS.md) "Reference handling and Git".

## Not in this plan

- The G7 diagnostics (fingerprint, command digest, lanes, full hostile table and `parseEnvelope` fuzz target).
- G8 eviction, G9 teammate strip, and the Q9, Q8 and Q10 builds with the reason line.
- G5's gate measurements and G3's exit gate.

These are later in P9, after the owner's match, each with its own task list then.
