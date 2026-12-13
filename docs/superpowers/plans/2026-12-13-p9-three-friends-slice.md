# P9 You and two friends vs three bots: slice plan (2026-12-13)

Build plan for the first playable slice in the [one page](../specs/2026-12-13-p9-three-friends-one-page.md). Branch `p9-three-friends`; citations are at `32107ad5`. Builders run on Sonnet; launcher and lobby work on Opus ([AGENTS.md](../../../AGENTS.md) "How a package runs" step 4). Relay, protocol, netplay (task 6's online driver and headless client), input and HUD diffs get an Opus (high) review per task (step 3). Test output goes to a file and is judged by its exit code. Every suite, netplay, conformance and lint call takes `timeout: 600000`.

## Before the build: owner answers

Answered 2026-12-13 ([design answers](../../reference/design-answers-2026-11-08.md#p9-owner-questions-user-2026-12-13), the P9 row): 1 b, protocol 4; 2 b, the live room; 6a a and 6b a, the converted bot joins the humans' team and keeps the slot's number; 10 a, the rematch line names who pressed; 11 a, main's lobby; 12, an experimental relay on its own new Fly app serving 2, 3 and 4. Round `p9-lobby` is closed with whole C, slots E, to-bot F, names B and waiting C: P38's row menu comes into P9 on every row, and a follow-up answer adds "Move to other team" to the bot row menu in place of the Ally/Enemy toggle. The "under a" paths are gone from the tasks below. Questions 3-5 and 7-9 belong to later P9 work (Not in this plan).

| Task | Waits for |
|---|---|
| 1 Per-room seat count in the relay | the room's own count: nothing; its red test and the hello field: question 1 |
| 2 Protocol number and handshake | question 1 |
| 3 Start rule and live capacity | question 2 |
| 4 G6 pins | nothing (written tonight) |
| 5 Three-human lobby | questions 2 and 11, 13-16 (War Room `p9-lobby`); row looks re-picked at task 8 |
| 6 In-match texts, rematch line, 3-client scenario | question 10 for the rematch line |
| — cut line — | |
| 7 Empty slot to a bot | questions 2, 6a, 6b, 15 (War Room) |
| 8 Pair look | tasks 5-6 (and 7 if built) |
| 9 Owner match | question 12; tasks 1-6 |

## Tasks

### 1. Per-room seat count (relay)

- `relay/room.go`: give the room its own `capacity`. A room created without `capacity` keeps `cfg.seats` from `create` (`:663-674`). Admission (`:247`), the start (`:369`) and `everySeat` (`:501-512`) read the room's `capacity`, not `r.cfg.seats`. The hash comparison keeps `len(r.seats)` (`:437`); T5's `TestThreeSeatHashAcrossMidMatchLeave` fails if it reads `capacity`.
- `relay/envelope.go`: record the creating hello's `capacity` on the envelope (`:99-109`) without refusing at parse time, as `badSettings` is recorded (`:29-30`), so the registry still answers "protocol mismatch" first (`TestJoinProtocolBeatsSettings`; conformance `protocol_beats_bad_settings`, `protocol/conformance/conform.go:369-376`). The registry (`:631-632` onward) then refuses a join that carries one, a create outside 2..3, and a create without one where the protocol requires it (a protocol 3 create carries no `capacity` and keeps the process value for 0.19 and 0.20; a protocol 4 create requires one); all reuse "invalid message".
- Red first, written with this task once question 1 fixes the hello (none was written tonight, since every way to ask for a 3-human room needs the protocol number or the capacity field): in `relay/lobby_test.go`, one relay serves a 2-human and a 3-human room at once; the third join to the 2-human room gets "match full", and the 3-human room admits it and starts with `[1,2,3]`.
- Stays green: T5's pin `TestLegacyRoomsKeepTheRelaySeatCount` (`relay/lobby_test.go`), `TestProtocol2WelcomeBytesUnchanged` (`relay/lobby_test.go:42`), `TestStartListsOnlyPresentSeats` (:108), every `relay/rematch_test.go` case.

### 2. Protocol number and handshake (question 1)

- Protocol 4 (question 1 b):
  - `relay/room.go:21`: add the new number beside `lobbyProtocol`; the registry gate (`:631-632`) admits 2, 3 and 4.
  - Every lobby check compares `r.protocol` with `lobbyProtocol` exactly: `admit` (`:261`), `onSettings` (`:300`), `onPick` (`:333`), `onStartRequest` (`:365`) and `leave`'s "host left" (`:560`). Replace them with one room helper that is true for 3 and 4; left alone, a 4 room auto-starts like protocol 2 and refuses `settings`, `pick` and `start_request`.
  - `game/scripts/net/wire.gd:3`: `PROTOCOL` becomes 4.
  - Both unsupported probes move from 4 to 99: `protocol/conformance/conform.go:241-245` and `protocol_beats_bad_settings` (`:369-376`), plus `relay/envelope_test.go:96-97`.
- `admit` keeps three `welcome` shapes: protocol 2 unchanged, protocol 3 without `capacity` byte-exact P20 (`TestWelcomeCarriesLatestSettingsAndHostHearsJoined`, `relay/lobby_test.go:57`; conformance `protocol/conformance/lobby.go:24-43`), and a capacity-aware room (protocol 4) adding `capacity` and `seats`, sorted ascending with the joiner, like `start.seats` (`relay/room.go:284`).
- `wire.gd` validates `capacity` and `seats` when present, ints in range (`MAX_SEATS`, `:6-7`); they are not added to `_REQUIRED`, so legacy vectors and fixtures still decode (`game/tests/test_online_scene.gd:1106`, `:1118`; `_lobby_guest` in `game/tests/test_launcher.gd`). `_welcome` requires them for a capacity-aware room.
- `protocol/vectors/`: new `hello_capacity.json` and `welcome_capacity.json`, plus `invalid_capacity_*.json` only for shape errors both decoders refuse (zero, fractional, string, oversized). Protocol-dependent rules (a join with `capacity`, a create without it) are relay tests in `relay/envelope_test.go` and `relay/lobby_test.go`, like `badSettings` (`envelope_test.go:56-64`), because `TestVectors` (`envelope_test.go:11-33`) and `test_wire.gd` (`:104-113`) run every vector file through the parsers. `test_wire.gd:99`'s file count (32) goes up by the new files. The existing vectors keep their bytes.
- `protocol/conformance/lobby.go`: a 3-human case beside the 2-seat one (`:53`).
- `tools/run_conformance.sh`: unchanged profiles; the new case joins `lobbyCases()` (`protocol/conformance/lobby.go:61`), which runs under the `default` profile (`conform.go:905`).
- Tests: `relay/envelope_test.go` hostile cases for `capacity` and `seats`, and `game/tests/test_wire.gd` decode cases. These are written with the task, since the wire shape waits for question 1.

### 3. Start rule and live capacity (question 2)

- The live room (question 2 b):
  - The `settings` message carries a top-level `capacity`: `relay/envelope.go:119-122` parses it, `settingsMsg` gains it (`relay/room.go:73-76`), and `relay/main.go:210` passes it.
  - `relay/room.go` `onSettings` (`:296-315`) reads it. A value outside 2..3 refuses the host as today's bad settings do. A value below the present count is ignored (no store, no forward, no refusal), like an early `start_request` (`:369`): a refusal closes the host's socket (`:482-485`) and with it the room, so a friend arriving as the host converts the slot would end the lobby. Otherwise it stores the value.
  - In a capacity-aware room the forwarded frame carries it: `{"type":"settings","capacity":N,"settings":…}` (today `:308` forwards only the object). A protocol 3 room without `capacity` keeps P20's bytes and refuses a `capacity` on `settings`.
  - `onStartRequest` (`:361-372`) starts when present equals `capacity`.
  - Client: `wire.gd` validates `capacity` on `settings`; `launcher.gd`'s settings handler (`:1369`) stores it before `_take_settings`, which then checks against it; `_send_setup` (`:1297`) also sends when only the capacity changed (today `snapshot == _settings` returns early, and a slot change with no bots leaves the snapshot equal).
- Tests, written with the task, in `relay/lobby_test.go`:
  - `TestStartWaitsForRoomCapacity`: a 3-capacity room ignores `start_request` with two seats and starts with three.
  - `TestCapacityBelowPresentIsIgnored`: a join and a lowering `settings` in one read; the room survives with three seats and the guests get no lowered capacity.
  - `TestCapacityChangeLetsAThirdJoin`, and the guests receive the new `capacity` with the settings.
  - `TestProtocol3SettingsKeepP20Bytes`.
  - In `game/tests/test_launcher.gd`: a capacity-only change is sent.

### 4. G6 pins (rider #81)

T5's pins `TestThreeSeatHashWithDeadSeat` and `TestThreeSeatHashAcrossMidMatchLeave` in `relay/hash_test.go` are green today and must stay green through tasks 1-3:

- a 3-seat comparison where one seat is refused (dead) mid-match, which "still counts until the socket closes" (`relay/room.go:48`);
- a 3-seat comparison across a mid-match leave, whose pending entries are cleared (`:567`).

Nothing is built for them.

### 5. Three-human lobby (launcher; Opus)

`game/scripts/launcher.gd`:

- **Friend state:** the `_friend` bool (`:154`) becomes the set of present guest seats. `_friend_in`, `_used` and `_kept` (`:322-329`) and `_set_friend` (`:1395-1403`) change with it, as do the `joined`/`left` handlers (`:1361-1367`). `_hand_start` (`:1403`) takes the focus only when the room is full, not on every join.
- **Picks:** `_take_pick` drops every pick not from seat 2 (`:1325`); it takes every guest seat. `_reset_room` erases only seat 2's start (`:1237`); it erases every guest's.
- **Slot control and row menu** (round `p9-lobby`: whole C, slots E, to-bot F; its rules in `warroom/rounds/p9-lobby/round.yaml`): "+ Add a second friend" under Team 1 adds the second friend slot. Every row's X becomes P38's row menu: a `MenuButton` named `Menu` in the `ACTION_WIDTH` square, focusable, Enter and Space open it, its face three dots drawn as an icon (P38's one page on `p38-lobby-roster`, `docs/superpowers/specs/2026-12-09-p38-lobby-roster-one-page.md`: First playable slice item 1, and Visual numbers for the button and popup). Items: an Open friend row holds "Make it a bot" (task 7) and "Remove this friend's slot" (on the second row while both are Open, or on an Open row while the other friend is in); a bot row holds "Move to other team" and "Remove bot", and the Ally/Enemy toggle (`_make_row`, `:643-645`) leaves the bot rows. The slot change goes out as `settings` with the top-level `capacity` (task 3's send path, `_send_setup` `:1292-1301`). A filled slot cannot be removed. P38's written tests RM1-RM3 (`p38-lobby-roster` `7e5b35f8`, `game/tests/test_launcher.gd`) come over adapted to these items, and RM4 (every row menu disabled once Start match is asked) is written with them.
- **Rows:** a friend row per slot (`:536-540`), titled per question 14: the match name first on every row ("P2 · Friend", "P3 · Open"). Bots are numbered after the humans (`:541-542`, `:716`, `:1499`). `HOST_BOTS` becomes 3 (`:96-97`), so `_cap_for` becomes `mini(HOST_BOTS, starts - humans)` (`:317`). `_refresh_count`'s "1 kept for your friend" (`:362`) and `_full_reason`'s `starts - 2` (`:377`) count the friend slots.
- **No free-for-all:** with two friend slots and no bot, `MatchSettings.teams(3, 0)` gives each human its own team (`match_settings.gd:40-41`) and `_build_rows` would look up a `Team3` that does not exist (`:509`). Start stays off with `NO_BOT` ("Add a bot to play against.", `:70`) until one bot is in the room, and the row builders (`:533-556`) never emit team 3.
- **Guest side:** the guest tracks present seats from `welcome.seats`, then `joined` and `left` (today `_set_friend` returns for guests, `:1396`). Guest rows come from those seats, the settings' `players` and bot teams (`_guest_entries`, `:545-556`; `_host_pick` reads only player 1, `:1340-1343`): host, the other friend (filled or open) and You. `_take_settings` passes the human count (`:1416`). The guest footer follows question 16 (pick C: it names the missing seat, `warroom/rounds/p9-lobby/waiting.yaml`) (today `WAITING_FOR_HOST` for any guest, `:478`), and `_start_tip` labels the other guest's start as that friend's, not the host's (`:409`, `TIP_FRIENDS` `:123`).
- **Start gate:** Start match is enabled when present equals capacity and, with two friend slots, a bot is in the room (`:468`), per question 2. A host with one friend and no bot still plays today's 1v1 (`:468` gates on `_friend_in()` only; `:537` puts the friend on team 2 when there are no bots).
- **Texts:** `DID_NOT_JOIN`, `STOP_TEXT`, `FRIEND_WAIT`, `INVITE_TIP`, the friend cues and `TEAM_JOINED`/`TEAM_SPLIT` (`:54-56`, `:60`, `:80`, `:99-100`, `:108`, `:115-116`, used at `:1456`) become plural-safe, starting from the one page's wording and questions 14 and 16. `_show_ticking` expires only the two fixed cues (`:1349`), so a per-friend cue needs its own expiry.
- **Colours:** `game/scripts/presentation/palette.gd` colours the third human and the third bot (`:40`, `:50-53`), using the one page's starting values.
- **Settings:** `game/scripts/match_settings.gd` gains an explicit human count wherever the default 2 is assumed (`:46`, the bot check `:66` and the players check `:74`).

Tests:

- Turns green: T5's `test_lobby_third_human_seat_fits` in `game/tests/test_launcher.gd` (guest side). At main's `SIZES` (`:42`), a guest welcomed at seat 3 with host-shaped settings (`players` rows for 1-3, bots 4-6) on Ashfall is accepted, lists three humans in Team 1 and the three bots, and its page passes the layout checks. Today `_take_settings` assumes two humans (`:1416`) and refuses it with `BAD_BOTS`; relaxing only the bot numbers still refuses player 3's row with `BAD_PLAYERS` (`match_settings.gd:74`), so passing the human count is the fix. If task 2 makes `welcome` require `capacity` or `seats`, only its fixture `_lobby_guest` gains those fields.
- Written with the task: seat 2 sees seat 3 arrive and leave (guest side); with two friend slots and no bot, Start stays off; a pick from seat 3 reaches the host's snapshot; 1- and 2-slot host pages pass the layout checks at `SIZES`.
- Written with the task: Host game offers a second friend slot (questions 2 and 13); each row's title agrees with `ResultPanel.player_name` for its seat (question 14).
- Written with the task: row geometry (each friend row's height, label and action column against the bot rows), and the start gate per question 2.
- Re-pins expected: the X and Ally/Enemy toggle tests P38's one page lists (LL3, the X column in `test_lobby_guide`, LL5, LL6c, `test_lobby_look_lines_up`) and every test reading the single "Friend" row or `_friend` (find them with `rg -n '_friend|"Friend"' game/tests/test_launcher.gd`).

### 6. In-match texts, rematch line, 3-client scenario

- `game/scripts/match/online_driver.gd`:
  - `teammate()` (`:357-361`) becomes `teammates() -> Array[int]`, on `OfflineDriver` too (`offline_driver.gd:295`), and `match_screen.gd:267` uses it.
  - Every caller of `teammate()` uses the list: `:192` (start tick), `:289` (pings: today a ping from seat 3 never reaches the others), `:295` (`can_ping`), `:322` (leave heading), `:330-335` (leave confirmations, "Your friend already left", "ends the match for your friend"), `:342-347` (rematch line), `:470-475` (out lines) and `:481` (`_start_line`, "You and %s vs …", names one teammate).
  - "Left" checks compare all teammates, not `Lockstep.left_seat()`'s first (`lockstep.gd:253-257`), so seat 2 leaving after its defeat does not read as "your friend left" while seat 3 plays.
  - `:465` "Opponent left before the start" is said about a teammate too; the wording names the seat.
  - `rematch_line` (`:342-347`) keeps a set of seats that pressed Play again, read from `again {seat}` (`:67-69`), and names them per question 10; `create` clears it (today `_friend_again = false`, `:81`).
- `game/scripts/net/headless_client.gd`: `--seats` (default 2, `:194`, `:517`) is the one human count: it goes into the creating hello as `capacity` (`:102`); bots may start after it (`:510-511`); `_lobby_error`'s `--starts` count uses it (`:523`, today `2 + bots`); and the oracle takes it (`:258`).
- Turns green: T5's `trio-bots` scenario in `tools/run_netplay.sh`. Three clients on Ashfall with three host-run bots, stopping at tick 900. It checks for equal hashes across s1, s2 and s3, bot orders 4-6 in s2's command log, no relay `DESYNC` and no `lead bound`. Today it fails in about 22 s with "no match code": the host refuses `--bots` player 4 (`headless_client.gd:511`).
- This task adds three things: the oracle's use of `--seats` (`:258`); the oracle step in `trio-bots`, so it also compares against a replay; and the scenario in the CI loop (`.github/workflows/ci.yml:283`).
- Written with the task: a ping from seat 3 reaches seats 1 and 2 (`game/tests/test_online_scene.gd`).
- Re-pins expected: `game/tests/test_online_scene.gd` cases reading "Your friend" or "your teammate".

**Cut line.** Tasks 1-6 make a match of three humans and three bots, with Start on a full room.

### 7. Empty slot to a bot (G2; questions 2, 6a, 6b, 15)

Question 6b a: the bot keeps the empty slot's number (seats `[1,3]` with bot player 2).

- `launcher.gd`: an Open friend row's menu gets "Make it a bot" (round pick to-bot F), only while the other friend is in (question 6a: one slot). It sends `settings` with `capacity` one lower and a bot row holding the empty slot's player number, with the team question 6a sets. Under 6a a the bot cap counts enemy bots only, so the converted bot does not take one of the three (`_cap_for`, `:317`).
- **A friend arriving as the host converts:** the relay ignores a capacity below the present count (task 3), so the host's lowered capacity never lands and every later `settings` with it would be ignored too. On `joined` for a converted slot's seat, the host's launcher drops that converted bot and restores the capacity before its next send, so its later picks and bot changes reach the guests again.
- `match_settings.gd`: `refusal` takes the start's seat list, not a count (`:46`). Bot players are "every player that is not a seat", not `seat_count + 1 + i` (`:60-67`), and `players` rows are checked against the seat list, not `range(1, seat_count + 1)` (`:74`). Today a `players` row for human 3 with seats `[1,3]` and `seats.size()` = 2 (`launcher.gd:1508`) is refused as `BAD_PLAYERS`.
- A per-player team list replaces `MatchSettings.teams(seats, bot_count, bot_teams)`'s "seats first, then bots" order (`match_settings.gd:39-44`), because `Skirmish.create` reads `teams[seat - 1]` by player number (`skirmish.gd:104-106`). With seats `[1,3]` and bots `[2,4,5,6]` today's order puts bot 2 on the humans' team and human 3 on the bots'.
- The list reaches every match start: `launcher.gd:1529`, `OnlineDriver.create` (`online_driver.gd:76`, which takes no teams today; `:91`, `:366-367`), `match_screen.gd:265` and its rematch (`:990-993`), and `headless_client.gd:214-216`, `:221` (`--pump`), `:240`. Counts derived from `seats.size()` (`online_driver.gd:91`, `headless_client.gd:214`) become counts of players.
- `palette.gd:50-53`: `team_colours` gives bots enemy slots by index; a bot on the humans' team keeps the cool hue of the slot it fills (one page, Visual numbers).
- `Lockstep.for_start` needs no change (`lockstep.gd:58-64` already hands non-seat players to seat 1).
- Tests, written with the task:
  - `test_lobby_empty_slot_to_bot` in `game/tests/test_launcher.gd`, asserting the bot's team and its colour family;
  - `test_lobby_join_undoes_conversion` in `game/tests/test_launcher.gd`: the host converts slot 3, `joined` for seat 3 arrives, and the host's next sent `settings` carries capacity 3 and no bot on player 3;
  - `test_bots_fill_the_missing_seat` in `game/tests/test_match_settings.gd`;
  - relay `TestCapacityLowerStartsWithPresentSeats` (seats `[1,3]`, capacity 2);
  - netplay `trio-bot-swap` (seat 2 leaves before the start, the host converts, and seats 1 and 3 play with bot player 2 to a fixed tick with equal hashes).

### 8. Pair look (step 2)

Round `p9-lobby` was picked on 2026-12-13 (whole C); the pair look compares the build with option C's pictures (`docs/images/p9-lobby-round/p9-lobby.html`, state by state), plus one capture with a row menu open beside P38's visual numbers for the button and popup. Offscreen captures of the lobby and result panel at their window sizes (the match world at play zoom is not touched), in one batch with no visible window:

- the host lobby with two friends present, one friend missing, and (if task 7 was built) the converted bot;
- the guest lobby;
- the result panel's rematch line.

Each is captured at 1280x720 and 1920x1080 beside today's lobby at the same scale and framing, anchored on the Players heading, with the 2026-11-26 lobby-look round pictures as the reference. The whole build is shown beside the whole picked picture first, then at most about four steps, one per real fork, with coupled numbers moving together: the friend rows (row look, titles, empty row), the footers, the colours (third human, third bot, converted bot), and the rematch line. A difference from a picked picture is reported as "differs". The player-experience reviewer runs once over the whole branch after the owner's match, not here (step 2, package branch).

### 9. Owner match

- Before the match, `sh tools/warroom_open.sh` shows no unrecorded round.
- The match brief gives:
  - the build sha;
  - the relay (question 12): an experimental relay on its own Fly app, which the owner creates and deploys by naming the app (`fly deploy -c relay/fly.toml -a <app>` at the branch sha; size and cost settled with the owner then); the clients reach it through the prerelease relay setting;
  - the decisions in the P9 row, and whether the build has each;
  - the raw picks of any round this package ran (`sh tools/warroom_open.sh <round>`);
  - a request to count the matches that ended by a drop or a hidden tab, as data for the P9-before-P8 order.
- Three humans and three bots on Ashfall, desktop, Mac host, for ten minutes.
- Work on the package stops until the match. Measuring and polishing come after it and aim at what it showed.

## Verify (each task, then the whole branch)

```sh
(cd relay && go test -race ./... > ../build/p9-relay.log 2>&1); echo "exit=$?"
(cd relay && golangci-lint run > ../build/p9-lint.log 2>&1); echo "exit=$?"
sh tools/run_conformance.sh > build/p9-conformance.log 2>&1; echo "exit=$?"
for s in match kill left-mid trio-bots trio-play-on trio-left-first trio-result lobby lobby-left lobby-pick lobby-host-leaves team team-guest-defeated team-guest-quits team-host-leaves team-defeated-host-leaves rematch version; do sh tools/run_netplay.sh "$s" > "build/p9-netplay-$s.log" 2>&1; echo "$s exit=$?"; done
WARGRID_TEST_ONLY=test_launcher sh tools/run_tests.sh > build/p9-launcher.log 2>&1; echo "exit=$?"
sh tools/run_tests.sh > build/p9-suite.log 2>&1; echo "exit=$?"
sh tools/run_checks.sh > build/p9-checks.log 2>&1; echo "exit=$?"
```

Add `trio-bot-swap` to the netplay loop once task 7 is built. Run the netplay loop after every relay or launcher task, not only at the end. The 2-human scenarios (`match`, `kill`, `left-mid`, `lobby*`) are the ones that catch a relay default of 3 seats (`relay/main.go:222`), which would also turn `trio-bots` green.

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
- G8 eviction, G9 teammate strip, and the Q9, Q8 and Q10 builds with the reason line, answered 2026-12-13 against the one page's G10 section: Zero Hour's latched defeat with the units destroyed, the whole map for a defeated player, "P2 has been defeated" with a UI sound, and "Your team lost its last base building" in team matches. G7 is answered too (a 30-tick input digest, an FNV fingerprint over every map that refuses 0).
- G5's gate measurements and G3's exit gate.

These are later in P9, after the owner's match, each with its own task list then.
