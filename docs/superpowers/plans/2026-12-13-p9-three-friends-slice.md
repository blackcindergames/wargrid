# P9 You and two friends vs three bots: slice plan (2026-12-13)

Build plan for the first playable slice in the [one page](../specs/2026-12-13-p9-three-friends-one-page.md). Branch `p9-three-friends`; code citations are at `0e300f66` (code as on `main` `6cf91acd`). Builders run on Sonnet; launcher and lobby work on Opus ([AGENTS.md](../../../AGENTS.md) "How a package runs" step 4). Relay, protocol, netplay (task 7's online driver and headless client), input and HUD diffs get an Opus (high) review per task (step 3). Test output goes to a file and is judged by its exit code. Every suite, netplay, conformance and lint call takes `timeout: 600000`.

## Before the build: owner answers

Answered 2026-12-13 ([design answers](../../reference/design-answers-2026-11-08.md#p9-owner-questions-user-2026-12-13), the P9 row): 1 b, protocol 4; 2 b, the live room; 6a a and 6b a, the converted bot joins the humans' team and keeps the slot's number; 10 a, the rematch line names who pressed; 11 a, main's lobby; 12, an experimental relay on its own new Fly app serving 2, 3 and 4. Round `p9-lobby` is closed with whole C, slots E, to-bot F, names B and waiting C: P38's row menu comes into P9 on every row, and a follow-up answer adds "Move to other team" to the bot row menu in place of the Ally/Enemy toggle. The "under a" paths are gone from the tasks below. Questions 3-5 and 7-9 belong to later P9 work (Not in this plan).

Decided for you (2026-12-13), reversible, under those answers; revised after the pre-implementation reviews (gpt-6.3-astra and Gemini 4 Neon, private) and audit items B3 and B4 on the owner's research branch:

- **A refused guest blocks Start** until its seat is gone (task 3, audit B4).
- **No G7 room in the welcome:** decoders ignore unknown keys and 4 stays unpublished until G7, so G7's identity echo needs no reserved field now (task 2).
- **Report-only replay** is checked by a perturbed trio run (`trio-perturb`, task 7), since a clean stopped run writes no report.
- **Removing P2's Open slot while P3 is in** keeps P3's number (seats `[1,3]`), the 6b a contract for a converted slot. Bots take the numbers that are not seats, in order (the first is P2). With seats `[1,3]` and no bot, Start stays off with `NO_BOT`, since nobody would hold player 2 (`skirmish.gd:104-106` creates players `1..N`).
- **Bot row menus:** "Move to other team" replaces the Ally/Enemy toggle where the toggle exists, in Skirmish (`launcher.gd:576`). Host game bots stay on team 2 (`:305-308`), so their menu holds "Remove bot" only, as P38's RM1 draws it. Online bots on either team stay with P11 (Later). The converted bot is the only online bot on the humans' team, so online `bots[].team` lands with the conversion (task 8).
- **Undoing a conversion:** "Remove bot" on the converted bot reopens the slot with its number and capacity and shifts no other player. If a friend leaves while a converted bot exists, the host undoes the conversion (bot removed, slot reopened, capacity restored) before its next send, so the relay's lowest-free-seat rule (`relay/room.go:254-257`) does not hand the next joiner the bot's number. Accepted risk: a join that lands after the leave and before that send gets the old settings in its `welcome`, is refused (`BAD_BOTS`), and joins again with the same code. The same window exists for ordinary slot removal (task 6 review): when P3 leaves a `[1,3]` room the host renumbers its bots from `[2,4]` to `[3,4]`, and a joiner landing before that send is refused once and rejoins.
- **Reconciliation after an ignored lowering**, for ordinary removal and conversion alike: the relay blocks `start_request` until the host's next stored settings (task 3), so a lowered capacity the relay ignored never lets a start launch stale settings; on the `joined` that caused it the host restores the capacity, clears its sent-settings cache and `_asked`, and asks again (tasks 6 and 8).

Owner answer (user, 2026-12-13, after the independent review at `ec3d45df`, private): **a protocol 4 `start_request` names the human seats the host's settings assumed**, and the relay ignores a request whose seats differ from the room's present seats, so the host clicks Start again; this closes the race where a removed slot and a replacement joiner make one player both a human and a bot. Protocol 4 is unpublished, so the field joins its contract now.

Owner answer (user, 2026-12-13, after the Gemini 4 Neon plan review, private): **when every friend is in but Start waits for a bot** (two friend slots or seats `[1,3]`, no bot; task 6), the focus goes to the add-enemy-bot control, as Skirmish does with no opponent (`_opponent_way`, `launcher.gd:860-865`), so Enter adds the bot the footer asks for; today a joining friend moves the focus to Start (`:1406-1410`), which is disabled there.

| Task | Waits for |
|---|---|
| 1 Protocol 4 and the per-room seat count | nothing |
| 2 Welcome and the wire | task 1 |
| 3 Live capacity and the start rule | task 1 |
| 4 G6 pins | nothing (written tonight) |
| 5 Seat list and per-player teams | task 3 |
| 6 Three-human lobby | tasks 2, 3, 5; row looks re-picked at task 9 |
| 7 In-match texts, rematch line, 3-client scenarios | tasks 3, 5 (same driver and headless files; settings carry `--seats`) |
| — cut line — | |
| 8 Empty slot to a bot | tasks 5-6 |
| 9 Pair look | tasks 6-7 (and 8 if built) |
| 10 Owner match | question 12 (the owner names and creates the app); tasks 1-7 |

## Tasks

### 1. Protocol 4 and the per-room seat count (relay, both creating hellos)

- Protocol 4 (question 1 b):
  - `relay/room.go:21`: add the new number beside `lobbyProtocol`; the registry gate (`:631-632`) admits 2, 3 and 4.
  - Every lobby check compares `r.protocol` with `lobbyProtocol` exactly: `admit` (`:261`), `onSettings` (`:300`), `onPick` (`:333`), `onStartRequest` (`:365`) and `leave`'s "host left" (`:560`). Replace them with one room helper that is true for 3 and 4; left alone, a 4 room auto-starts like protocol 2 and refuses `settings`, `pick` and `start_request`.
  - `game/scripts/net/wire.gd:3`: `PROTOCOL` becomes 4.
  - Both unsupported probes move from 4 to 99: `protocol/conformance/conform.go:241-245` and `protocol_beats_bad_settings` (`:369-376`), plus `relay/envelope_test.go:96-97`.
- `relay/room.go`: give the room its own `capacity`. A room created without `capacity` keeps `cfg.seats` from `create` (`:663-674`). Admission (`:247`), protocol 2's start on fill (`:273`), the start (`:369`) and `everySeat` (`:501-512`) read the room's `capacity`, not `r.cfg.seats`. The hash comparison keeps `len(r.seats)` (`:437`); T5's `TestThreeSeatHashAcrossMidMatchLeave` fails if it reads `capacity`. `testRoom()` (`relay/lead_test.go:20-27`) sets `capacity` from its `seats` argument, so the hash and room fixtures do not run at 0.
- `relay/envelope.go`: record the creating hello's `capacity` on the envelope (`:99-109`) without refusing at parse time, as `badSettings` is recorded (`:29-30`), so the registry still answers "protocol mismatch" first (`TestJoinProtocolBeatsSettings`; conformance `protocol_beats_bad_settings`, `protocol/conformance/conform.go:369-376`). The registry (`:631-632` onward) then refuses, with "invalid message": a join that carries `capacity`, a protocol 2 or 3 create that carries one (those keep the process value for 0.19 and 0.20), and a protocol 4 create without one or outside 2..3.
- Both creating hellos carry `capacity`, or every protocol 4 create gets "invalid message": `Launcher._send_hello()` (`launcher.gd:1281-1289`), on creates only, from a new host field `_capacity: int = 2` that task 3's sends and task 6's slot control share; `headless_client.gd` `_hello()` (`:100-103`), from `--seats` (default 2).
- Written with the task, in `relay/lobby_test.go`: one relay serves a protocol 3 room and a protocol 4 room of capacity 3 at once; the third join to the 2-human room gets "match full", and the 3-human room admits it and starts on `start_request` (through `onStartRequest`, not `r.start()`) with `[1,2,3]`. Each registry refusal above. In `relay/rematch_test.go`: a protocol 4 room of capacity 3 under a process `seats` of 2 rematches only after all three `again`, and a leave before the third prevents it (an unchanged `everySeat` fails this).
- Written with the task, in `game/tests/test_launcher.gd`: the serialized host hello carries protocol 4 and `capacity` (`test_team_hello_carries_bots`, `:1650`); a join hello carries none.
- Re-pins expected: LL5's `hello.get("protocol") == 3` (`test_launcher.gd:2056`) becomes 4 with its `capacity`.
- Stays green: T5's pin `TestLegacyRoomsKeepTheRelaySeatCount` (`relay/lobby_test.go:110`), `TestProtocol2WelcomeBytesUnchanged` (`:42`), every existing `relay/rematch_test.go` case.

### 2. Welcome and the wire

- `admit` keeps three `welcome` shapes: protocol 2 unchanged, protocol 3 without `capacity` byte-exact P20 (`TestWelcomeCarriesLatestSettingsAndHostHearsJoined`, `relay/lobby_test.go:57`; conformance `protocol/conformance/lobby.go:24-43`), and a capacity-aware room (protocol 4) adding `capacity` and `seats`, sorted ascending with the joiner, like `start.seats` (`relay/room.go:284`).
- `wire.gd` validates `capacity` and `seats` when present: ints, `capacity` 2..3, `seats` ascending, unique, within `MAX_SEATS` (`:6-7`), no more of them than `capacity`. A seat numbered 3 in a capacity-2 room is valid (`[1,3]`). When `seats` is present, the welcome's own `seat` must be among them, in `wire.gd`, since `test_wire.gd:113` expects `Wire.decode` to refuse every invalid vector. They are not added to `_REQUIRED`, so legacy vectors still decode; `_welcome` (`launcher.gd:1380`) requires both, since a protocol 4 client only meets protocol 4 rooms.
- `protocol/vectors/`: valid `hello_capacity.json` and `welcome_capacity.json` (with a `[1,3]` case), and invalid `welcome` vectors for a duplicate, unsorted, missing-self and over-capacity seat list. Malformed hello `capacity` is never a vector file: the parse only records it, while `TestVectors` expects a nil envelope for every invalid client vector (`envelope_test.go:26-30`), so those are registry tests (task 1), like `badSettings` (`envelope_test.go:56-64`). `test_wire.gd:99`'s file count (32) goes up by the new files, and its int checks (`:104-113`) cover `capacity` and each `welcome` seat as they cover `start.seats`. The existing vectors keep their bytes.
- `protocol/conformance/lobby.go`: a 3-human case beside the 2-seat one (`:53`), and black-box cases beside `lobby_protocol_must_match_room` (`:271-290`): a 3 or 2 client joining a 4 room and the reverse get "protocol mismatch"; another build on protocol 4 gets "build mismatch" first (`relay/room.go:241-245`); an unsupported protocol with malformed `capacity` gets "protocol mismatch"; a protocol 3 create with `capacity` and a protocol 4 create without it get "invalid message"; a legacy room still admits the process seat count. The existing legacy byte cases stay.
- `tools/run_conformance.sh`: unchanged profiles; the new cases join `lobbyCases()` (`protocol/conformance/lobby.go:61`), which runs under the `default` profile (`conform.go:905`).
- Written with the task: hostile `seats` cases in `game/tests/test_wire.gd` and the vectors only; `relay/envelope_test.go` would pass them unchanged, since a client never sends `seats` and `parseEnvelope` drops every `welcome` (`relay/envelope.go:86-135`). Its hostile `capacity` cases are task 1's (hello) and task 3's (settings).
- No field is reserved for G7's identity echo: `Wire.decode` ignores unknown keys (`wire.gd:30-50`) and the relay never parses a `welcome`, so G7 adds it in the same unpublished bump, with its own vectors and conformance bytes.
- Re-pins expected: every direct `welcome` fixture gains `capacity` and `seats` (`rg -n '"welcome"' game/tests`: `test_launcher.gd:501`, `:516`, `:533`, `:1265`, `:1310`, `:1337`, `:1359`, `:1400`, `:1676`, `:1690`, `:1699`, `:1710`, `:1844`, `:3248`; `test_online_scene.gd:1106`, `:1118`). `_lobby_guest` (`test_launcher.gd:1856-1862`) defaults to `capacity` `maxi(2, seat)` and `seats` `1..capacity`, so `test_lobby_third_human_seat_fits` (seat 3) still lists itself.

### 3. Live capacity and the start rule (question 2)

- The live room (question 2 b):
  - The `settings` message carries a top-level `capacity`: `relay/envelope.go:119-122` parses it, `settingsMsg` gains it (`relay/room.go:73-76`), `relay/main.go:210` passes it, and the dispatcher (`relay/room.go:162-163`) and the positional `settingsMsg` literals (`relay/lobby_test.go:35`, `:291`) move to named fields.
  - `relay/room.go` `onSettings` (`:296-315`) reads it. A value outside 2..3, or none in a protocol 4 room, refuses the host as today's bad settings do. A value below the present count is ignored (no store, no forward, no refusal), like an early `start_request` (`:369`): a refusal closes the host's socket (`:482-485`) and with it the room, so a friend arriving as the host converts the slot would end the lobby. The ignored lowering marks the room's settings stale until the host's next stored settings. Otherwise it stores the value.
  - In a capacity-aware room the forwarded frame carries it: `{"type":"settings","capacity":N,"settings":…}` (today `:308` forwards only the object). A protocol 3 room keeps P20's bytes and refuses a `capacity` on `settings`.
  - `onStartRequest` (`:361-372`) starts when present equals `capacity`, the settings are not stale, and no seat is `dead`. A Start right after an ignored lowering never launches the old setup. A guest refused by the settings bucket (`:318-326`) or `refuse` (`:482-485`) keeps its seat until the socket closes (`relay/main.go:76-83`), and today's check reads only the host's `dead` (audit B4, research branch `research/netplay-determinism`). The host clicks again after the replacement joins.
  - Client: both settings senders carry `capacity`: `launcher.gd` `_send_setup` (`:1292-1301`), from task 1's `_capacity`, which also sends when only the capacity changed (today `snapshot == _settings` returns early at `:1297`, and a slot change with no bots leaves the snapshot equal), and `headless_client.gd` `_send_settings` (`:160-162`), from `--seats`. `wire.gd` validates `capacity` on `settings`; `launcher.gd`'s settings handler (`:1369`) stores it before `_take_settings`, which then checks against it.
- `protocol/vectors/`: valid `settings_capacity.json`, and invalid ones for a zero, fractional, string and oversized `capacity`, which both parsers refuse; `test_wire.gd:99`'s file count goes up by these five, and new `test_wire.gd` decode cases (task 2's too) join its `cases()` (`:9`).
- Tests, written with the task, in `relay/lobby_test.go`:
  - `TestStartWaitsForRoomCapacity`: a 3-capacity room ignores `start_request` with two seats and starts with three.
  - `TestCapacityBelowPresentIsIgnored`: a join and a lowering `settings` in one read; the room survives with three seats and the guests get no lowered capacity.
  - `TestIgnoredLoweringBlocksStart`: after that ignored lowering, a `start_request` starts nothing; after the host's next `settings` with `capacity` 3, it starts `[1,2,3]`. "Starts nothing" is asserted only after a later event has passed the room's loop (a guest `pick` reaching the host, as `relay/lobby_test.go:292-293` waits), or on a `testRoom` driven by direct calls; a check right after `post` races `run()`.
  - `TestDeadGuestBlocksStart` (B4): a full capacity-3 room, seat 3 refused by its settings bucket (`onPick` past `settingsBurst`), then the host's `start_request` before seat 3's leave: no `start`. After the leave and a replacement join, one `start_request` gives exactly one `start` with `[1,2,3]`. Red until the `dead` check above.
  - Refusals: a protocol 3 room's `settings` with `capacity`, and a protocol 4 room's `settings` without it, close the host with "invalid message" (also as conformance cases).
  - `TestCapacityChangeLetsAThirdJoin`, and the guests receive the new `capacity` with the settings.
  - `TestStartListsOnlyPresentSeats` (`:124`, which calls `r.start()` directly) gains the real path: capacity 3, seat 2 leaves, `settings` lowers to 2, `start_request` starts `[1,3]`.
  - `TestProtocol3SettingsKeepP20Bytes`, and conformance's live capacity change.
- In `game/tests/test_launcher.gd`, setting `_capacity` directly (the slot control is task 6's): a capacity-only change is sent; a `_capacity` change between the hello and the `welcome` goes out with the first settings.
- Re-pins expected: every direct guest `settings` fixture gains `capacity` (`rg -n '"type": "settings"' game/tests/test_launcher.gd`: `:2205`, `:2235-2244`, `:2345`, `:2407`, `:2413`, `:2496`, `:2500`, `:2565-2569`, `:2738`, `:2998-3053`, `:3210-3221`; not the check at `:2972` or the host-side decode at `:3073`).

### 4. G6 pins (rider #81)

T5's pins `TestThreeSeatHashWithDeadSeat` and `TestThreeSeatHashAcrossMidMatchLeave` in `relay/hash_test.go` are green today and must stay green through tasks 1-3:

- a 3-seat comparison where one seat is refused (dead) mid-match, which "still counts until the socket closes" (`relay/room.go:48`);
- a 3-seat comparison across a mid-match leave, whose pending entries are cleared (`:567`).

Nothing is built for them.

### 5. Seat list and per-player teams (moved before the cut)

Removing P2's Open slot while P3 is in already starts seats `[1,3]` (answer block), so the start contract moves ahead of the lobby:

- `game/scripts/match_settings.gd`: `refusal` takes the start's seat list, not a count (`:46`). Bot players are the numbers that are not seats, in order, not `seat_count + 1 + i` (`:60-67`), and `players` rows are checked against the seat list, not `range(1, seat_count + 1)` (`:74`). Today a `players` row for human 3 with seats `[1,3]` and `seats.size()` = 2 (`launcher.gd:1508`) is refused as `BAD_PLAYERS`. Every caller passes a list: `launcher.gd:1508` and `headless_client.gd:207` pass `message.seats` (a start is full, so present equals reserved); `launcher.gd:1416` keeps the default, `[1, 2]`, until task 6; the `test_match_settings.gd` calls with a count (`:64`, `:75-83`, `:140`, `:147`, `:158-160`, `:188-194`) pass lists.
- `MatchSettings.reserved_seats(present, capacity)`: the present seats plus the lowest free numbers until there are `capacity` of them, sorted, as the relay admits (`relay/room.go:254-257`). Lobby checks use it, not the present seats: a friend welcomed at seat 2 into a capacity-3 room with bots 4-6 while P3 is Open, or seats `[1,3]` at capacity 3 after P2 left, still expects bots 4-6. Only a lowered capacity (`[1,3]` at 2) gives bot 2.
- A per-player team list replaces `MatchSettings.teams(seats, bot_count, bot_teams)`'s "seats first, then bots" order (`match_settings.gd:39-44`), because `Skirmish.create` reads `teams[seat - 1]` by player number (`skirmish.gd:104-106`). With seats `[1,3]` and bots `[2,4]` today's order puts bot 2 on the humans' team and human 3 on the bots'.
- The list reaches every match start: `launcher.gd:1529`; `OnlineDriver` takes it as a trailing optional `_init` argument, like `OfflineDriver._init(player, team_ids)` (`offline_driver.gd:49`), and `teams()` returns it (`online_driver.gd:366-367`; empty keeps today's derivation, so the test constructors stay). `create` keeps four arguments, since `match_screen.gd:265` calls it on either driver. `match_screen.setup` (`:128-131`) passes it on from `launcher.gd:1532`, and the `--pump` driver (`headless_client.gd:224`) gets it too; `headless_client.gd:214-216` and `:243` read it. A rematch (`match_screen.gd:990-993`) keeps it, since the relay refuses settings once started (`relay/room.go:300`). Counts derived from `seats.size()` (`online_driver.gd:91`, `headless_client.gd:214`) become counts of players.
- The host numbers its bots from `reserved_seats`: `_bot_rows` (`launcher.gd:1495-1505`, today `3 + i`) and `_bot_players` (`:714-719`), so bots do not shift as friends join.
- `Lockstep.for_start` needs no change (`lockstep.gd:58-64` already hands non-seat players to seat 1).
- Written with the task: `test_bots_fill_the_missing_seat` in `game/tests/test_match_settings.gd` (seats `[1,3]`: bots 2 and 4 on team 2, human 3 on team 1, a `players` row for 3 accepted); the same start through `launcher.gd`'s `_start` and the online driver gives those teams in the simulation, and again after a rematch; `reserved_seats` for `[1]`, `[1,2]` and `[1,3]` at capacity 3, and `[1,3]` at 2. Registered in `cases()` (`test_match_settings.gd:12`).

### 6. Three-human lobby (launcher; Opus)

`game/scripts/launcher.gd`:

- **Friend state:** the `_friend` bool (`:154`) becomes the set of present guest seats. `_used` and `_kept` (`:325-329`) and `_set_friend` (`:1395-1403`) change with it, as do the `joined`/`left` handlers (`:1361-1367`). `_friend_in` (`:322`) splits into three checks: someone present (the stop-hosting confirmation `:802`, the expiry wording `:1481`), the room full, and Start eligible (full, and with two friend slots or a seat gap a bot in the room). The Start button (`:468`), `_on_start` (`:1102`), the focus (`:855`) and `_hand_start` (`:1406-1410`, called on every join at `:1403`) use eligibility, so a full room without its bot never focuses a disabled Start; where the focus goes then is Owner question 1. The footer (`:483`) has three cases: not full, the missing seat's wait (question 16 C); full without the needed bot, `NO_BOT`; eligible, `READY`.
- **Picks:** `_take_pick` drops every pick not from seat 2 (`:1325`); it takes every present guest seat. `_reset_room` erases only seat 2's start (`:1237`); it erases every guest's.
- **Slot control and row menu** (round `p9-lobby`: whole C, slots E, to-bot F; its rules in `warroom/rounds/p9-lobby/round.yaml`): "+ Add a second friend" under Team 1 adds the second friend slot. Every row's X becomes P38's row menu: a `MenuButton` named `Menu` in the `ACTION_WIDTH` square, focusable, Enter and Space open it, its face three dots drawn as an icon (P38's one page on `p38-lobby-roster`, `docs/superpowers/specs/2026-12-09-p38-lobby-roster-one-page.md`: First playable slice item 1, and Visual numbers for the button and popup). Items: an Open friend row holds "Make it a bot" (task 8) and "Remove this friend's slot" (on the second row while both are Open, or on an Open row while the other friend is in); in Skirmish a bot row holds "Move to other team" and "Remove bot", and the Ally/Enemy toggle (`_make_row` `:576`, `_side_toggle` `:638`) leaves the bot rows; in Host game a bot row holds "Remove bot" only (answer block). `_opponent_way` (`:860-865`) looks for that removed `Side` toggle; it takes the first bot row's `Menu` instead. The slot change goes out as `settings` with the top-level `capacity` (task 3's send path, `_send_setup` `:1292-1301`). A filled slot cannot be removed. `_open_list` (`:1444-1447`) also returns an open row `Menu` popup, or a `joined`, `left` or `pick` frees the rows under the host's open menu (`_refresh_live`, `:1435-1442`). P38's written tests RM1-RM3 (`p38-lobby-roster` `7e5b35f8`, `game/tests/test_launcher.gd`) come over adapted to these items, and RM4 (every row menu disabled once Start match is asked) is written with them.
- **Slot changes and starts:** "+ Add a second friend" is offered only when the map has a start for one more human (`_used() + _kept()` against `_start_count`, as `_grey_maps` does for the map list, `:489-495`; Dry Wells has two starts, `game/data/maps/dry_wells.json:225-228`). Adding or removing a slot renumbers the bots and moves their `_spots` (keyed by player, `:164`, `:433-443`) in the same change, as `_remove_bot` does (`:684-694`). Removing P2's Open slot while P3 is in keeps P3 at 3 (task 5), with P3's pick and start.
- **Reconciliation:** on a `joined` that brings the present count above the host's own `_capacity` (the relay ignored the lowering, or it is still in the 750 ms coalesce window, `:1294`), the host restores `_capacity` to the present count, clears its sent-settings cache (`_settings`, so `_send_setup`'s early return at `:1297` does not swallow the send) and `_asked`, and sets `_dirty` (today `joined` does not, `:1361`), so the next settings land and Start is asked again. Comparing with the last sent capacity misses the unsent lowering.
- **Rows:** a friend row per slot (`:536-540`), titled per question 14: the match name first on every row ("P2 · Friend", "P3 · Open"). Bots are numbered after the humans (`:541-542`, `:716`, `:1499`). `HOST_BOTS` becomes 3 (`:96-97`), so `_cap_for` becomes `mini(HOST_BOTS, starts - humans)` (`:317`). `_refresh_count`'s "1 kept for your friend" (`:362`) and `_full_reason`'s `starts - 2` (`:377`) count the friend slots.
- **No free-for-all:** with two friend slots and no bot, `MatchSettings.teams(3, 0)` gives each human its own team (`match_settings.gd:40-41`) and `_build_rows` would look up a `Team3` that does not exist (`:509`). Start stays off with `NO_BOT` ("Add a bot to play against.", `:70`) until one bot is in the room, and the row builders (`:533-556`) never emit team 3.
- **Guest side:** the guest tracks present seats from `welcome.seats`, then `joined` and `left` (today `_set_friend` returns for guests, `:1396`). Guest rows come from those seats, the settings' `players` and bot teams (`_guest_entries`, `:545-556`; `_host_pick` reads only player 1, `:1340-1343`): host, the other friend (filled or open) and You. `_take_settings` checks against `reserved_seats(present, capacity)` (task 5), not a count of two (`:1416`), so a bot on a present or reserved seat is refused. The guest footer follows question 16 (pick C: it names the missing seat, `warroom/rounds/p9-lobby/waiting.yaml`) (today `WAITING_FOR_HOST` for any guest, `:478`), and `_start_tip` labels the other guest's start as that friend's, not the host's (`:409`, `TIP_FRIENDS` `:123`).
- **Start gate:** Start match is enabled when present equals capacity and, with two friend slots or seats `[1,3]`, a bot is in the room (`:468`), per question 2. A host with one friend at seat 2 and no bot still plays today's 1v1 (`:468` gates on `_friend_in()` only; `:537` puts the friend on team 2 when there are no bots).
- **Texts:** `DID_NOT_JOIN`, `STOP_TEXT`, `FRIEND_WAIT`, `INVITE_TIP`, the friend cues and `TEAM_JOINED`/`TEAM_SPLIT` (`:54-56`, `:60`, `:80`, `:99-100`, `:108`, `:115-116`, used at `:1456`) become plural-safe, starting from the one page's wording and questions 14 and 16. `_show_ticking` expires only the two fixed cues (`:1349`), so a per-friend cue needs its own expiry.
- **Colours:** `game/scripts/presentation/palette.gd` colours the third human and the third bot (`:40`, `:50-53`), using the one page's starting values. The match world uses them too (`match_screen.gd:267`).

Tests:

- Turns green: T5's `test_lobby_third_human_seat_fits` in `game/tests/test_launcher.gd` (guest side). At main's `SIZES` (`:42`), a guest welcomed at seat 3 with host-shaped settings (`players` rows for 1-3, bots 4-6) on Ashfall is accepted, lists three humans in Team 1 and the three bots, and its page passes the layout checks. Today `_take_settings` assumes two humans (`:1416`) and refuses it with `BAD_BOTS`; relaxing only the bot numbers still refuses player 3's row with `BAD_PLAYERS` (`match_settings.gd:74`), so passing the seat list (task 5) is the fix.
- Written with the task: seat 2 sees seat 3 arrive and leave (guest side); seat 2 welcomed into a capacity-3 room with bots 4-6 while P3 is Open stays, and stays when P3 joins and leaves; the host's bots keep 4-6 from create through both joins; a row menu open while a `joined` arrives stays open (`test_lobby_changes_wait_for_open_lists`, `:2400`); a full room without a bot shows `NO_BOT`, not the wait line; with two friend slots and no bot, Start stays off; a pick from seat 3 reaches the host's snapshot; 1- and 2-slot host pages pass the layout checks at `SIZES`.
- Written with the task: Host game offers a second friend slot (questions 2 and 13); each row's title begins with `ResultPanel.player_name(seat, "")` ("P2", `result_panel.gd:298-300`) (question 14); a slot added between the hello and the `welcome` goes out with the first settings.
- Written with the task: row geometry (each friend row's height, label and action column against the bot rows), and the start gate per question 2, through both the button and `_on_start`.
- Written with the task: P2's Open slot removed while P3 is in, with bots (the bots take 2 and 4, P3 keeps its faction pick and start, Start sends a start that launches `[1,3]`) and without (Start off with `NO_BOT`); "+ Add a second friend" off on Dry Wells and on Broken Crown with every start used, and on Ashfall with placed bots each bot keeps its start through adding and removing the second slot; reconciliation for a join before the lowering, a lowering before the join, and a Start click right after the lowering: no match starts on the old settings, and the host's next settings carry the restored capacity; in Skirmish with no opponent the focus goes to the first bot row's menu.
- Written with the task: the online palette check (`test_team_colours_by_player`, `game/tests/test_world_batch.gd:683-706`) covers six players in both colour modes.
- Every new case is registered in its suite's `cases()` (`test_launcher.gd:46`).
- Re-pins expected: the X and Ally/Enemy toggle tests P38's one page lists (LL3, the X column in `test_lobby_guide`, LL5, LL6c, `test_lobby_look_lines_up`), the `Side` toggle uses (`test_launcher.gd:2704`, `:3320-3438`), `test_host_trusts_only_the_guest_seat` (`:3227-3238`: a present seat 3's pick is taken, seat 9's still dropped), the row titles "You", "Host", "Your friend" and "Open" (`:524`, `:2136`, `:2141`, `:2144`, `:2170`, `:2197`, `:2426`, `:2429`), every test reading the single "Friend" row or `_friend` (find them with `rg -n '_friend|"Friend"|"Your friend"|"Open"|"Side"' game/tests/test_launcher.gd`), and the two-bot online cap (`test_launcher.gd:1954-1959`, the "host ashfall full" fixture `:2713-2715` and its line `:2785`).

### 7. In-match texts, rematch line, 3-client scenarios

- `game/scripts/match/online_driver.gd`:
  - `teammate()` (`:357-361`) becomes `teammates() -> Array[int]`, on `OfflineDriver` too (`offline_driver.gd:295`), and `match_screen.gd:267` uses it.
  - Every caller of `teammate()` uses the list: `:192` (start tick), `:289` (pings: today a ping from seat 3 never reaches the others), `:295` (`can_ping`), `:322` (leave heading), `:330-335` (leave confirmations, "Your friend already left", "ends the match for your friend"), `:342-347` (rematch line), `:464` ("Waiting for your teammate…"), `:470-475` (out lines) and `:481` (`_start_line`, "You and %s vs …", names one teammate).
  - "Left" checks ask per seat: `Lockstep` gains a per-seat departure query beside `left_seat()`, which returns only the first (`lockstep.gd:253-257`), so seat 2 leaving after its defeat does not read as "your friend left" while seat 3 plays.
  - `:465` "Opponent left before the start" is said about a teammate too; the wording names the seat. A 1v1 keeps N16's line word for word (`test_online_scene.gd:1172-1178`).
  - `rematch_line` (`:342-347`) keeps a set of seats that pressed Play again: remote seats from `again {seat}` (`:67-69`), and its own seat from `play_again` (`:352-355`), since the relay echoes only to the others (`relay/room.go:534-540`). It names them per question 10; `friend_wants_rematch()` (`:339-340`) reads the set; `create` clears it (today `_friend_again = false`, `:81`).
- `game/scripts/net/headless_client.gd`: `--seats` (default 2, `:194`, `:520`) is the one human count: the creating hello (task 1) and settings (task 3) carry it; bots may start after it (`:513-514`); `_lobby_error`'s `--starts` count uses it (`:526`, today `2 + bots`); and the oracle takes it (`:261`).
- Records carry the setup, so a report replays without hand-typed flags (audit B3): `MatchSettings.report_fields` (`match_settings.gd:102-103`) also takes the start's seats, bot rows and per-player teams, and both report writers use it: `OnlineDriver._report()` (`online_driver.gd:422-433`) and the headless one (`headless_client.gd:410-419`, which today writes no bots). `match_header()` (`online_driver.gd:387-390`) gains `seats` for playtest records. P14's common writer (its DR1) rebases on this, not a third writer.
- Replay tools read the human count from the record, two for records without one: `tools/playtest_session.py` (`_bots`/`_teams`, `:109-120`), `tools/replay_session.sh:28-34` and `tools/desync_bisect.py:43-48` pass `--seats`, so the owner's recorded 3v3 replays, not only the scenario run with `--seats 3`.
- Turns green: T5's `trio-bots` scenario in `tools/run_netplay.sh`. Three clients on Ashfall with three host-run bots, stopping at tick 900. It checks for equal hashes across s1, s2 and s3, bot orders 4-6 in s2's command log, no relay `DESYNC` and no `lead bound`. Today it fails in about 22 s with "no match code": the host refuses `--bots` player 4 (`headless_client.gd:514`).
- This task adds three things: the oracle's use of `--seats` (`:261`); the oracle step in `trio-bots`, so it also compares against a replay; and the scenario in the CI loop (`.github/workflows/ci.yml:283`).
- New scenario `trio-perturb`, the report-only check: `trio-bots`' clients with `--perturb-at-tick 40` on s3, as `perturb` does for two (`tools/run_netplay.sh:448-472`). Every seat ends `ended_desync`, and `desync_bisect.py` over seat 1's and seat 3's reports alone, with no `--bots` or `--seats` typed, exits 1, seat 1 matching its replay and seat 3 diverging. A clean stopped run writes no report, so `trio-bots`' own oracle keeps its launch flags. It joins the CI loop too.
- Written with the task, in `game/tests/test_online_scene.gd`: a ping from seat 3 reaches seats 1 and 2; seat 2 leaves after its defeat while seat 3 still pings, then seat 3 leaves; the rematch line for each viewer's own press, one remote press, both remote presses, a leave, and the set cleared on rematch; `test_online_2v2_record_replays` (`:1417`) gains a recorded 3v3 that replays to its end digest, its args run through the client's checks first (`_bots_error`, `_lobby_error`, `_teams_error`, as `_ready` runs them, `headless_client.gd:51-57`), since today the test calls `_replay_oracle` directly; a desync report from a 3v3 carries seats, bots and teams; the longer start and rematch lines fit at the HUD sizes, as `test_2v2_end_texts_layout` (`:2839`) checks. Each is registered in `cases()` (`:81`).
- In `tools/test_playtest_session.py` and `tools/test_desync_bisect.py`: a 3v3 record and a 3v3 report yield `--seats 3` and the bots.
- Re-pins expected: `tools/test_playtest_session.py`'s 14-column `test_replay_rows` (`:101-120`) gains the seats column; `game/tests/test_online_scene.gd` cases reading "Your friend" or "your teammate"; `main.driver.teammate()` in `game/tests/test_hud.gd:5178`; the two-human wording in `game/tests/test_pause_menu.gd` (`:716-721`, `:754-784`) stays singular, so its asserts stay unless the wording changes on purpose.

**Cut line.** Tasks 1-7 make a match of three humans and three bots, with Start on a full room.

### 8. Empty slot to a bot (G2; questions 2, 6a, 6b, 15)

Question 6b a: the bot keeps the empty slot's number (seats `[1,3]` with bot player 2); task 5 built that start.

- `launcher.gd`: an Open friend row's menu gets "Make it a bot" (round pick to-bot F), only while the other friend is in (question 6a: one slot). It sends `settings` with `capacity` one lower and a bot row holding the empty slot's player number on team 1. Under 6a a the bot cap counts enemy bots only, so the converted bot does not take one of the three (`_cap_for`, `:317`), and Start needs an enemy bot besides it.
- **Online `bots[].team`** lands here: `_bot_teams` (`:305-308`) keeps team 2 for every other Host game bot, `_bot_rows` (`:1495-1505`) writes the team, `MatchSettings` refuses a team other than 1 or 2, and task 5's per-player team list reads it in the launcher, `OnlineDriver.create` and the headless client. `_start_line` (`online_driver.gd:477-481`) names the converted bot beside "You and …", not among the opponents.
- **Undo:** "Remove bot" on the converted bot reopens the slot at its number with the capacity one higher, and shifts no other player or `_spots` entry (today `_remove_bot` shifts later numbers, `:684-694`). A friend leaving while a converted bot exists makes the host undo the conversion before its next send (answer block). A friend arriving as the host converts is task 6's reconciliation: the converted bot goes and the capacity comes back.
- `palette.gd:50-53`: `team_colours` gives bots enemy slots by index; a bot on the humans' team keeps the cool hue of the slot it fills (one page, Visual numbers). Its callers pass enemy bots only (`match_screen.gd:267` from the driver's teams, `launcher.gd:706` from the rows' teams), since today both pass every bot.
- `headless_client.gd`: `--bots` accepts the non-seat numbers of the start (`:513-514`), online records pass `--teams` (today refused without `--factions`, `:537-538`), and `tools/playtest_session.py` (`_teams`, `:116-120`) and `tools/desync_bisect.py` pass online teams and seats from the record (task 7 writes them), so a sparse record replays.
  - Superseded: the sparse `--bots` numbers (`headless_client.gd`) and online seats and teams in `tools/playtest_session.py` and `tools/desync_bisect.py` were built before task 8; only the converted-ally `--teams` acceptance (RP19) was new.
- Tests, written with the task:
  - `test_lobby_empty_slot_to_bot` in `game/tests/test_launcher.gd`, converting P2's slot (P3 in) and P3's slot (P2 in), asserting the bot's number, team and colour family, and in `test_world_batch.gd` the ally bot's cool hue beside three enemy hues;
  - a sparse report (seats `[1,3]`, bot 2 on team 1) gives `--seats`, `--bots` and `--teams` in `tools/test_desync_bisect.py`; re-pin `test_oracle_teams_arg` (`game/tests/test_playtest_replay.gd:358-360`), whose `{"teams": "1,2"}` without `--factions` is no longer refused;
    - Superseded: `tools/test_desync_bisect.py` `test_run_passes_the_reported_teams` already carries the sparse vector; only the `test_playtest_replay.gd` re-pin was new (RP18, RP19).
  - `test_lobby_join_undoes_conversion`: the host converts slot 3, `joined` for seat 3 arrives, and the host's next sent `settings` carries capacity 3 and no bot on player 3;
  - `test_lobby_remove_converted_bot`: the slot reopens at its number, capacity back, the other players and their starts unchanged;
  - `test_lobby_leave_undoes_conversion`: P3 leaves while bot P2 exists; the next settings carry capacity 3 and no bot on 2, and a join with the same code takes seat 2 as a friend;
  - netplay `trio-bot-swap`, with new headless controls: P2 leaves only after it sees seat 3 joined (today `--leave-on-welcome` leaves at once, `:145-146`); the host holds its start, waits for P2's `left`, sends the lowered capacity with bot P2 on team 1, then asks to start. It asserts start seats `[1,3]`, bot 2 run by the host, the team vector, bot 2's orders in the command log, then equal hashes to a fixed tick and against a replay; it joins the CI loop (`.github/workflows/ci.yml:283`).

### 9. Pair look (step 2)

Round `p9-lobby` was picked on 2026-12-13 (whole C); the pair look compares the build with option C's pictures (`docs/images/p9-lobby-round/p9-lobby.html`, state by state), the primary reference, plus one capture with a row menu open beside P38's visual numbers for the button and popup. Offscreen captures, in one batch with no visible window:

- the host lobby with two friends present, one friend missing, and (if task 8 was built) the converted bot;
- the guest lobby;
- the result panel's rematch line;
- the match world at play zoom with six players, since the third human's and bot's colours reach it (`match_screen.gd:267`).

Each lobby capture is taken at 1280x720 and 1920x1080 at the picked pictures' scale and framing, anchored on the Players heading. The whole build is shown beside the whole picked picture first, then at most about four steps, one per real fork, with coupled numbers moving together: the friend rows (row look, titles, empty row), the footers, the colours (third human, third bot, converted bot), and the rematch line. A difference from a picked picture is reported as "differs". The player-experience reviewer runs once over the whole branch after the owner's match, not here (step 2, package branch).

### 10. Owner match

- Before the match, `sh tools/warroom_open.sh` shows no unrecorded round.
- The relay (question 12): an experimental relay on its own Fly app, performance-1x 2 GB like production (user, 2026-12-13), which `relay/fly.toml:24-26` already selects, so the deploy below changes no size. The owner creates the app. Once the owner names the app, deploy the branch sha from the repo root as the release does (`.github/workflows/release.yml:129`), so the build context is `relay/` (`relay/Dockerfile:5-7`) and rooms, which live in one process, stay on one machine (`docs/development.md:161`): `flyctl deploy "$PWD/relay" -c "$PWD/relay/fly.toml" -a <owner-named app> --ha=false`. Then `fly machine list -a <app>` shows one machine, `/health` answers on its hostname, and a protocol 4 create, two joins and a start go through that hostname before the match.
- Created 2026-12-13 on the owner's word: app `wargrid-relay-p9` (`wss://wargrid-relay-p9.fly.dev/ws`), `fra`, one performance-1x 2 GB machine, relay deployed from `91b47163` (its relay equals task 3's `be174616`); `/health` 200, and a three-socket protocol 4 probe at capacity 3 got a start with seats `[1,2,3]`. Redeploy only if a later task changes `relay/`.
- The match brief gives:
  - the build sha;
  - the relay's hostname; the clients reach it through the prerelease relay setting;
  - the decisions in the P9 row, and whether the build has each;
  - the raw picks of any round this package ran (`sh tools/warroom_open.sh <round>`);
  - a request to count the matches that ended by a drop or a hidden tab, as data for the P9-before-P8 order.
- Three humans and three bots on Ashfall, desktop, Mac host, for ten minutes.
- Work on the package stops until the match. Measuring and polishing come after it and aim at what it showed.

## Verify (each task, then the whole branch)

```sh
mkdir -p build; fail=0
(cd relay && go test -race ./... > ../build/p9-relay.log 2>&1) || { echo "relay failed"; fail=1; }
(cd relay && golangci-lint run > ../build/p9-lint.log 2>&1) || { echo "lint failed"; fail=1; }
sh tools/run_conformance.sh > build/p9-conformance.log 2>&1 || { echo "conformance failed"; fail=1; }
for s in match kill left-mid trio-bots trio-perturb trio-play-on trio-left-first trio-result lobby lobby-left lobby-pick lobby-host-leaves team team-guest-defeated team-guest-quits team-host-leaves team-defeated-host-leaves rematch version; do
  sh tools/run_netplay.sh "$s" > "build/p9-netplay-$s.log" 2>&1 && grep -q "^NETPLAY PASSED $s " "build/p9-netplay-$s.log" || { echo "$s failed"; fail=1; }
done
WARGRID_TEST_ONLY=test_launcher sh tools/run_tests.sh > build/p9-launcher.log 2>&1 && grep -Eq '^TESTS PASSED [1-9]' build/p9-launcher.log || { echo "launcher failed"; fail=1; }
sh tools/run_tests.sh > build/p9-suite.log 2>&1 && grep -Eq '^TESTS PASSED [1-9]' build/p9-suite.log || { echo "suite failed"; fail=1; }
sh tools/run_checks.sh > build/p9-checks.log 2>&1 || { echo "checks failed"; fail=1; }
echo "fail=$fail"; [ "$fail" -eq 0 ]
```

Expected red until their task lands: `test_lobby_third_human_seat_fits` (task 6), `trio-bots` and `trio-perturb` (task 7); every other failure is a regression. The whole block is green before the pair look. Add `trio-bot-swap` to the netplay loop once task 8 is built. Run the netplay loop after every relay or launcher task, not only at the end. Since protocol 4 rooms carry their own capacity, a relay process default of 3 seats (`relay/main.go:222`) shows only in legacy rooms, and only conformance's legacy-room case (task 2), run against the built binary, catches it; `TestLegacyRoomsKeepTheRelaySeatCount` uses `testConfig()`'s fixed 2 seats (`relay/shutdown_test.go:37-39`).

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
  - [guide 11](../../guide/11-multiplayer.md) updated ("Seats and start" :137, "Capacity and availability" :267, the netplay scenario list :174, the message table's `welcome` row :108 with `capacity` and `seats`) with its `Checked against` footer;
  - what task 8 changed, to be described at harden:
    - the empty slot to a bot (to-bot) in the lobby, and the bots' team contract: `MatchSettings` reads `bots[].team`, rows without one stay on team 2;
    - the converted-ally replay acceptance in the headless client (`_online_teams_error`);
    - the `trio-bot-swap` scenario and its headless test controls `--leave-after-joined` and `--convert-on-left`, with the `NETCLIENT ROSTER` line: [guide 11](../../guide/11-multiplayer.md) and [guide 13](../../guide/13-testing-and-tooling.md), each with its `Checked against` footer;
    - the scenario checks the settings frame the headless host builds; the launcher's own frame is pinned by `test_launcher.gd` P9B1, so between them the path is covered;
  - one STATUS line;
  - the P9 and P8 rows' protocol wording.
- **Merge:** squash-merge after the tag `p9-three-friends-tip`, per [AGENTS.md](../../../AGENTS.md) "Reference handling and Git".

## Not in this plan

- The G7 diagnostics (fingerprint, command digest, lanes, full hostile table and `parseEnvelope` fuzz target).
- G8 eviction, G9 teammate strip, and the Q9, Q8 and Q10 builds with the reason line, answered 2026-12-13 against the one page's G10 section: Zero Hour's latched defeat with the units destroyed, the whole map for a defeated player, "P2 has been defeated" with a UI sound, and "Your team lost its last base building" in team matches. G7 is answered too (a 30-tick input digest; one SHA-256 fingerprint over the rules and unit tables, refused when missing or 0, with the selected-map check kept; the mismatch line per device; the final tick, winner and last window compared at the match end).
- G5's gate measurements and G3's exit gate.

These are later in P9, after the owner's match, each with its own task list then.
