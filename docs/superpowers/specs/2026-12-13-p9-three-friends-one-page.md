# P9 You and two friends vs three bots: one page

Row P9 in [packages](../../packages.md) (both columns, every rider), planned in the [online teams design](2026-11-16-online-teams-design.md) (journey step 9 at :25, gate at :69, proposal at :78, requirement at :91) and moved ahead of P8 as a desktop-first slice (user, 2026-12-06; this supersedes the "after P8" order at :38 and the orders against P8 and the nights Lighter relay frames, Adaptive input delay and Cheaper step at :55-57; the relay machine sizing stays at the gate). Branch `p9-three-friends` from `main` `32107ad5`; every code citation below is at `32107ad5`. Plan for the build day: [slice plan](../plans/2026-12-13-p9-three-friends-slice.md). The slice touches `relay/`, `protocol/`, the launcher, the online driver and the headless client; it changes no simulation code.

## What the player will notice

- **Host game** offers two friend slots: the host plays with one friend, as today, or two. With two friends the host adds up to three bots, so on Ashfall it is you and two friends against three bots.
- **Both friends join with the same code.** Each friend row fills as that friend arrives and shows their faction; a row whose friend has not come says so. The footer keeps today's closing clock (`room closes in m:ss` in the last three minutes, `launcher.gd:84-86`, `:1184-1186`).
- **A friend who does not come:** the host turns that empty slot into a bot and starts. A friend who leaves before the start frees the seat for the same code, as today (P20).
- **In the match** nothing new is drawn: a drop or a desync still ends the match for everyone, and a defeated friend may still watch and leave without ending it (night 7, `lockstep.gd:130-137`).
- **Play again** works with three humans, and the result panel says who has already pressed it (owner question 10 below, "who pressed Play again"; not the M9 drops' Q10).

## Observations that would refute it

Existing data first:

- **Three clients already share one room**, and the 3-seat hash comparison already exists on both sides. `trio-play-on`, `trio-left-first` and `trio-result` run three clients through one relay with `WARGRID_SEATS=3` (`tools/run_netplay.sh:292-324`). Each client compares every counted seat against its own hash and ends on the first mismatch (`lockstep.gd:328-339`). The relay groups three seats and logs the odd one (`relay/room.go:437-439`, pinned by `TestHashGroupsNameOddSeat`, `relay/hash_test.go:134-146`). What no run has done yet is three humans plus host-run bots: the trio scenarios have no bots and the `team*` scenarios have two humans. A 3-human, 3-bot run that desyncs or stalls would refute "items 1-3 are a day's work".
- **Host-run bots on a Mac:** six bots on one dev machine cost a team-match tick of p95 2.895 ms ([bot hosting research](../../reference/bot-hosting-research.md):35). If guests see "Waiting for player 1" more than once in the owner's match, the host is too slow.
- **Relay load:** the spike's Go port took 5.2 % of a shared vCPU for one 6-seat room at 30 Hz, 9.4 % for two and 38-39 % for ten ([relay stack spike](../../reference/relay-stack-spike.md):33-35). Today's machine is larger (`performance-1x`, 2 GB, `relay/fly.toml:24-26`; the [development notes](../../development.md):161 still say "one shared-cpu-1x 256 MB machine", so the gate measures the deployed size before it relies on either). One 3v3 room is not expected to load it, and the 1, 2 and 4-room measurement stays at the gate ([blueprint](../../blueprint.md):766).
- **Browser or Deck host:** the bar is already decided and is measured at the gate, not re-asked: "over 3 runs each, the Deck Firefox host's median guest stall time per minute stays within 25 % of the Mac host's (or within 1 s per minute, whichever is larger), and its median 'Waiting for player N' count per run is at most 2 above the Mac host's" ([design answers](../../reference/design-answers-2026-11-08.md):2191, user, 2026-12-06). Until it passes, bots need a desktop host, and a browser host gets the reason line "Bots need a desktop host for now" ([bot hosting research](../../reference/bot-hosting-research.md):8).
- **Player-side**, to watch for in the owner's match: a friend cannot tell which row is theirs, or who is still missing; the host does not find the control that turns an empty slot into a bot; the converted bot plays on the side the host did not expect; and texts written for one friend ("Your friend", "your teammate", `launcher.gd:54-56`, `:80`, `:99-100`, `:108`; `online_driver.gd:346-347`, `:464`, `:472-474`) read wrong with two.

## First playable slice (G4)

Three humans plus three host-run bots on Ashfall, desktop only, with a Mac host:

1. **Per-room seat count.** Each room has its own human capacity, which the creating hello sets. Today `WARGRID_SEATS` is one number for the whole process (`relay/main.go:222`); a room copies it when it is created (`relay/room.go:669-670`), and that number gates admission (`:247`), the start (`:369`) and the rematch (`:503`). Rooms of protocols 2 and 3 keep today's bytes and the process value. The protocol number is owner question 1.
2. **The host's slot choices** (how and when, per owner question 2). Host game opens the room as today. The host picks one or two friend slots (the control: owner question 13) and up to three bots, on any map with enough starts (Ashfall has 8). Under question 2 b the room starts on the host's Start match once every friend slot is filled; under a it starts on fill. With two friend slots, Start stays off until at least one bot is in the room ("Add a bot to play against.", today's `NO_BOT`): three humans and no bot would be a free-for-all (`match_settings.gd:40-41`), and humans on both sides is P11. The host can turn an empty friend slot into a bot and start (owner questions 2, 6 and 15).
3. **The three-human lobby** on both host and guest: a friend row per slot, bots numbered after the humans, and texts for two friends. A guest sees the other friend's row too, filled or open, from the `welcome`'s seat list and later `joined`/`left` (today a guest ignores both, `launcher.gd:1396`, and lists only Host and You, `:545-556`), so the missing list is on every screen, not only the host's.
4. **3-seat hash comparison** with three host-run bots: today's comparison, now exercised by a new 3-client netplay scenario with bots on Ashfall, with equal hashes on all three seats against the oracle.
5. **A drop or a desync still ends the match.** This keeps the existing defeated-guest exception: a defeated guest leaving does not end the match (`lockstep.gd:130-137`, design answers :1128). The host's leave ends it while its bots live.
6. **Mac host.** A browser or Deck host for bots waits for the gate measurement above.

## Brief items

| Item | Where | Reason |
|---|---|---|
| G1 per-room seat count | slice | slice item 1. The row's "protocol 3" wording predates P20, which took that number (`wire.gd:3`, `relay/room.go:20-21`); owner question 1 |
| G2 no-show path | slice | turning a slot into a bot is the same live capacity change as the host's slot choice. The friend rows double as the missing list, and the footer already shows the clock. A leave freeing the seat already works (P20). It falls after the cut line if the day runs short (see the last section) |
| G3 M9 exit gate, a real 3v3 with friends without desync | later in P9 (gate) | needs the gate items below and the friends' match |
| G4 desktop-first slice | slice | this page |
| G5 gate measurements (3-client headless netplay with three host-run bots, relay at 1, 2 and 4 rooms, Mac rendered and headless 3v3 rows, Deck report-only, browser or Deck bot host bar) | later in P9 (gate) | after the owner's match (row, 2026-12-06). The 3-client headless run with bots is already in the slice as its first evidence. The browser host's guard ("Bots need a desktop host for now") lands with the Deck measurement at the gate |
| G6 rider #81: 3-seat comparison with a dead seat or a mid-match leave | slice | pins of today's behaviour, written tonight. A dead seat "still counts until the socket closes" (`relay/room.go:48`), and a leave clears pending comparisons (`:567`) |
| G7 protocol rider: fingerprint, command digest, named lanes, hostile-frame table and Go fuzz target | later in P9 (gate), same bump | its fields are reserved in the bump (table below). Hostile cases for the slice's new fields come with the slice |
| G8 relay evicts a strict desynced minority | later in P9 (gate) | out of the slice by G4. It needs a rule that lets the match go on after an undefeated seat leaves, and that rule does not exist (`lockstep.gd:130-137` ends the match). Designed after the owner's match, beside P8's seat lifecycle. Its warning and decision messages are reserved in the same bump |
| G9 teammate strip in the Team chip (credits, low power, army size; no gifting of credits or units) | later in P9 (gate) | a HUD look nobody has picked, so it needs its own War Room round when built. Not in G4's items 1-3 |
| G10 two headless checks, then Q9, Q8, Q10, then the reason line | checks done; questions in the morning; build later in P9 (gate) | both checks pass on today's code (below). The answers and the reason line "You lost your last base building" are built after the owner's match |
| G11 "show who has pressed Play again" (spec :78) | slice, if the owner says yes (question 10) | with two friends, today's "Your friend wants a rematch" (`online_driver.gd:346`) is wrong anyway. The relay already sends `again {seat}` to the others (`relay/room.go:535-540`), so it is a client-only change |

## The wire

### Owner question 1: extend protocol 3, or bump to 4

The row says "per-room seat count (protocol 3)" (2026-11-16), and its 2026-12-06 part says "per-room seat count with protocol 3". Since then P20 shipped protocol 3 as its live-room lobby (`wire.gd:3` `const PROTOCOL: int = 3`; `relay/room.go:21`), and it is live for 0.19 and 0.20 clients.

- **a) Extend 3 in place (the row's wording).** The creating hello gains `capacity`. The `welcome` gains a required `capacity` echo and the list of present seats. A creator whose `welcome` lacks the echo is talking to an old relay: it closes, and the room dies as "host left" (`relay/room.go:560-561`). Without that check, an old relay accepts the hello and silently keeps two seats (`relay/envelope.go:99-109` reads only `protocol`, `build`, `match` and `settings`; `relay/room.go:261-262` sends no echo). The third human would then get "match full" (`:247`). Clients of different builds never meet in a room, because the build is compared before anything else (`:241`), so the only "old" party is the relay. The upgraded relay needs a per-room flag either way: a present `capacity`.
- **b) Bump to protocol 4.** One relay serves 2, 3 and 4 side by side, and 2 and 3 keep their bytes. An old relay refuses a 4 hello before any room exists (`relay/room.go:631-632` "protocol mismatch"), and the client already shows "The relay runs a different version. Try again later, or update Wargrid." (`launcher.gd:111`). That needs no new client logic. The number is the per-room flag. The rider asks for "one protocol bump", and the private reference sweep's A1 says "A new field means a protocol bump". Prerelease builds talk to the production relay by default (`join_link.gd:3` `DEFAULT_RELAY`; prereleases skip both deploys, [development notes](../../development.md):205), so a slice build there fails at once with a clear message. Costs: conformance's "4 is unsupported" probe moves to another number (`protocol/conformance/conform.go:241-245`, `relay/envelope_test.go:96-97`), and the P8 row's "Protocol 3" wording changes.

**Recommendation: b, as a close call, not because safety forces it.** The outside wire review argued that extending 3 needs a second handshake. Its check found that this does not follow: one required field in the existing `welcome` would do. The case for 4 rests on four points: the existing refusal path, a clean per-room flag, the rider's "one bump", and slice builds meeting the production relay. The fields below are the same under a and b.

### Fields

S = slice. L = later in P9, same bump.

| Message | Field | When | Note |
|---|---|---|---|
| `hello` (create) | `capacity`: humans, host included, 2 or 3 | S | refused on a join, and on create outside 2..3. The parse only records it (as `badSettings` is recorded, `relay/envelope.go:29-30`); the registry checks it after the protocol, so an unknown protocol still gets "protocol mismatch" first. Under a, a protocol 3 create without it stays valid (0.19 and 0.20 clients) |
| `welcome` | `capacity`, `seats` (present seat numbers, ascending, the joiner included, like `start.seats` at `relay/room.go:284`) | S | a second guest learns of the first. Only in capacity-aware rooms; a protocol 3 room without `capacity` keeps P20's bytes. Under option a, `capacity` is the old-relay check |
| `settings` (host) | `capacity`, beside the stored `settings` object | S | the live slot change and the empty-slot conversion. The relay forwards it to the guests with the settings (today it forwards only the object, `relay/room.go:308`). A value below the present count is ignored, not refused, since a refusal closes the host and with it the room (`:482-485`), and the relay starts nothing until the host's next stored settings; on the `joined` that caused it the host's launcher restores the capacity (dropping a converted bot), so its next settings land again (plan tasks 3, 6 and 8). The `settings` object stays opaque bytes, as today |
| `settings` object | `bots[].team` (1 or 2) | S | only if the converted bot joins the humans (owner question 6). Today every online bot is on team 2 (`launcher.gd:304-308`) |
| `start_request` / `start` | shape unchanged; the relay starts when present = capacity and no present seat is refused (plan task 3, audit B4) | S | owner question 2. `start.seats` may be `[1,3]` after a leave and a conversion under question 6b a (compaction gives `[1,2]`) |
| `again` / rematch | unchanged; "every seat" counts the room's capacity | S | today it counts `cfg.seats` (`relay/room.go:501-512`) |
| `tick.hash` | `{tick, value}` unchanged | S | the 3-seat comparison as today |
| hostile-frame cases | for `capacity` and `seats` | S | `capacity` in `relay/envelope_test.go` and conformance; `seats` in `game/tests/test_wire.gd` and the vectors, since a client never sends it |
| `hello` | `fingerprint` | L | algorithm and sentinel: owner question 8. The slice sends no fingerprint; it lands with G7, before 4 is published. Slice builds are prereleases with their own `-dev+<sha>` build strings, so build equality keeps them apart meanwhile |
| `tick.hash` | `cmds` (command digest) | L | interval: owner question 7 |
| `tick.hash` | `lanes`, four named 8-hex sub-hashes, with per-section sub-hashes kept locally | L | follows A3's "4 lanes × 8 hex" (reference sweep, private) |
| `error` | `fingerprint mismatch` | L | wording: owner question 9 |
| hostile-frame table, Go fuzz target over `parseEnvelope` | | L | the later rider (2026-11-27) overrides the blueprint's "after P9" (:777) |
| `desync_warning`, `desync_decision` | | L | G8. Designed after the owner's match |

Not in P9: the resume token (P8; the P8 row's "Protocol 3" follows question 1), ready-up (P11), and a feature list in the hello (see Decided for you).

### Compatibility and rollout

- **0.19 and 0.20 clients** speak 3 and keep working on an upgraded relay. Their rooms keep the process seat count and today's bytes, which the existing conformance cases and lobby tests pin (`protocol/conformance/lobby.go:24-54`, `relay/lobby_test.go:42`).
- **A mixed-version join** is refused before admission, with existing reasons. A different build gets "build mismatch" first (`relay/room.go:241`; `lobby_test.go:150-164` pins build before protocol), and the client shows its version message (`launcher.gd:110`). The same build always speaks the same protocol. A new client on an old relay gets "protocol mismatch" under b, or a missing echo under a.
- **Live P20 lobbies cannot survive a relay replacement today, with or without P9.** Rooms live in memory (`relay/room.go:586-597`), draining closes unstarted rooms (`:177-182`), and "A relay deploy ends matches in progress, so release when nobody is playing" ([development notes](../../development.md):205). P9 adds no new cost here.
- **Order:** (1) the contract, its vectors and conformance cases, with 2 and 3 bytes unchanged. (2) A relay serving 2, 3 and 4 for the owner's match, where owner question 12 decides which relay. (3) The owner's match. (4) The G7 fields and the gate. (5) The production relay replaced in an empty window, with a test start of 2, 3 and 4 on both hostnames ([development notes](../../development.md):161 keeps the older endpoint). (6) New clients published. Under question 12 b, (5) happens at (2) by a manual deploy of the branch, and no release from `main` goes out between (2) and P9's merge, since it would put back a relay without 4. If rollback is needed, clients go back first; the relay goes back only after the rooms of the new protocol have ended.

## Q9, Q8 and Q10 (G10)

Superseded 2026-12-13 by the owner's answers to questions 3-5 (see Owner questions); the evidence below stays as the record of today's behaviour.

**T1's evidence** (commit `69466107`, `game/tests/test_factions.gd:71-89`; full suite 2447 cases, 0 failures). In a team match:

- A seat that loses every `counts_for_victory` building leaves `survivors()` while its team and the match go on.
- Its builder's new barracks brings it back (`test_team_seat_rebuilds_and_returns`).
- An unfinished site, alone, keeps a seat alive, even after its builder dies (`test_team_seat_with_only_a_site_stays_alive`).

The cause: `_survives` is recomputed from buildings on every evaluation and nothing latches it (`simulation.gd:204-207`, `:221-231`). Zero Hour latches: `m_isDefeated[i] = true;` (`GeneralsMD/Code/GameEngine/Source/GameLogic/ScriptEngine/VictoryConditions.cpp:192` @ `0a05454`).

**Q9. When a player is defeated, what happens to their leftover units?** ([M9 drops](../../questions/next-m9-drops.md):53-55)

- Reference (Zero Hour): they are destroyed at once. `p->killPlayer();` under the comment "destroy any remaining units (infantry if its a short game, for example)" (`VictoryConditions.cpp:219-220`), after the latch at :192.
- Today: they stay under the player's control, and a builder can rebuild and bring the seat back (T1). The out seat reads "You are out. Your teammate plays on: watch, or leave from the menu (Esc)." (`online_driver.gd:472`).
- Options: a) destroyed and latched, Zero Hour's way; b) today's: they stay, and a rebuild brings the seat back; c) they stay but take no orders; d) they go to a teammate. (The question file has three options: its a is a here, its b "stay and fight on with no owner control" is c here, its c is d here; today's behaviour, b here, is new.)
- **The question file recommended a**, "because it is ZH and matches Wargrid's 'a seat survives while it owns a victory building'" (:55). This page reverses it.
- **Recommendation: b, with the out line reworded** so it does not say "out" to a player who can still rebuild. b needs no simulation change. a needs a new latch and a kill in the simulation, which re-pins traces, and flips the second check of `test_team_seat_rebuilds_and_returns` (`test_factions.gd:77`), which then becomes the latch's pin. The private RTS research sweep recommends b.
- **Out line wording** (owner question 3): one line, "You have no base building left. Rebuild with a builder, or watch your team.", promises a rebuild when no builder is alive and drops today's "(Esc)". The player-experience review proposes two: with a builder alive, "No base building left. Build one with your builder to get back in, or watch your team (Esc to leave)."; with none, "You are out. Your team plays on: watch, or leave from the menu (Esc)." The host's variant (`online_driver.gd:474`) says "your team" in place of "your teammate".

**Q8. What does a defeated player see?** (:49-51)

- Reference (Zero Hour): the whole map, with the radar forced on. `ThePartitionManager->revealMapForPlayerPermanently( p->getPlayerIndex() );` (`VictoryConditions.cpp:195`), and `TheRadar->forceOn(TRUE);` for the local player (:236).
- Today: the out seat keeps its team's fog view and watches through the team's radar (`minimap.gd:277`, `:291-295`; P22 team fog).
- Options: a) the whole map, Zero Hour's way; b) only what their team sees (today); c) nothing, so the match ends for them.
- **The question file recommended a**, "because it is ZH and fun to watch" (:51). This page reverses it.
- **Recommendation: b.** With Q9 b, a seat that comes back after a full reveal would keep the whole map. In co-op a defeated friend could also call out enemy positions over voice, which next-m9-drops.md:51 already notes. b needs no change.

**Q10. Should everyone get a message when a player is defeated or drops?** (:57-59)

- Reference (Zero Hour): a text line plus a sound. `TheInGameUI->message("GUI:PlayerHasBeenDefeated", ...)` and `TheAudio->addAudioEvent(&leftGameSound);` (`VictoryConditions.cpp:198-201`).
- Today: nobody is told. The announcer speaks only the match verdict (`sound_director.gd:296`).
- Options: a) a text line plus a sound, Zero Hour's way; b) text only; c) an announcer voice line (the question's original recommendation).
- **Recommendation: a.** One line in the top-left feed, with an existing UI sound and no new voice asset. A 3v3 has up to five such moments and today nobody hears of any. With Q9 b, a seat that returns gets a matching line.
- **Feed wording** (owner question 5): the starting pair "P2 is out" / "P2 is back" states a finality Q9 b removes. The player-experience review proposes "P2 lost their last base building" / "P2 is back in".

**Reason line under the result heading.** The rider's line is "You lost your last base building", under "Defeat" (`result_panel.gd:292-296`) when the local seat lost its last building. With Q9 b, it shows only when the match ends, never while the team plays on. In a 3v3 the team lost, so the player-experience review proposes "Your team lost its last base building" for team matches, keeping the rider's singular for a 1v1 (owner question 5). It also notes that "base building" is a term the game does not teach (the base-hit alert counts defences, which `counts_for_victory` does not, `sound_director.gd:172`): a hypothesis for the owner's match. It is built with the answers, later in P9.

## Tests

The tests written tonight (T5) are named in the [slice plan](../plans/2026-12-13-p9-three-friends-slice.md). They cover facts no owner question decides:

- pins: protocol 2 and 3 rooms keep the relay's seat count (`TestLegacyRoomsKeepTheRelaySeatCount`), and the G6 3-seat comparison with a dead seat and across a mid-match leave (`TestThreeSeatHashWithDeadSeat`, `TestThreeSeatHashAcrossMidMatchLeave`);
- red: a guest at seat 3, welcomed with host-shaped settings (`players` rows for 1-3, bots 4-6) on Ashfall, stays, lists three humans and three bots, and fits at main's `SIZES` (`test_lobby_third_human_seat_fits`, `game/tests/test_launcher.gd`);
- red: `trio-bots`, three clients with three host-run bots on Ashfall (`tools/run_netplay.sh`).

The side-by-side 2-human and 3-human relay test needs the hello field, so it is written with plan task 1.

The build adds tests that need the owner's answers:

- the side-by-side room test (question 1's hello);
- Host game offering a second friend slot, and the start rule (question 2), with a capacity below the present count ignored, not refused, and the host undoing its conversion when that friend joins;
- the empty-slot conversion, with the bot on the team question 6 sets;
- row geometry after the pair look;
- the rematch line naming who pressed (question 10);
- a protocol 2 and 3 byte check against an upgraded relay;
- vectors for the new fields.

Every new command or field gets its hostile case.

## Visual numbers nobody picked

These are starting values; the owner re-picks them at the pair look. They are never Decided for you.

- **Second friend row:** the same height, padding and look as today's Friend row (`launcher.gd:536-540`). Both sit in the Team 1 panel (the online heading, `launcher.gd:508`), above the bots. Their titles are owner question 14.
- **Empty friend row (the missing list):** today's dashed "Open" row with its muted "Waiting for your friend…" meta (`launcher.gd:539`), one per empty slot; its title follows owner question 14 (recommended "P3 · Open").
- **"Make it a bot" control** (owner question 15): it does not fit the action column. As a button it needs 116 px at the launcher's 14 px button text (88 px of SemiBold text plus 14 px padding each side, `launcher_theme.tres` "field"); the column is 72 px and the bot row's X a 40 px square (`launcher.gd:43-45`). Options and recommendation: question 15.
- **Add or remove a friend slot** (owner question 13): options and recommendation in question 13.
- **Footers while waiting** (owner question 16): options and recommendation in question 16, each followed by today's clock (`CLOCK`, `launcher.gd:84`), shown from 180 s (`CLOCK_FROM_SEC`, `:86`).
- **Colours:** the third human takes ally green `4ad49b` / `3cf0b4` and the third bot enemy yellow `f8e425` / `ffe100` (`palette.gd:57-58`, the offline relation families). Today the online palette colours players 1 and 2 and two bots only (`palette.gd:40`, `:50-53`). Blue, teal and green put three cool hues on one team, and blue and teal already read alike (STATUS F60): judge them at play zoom.
- **The converted bot's colour** (task 8, after the cut): it keeps the cool hue of the slot it fills. Today's palette gives every bot an enemy slot by index (`palette.gd:50-53`), so an ally bot holding player 2 would draw red.
- **Rematch line:** per owner question 10, in today's rematch line style.

**The blocking War Room round `p9-lobby` answers owner questions 13 to 16** (`warroom/rounds/p9-lobby/`, steps `slots`, `to-bot`, `names` and `waiting`, after a whole-look step); they are not asked again in the selector. It runs after the selector answers to questions 2, 6 and 11, whose recommendations its pictures assume, and before task 6's slot control and task 8 are built. The rematch line and the third human's and bot's colours repeat picked looks or the offline relation families, so the pair look re-picks them beside today's lobby (the 2026-11-26 lobby-look round pictures).

## Decided for you

These are measurement and implementation details, reversible on the owner's word:

- **No `rev`, no `pick_seq`, no lobby snapshot message, and no feature list in the hello** (the outside review proposed all four).
  - What replaces the snapshot: `welcome.capacity` and `welcome.seats`, `joined` and `left` to every seat, and `capacity` in the forwarded settings.
  - A late guest pick can only lose its start choice, because a human's faction is a lockstep command after the start (`online_driver.gd:113`, `launcher.gd:1532`).
  - The feature list was between a client and the relay. It is not needed because the relay deploys before the clients (`.github/workflows/release.yml:124-138`) and 4 stays unpublished until the G7 fields land (rollout below).
  - Accepted risk: a replacement guest may inherit a departed guest's start until the host's next settings (`launcher.gd:1427`).
- **Bots are numbered after the humans** (4-6 with three humans) when the seats have no gap; with seats `[1,3]` (a removed or converted P2 slot) the first bot takes player 2 (owner question 6 b; plan task 5). Their teams are carried in the settings and read by the launcher, the driver and the headless client alike, instead of being derived from counts (`launcher.gd:1529`, `online_driver.gd:366-367`).
- **`welcome.seats` is sorted ascending and includes the joiner**, like `start.seats` (`relay/room.go:284`), so conformance can compare bytes.
- **A capacity below the present count is ignored, not refused**, like an early `start_request` (`relay/room.go:369`); a refusal would close the host's socket and the room (`:482-485`). The ignored lowering blocks the start until the host's next stored settings, so a Start right after it never launches the old setup.
- **The slice's 3-client scenario** runs on Ashfall with `--bots 4:…,5:…,6:…`, without `WARGRID_SEATS`, and ends with equal hashes against the oracle.
- **The waiting view's clock** keeps the client's own estimate (`launcher.gd:1188-1190`); no relay-sent expiry.

## Owner questions

Answered 2026-12-13 ([design answers](../../reference/design-answers-2026-11-08.md#p9-owner-questions-user-2026-12-13)). Questions 3, 4 and 5 went against this page's recommendations after a research pass over six engines: Zero Hour's latched defeat with the units destroyed, the whole map for a defeated player, "P2 has been defeated" with a UI sound. Questions 13-16: round `p9-lobby`, picks whole C (P38's row menu on every row), slots E, to-bot F, names B, waiting C. Questions 8 and 9 were revised the same day: one SHA-256 fingerprint over the rules and unit tables with the selected-map check kept, and a mismatch line per device; the experimental relay runs performance-1x 2 GB like production.

1. **Extend protocol 3 or bump to 4?** a) extend 3, the row's wording (2026-11-16), with a required `capacity` echo in `welcome`; b) protocol 4 beside 2 and 3. **Recommend b, as a close call**, for the reasons under The wire.
2. **How does the room start, and how is its capacity set and changed?** The row: "the host sets the friend slots and bots before Create match, the match starts when everyone has joined" (2026-11-16; design answers :1126). The later P20 decision: "the room starts on the host's `start_request`, not when it fills" (:2002). a) Start on fill, with capacity fixed at create. b) The P20 live room: Host game opens with one friend slot (today), the host adds or removes a friend slot live (capacity 2 or 3; the control is question 13), Start match unlocks when every friend slot is filled, and turning an empty slot into a bot lowers the capacity. **Recommend b.** It is the later decision, the owner played it and said the lobby "worked, nothing to fix" (design answers, 2026-11-26), and guest picks arrive after the welcome (`launcher.gd:1388-1390`), so a start on fill would start before the last friend's pick arrives. Opening with one friend slot is a starting value the owner may change.
3. **Q9 leftover units:** Zero Hour destroys them and latches the defeat; the question file recommended Zero Hour's way (:55). **Recommend today's way** (they stay, and a rebuild brings the seat back), reversing the file. Out line: a) one line, "You have no base building left. Rebuild with a builder, or watch your team."; b) two lines by whether a builder lives, "No base building left. Build one with your builder to get back in, or watch your team (Esc to leave)." and "You are out. Your team plays on: watch, or leave from the menu (Esc)." **Recommend b**: a promises a rebuild that may be impossible and drops "(Esc)".
4. **Q8 what a defeated player sees:** Zero Hour shows the whole map; the question file recommended Zero Hour's way (:51). **Recommend today's team view**, reversing the file.
5. **Q10 message on a defeat:** Zero Hour shows a text line plus a sound; the question file recommended an announcer voice line (:59). **Recommend Zero Hour's way**, with an existing sound. Words: a) "P2 is out" / "P2 is back"; b) "P2 lost their last base building" / "P2 is back in". **Recommend b**, since under question 3's recommendation a seat is not finally out. Reason line under Defeat: a) the rider's "You lost your last base building" everywhere; b) "Your team lost its last base building" in team matches, the rider's line in a 1v1. **Recommend b.**
6. **The converted slot's bot.**
   - **6a, which team, and how many slots?** a) the humans' team, so two friends still get a 3v3 (lobby Q4's reason, [lobby questions](../../questions/next-m9-lobby.md):30-32); b) the enemy team, like every online bot today (`launcher.gd:304-308`), which makes it 2v4; c) the host picks per bot. **Recommend a, with one slot only.** Two empty slots means playing alone, which is Skirmish. Under a, the bot cap counts enemy bots (at most 3), so the converted bot is a fourth bot.
   - **6b, which player number does it take?** This fixes the start contract that P8's resume, P10's takeover and replays inherit. a) The empty slot's number: seats `[1,3]` with bot player 2; the relay keeps seat numbers. `Lockstep.for_start` already hands non-seat players to seat 1 (`lockstep.gd:58-64`), but every place that assumes "humans 1..N, then bots" changes: `MatchSettings` checks `players` and bots against the start's seat list (`match_settings.gd:66`, `:74`), a per-player team list replaces `MatchSettings.teams`' "seats first, then bots" order (`:39-44`, read by player number in `skirmish.gd:104-106`), and `OnlineDriver.create` and the headless client take it (plan task 5; the palette in task 8). The bot keeps the missing friend's place and colour. b) Compaction, the outside review's proposal (private wire answer, :112-122): before the start the relay renumbers the waiting friends to `1..capacity`, so seats stay contiguous and bots follow them; today's "humans first" code mostly holds, but friend 3 becomes P2 and changes colour and title in the lobby, and the relay gains a renumbering step plus a message that tells the moved friend its new seat (the outside review's personalised lobby snapshot, dropped under Decided for you), and its picks and placement must follow. **Recommend a**, as a close call: one renumbering-free contract for P8 and P10, at the cost of the wider client change listed in task 5.
7. **Command digest (G7):** the reference (sweep A2, private) is "an FNV over that tick's executed, canonically ordered commands", with 0 meaning unavailable. The outside review proposes a digest of every input in the 30-tick interval before the hash tick, because a difference at tick 17 shows up in the state at tick 30. **Recommend the interval**, keeping A2's 0 sentinel. Needed before the G7 work, not before the slice.
8. **Fingerprint (G7):** the reference (A1, private) is "an own FNV over sorted definition tables + map data + a `SIM_RULES_REVISION` constant", where "0 means 'not provided'". The outside review proposes SHA-256 over a manifest that includes every playable map, with no sentinel. A guest's hello carries no map (`launcher.gd:1283-1288`), so the manifest must cover all maps. Two separate choices:
   - **The 0 sentinel.** Reference first: A1 lets 0 pass ("0 means 'not provided', so older peers pass"; `FingerprintsDiffer => local != 0 && remote != 0 && local != remote`, report.md:67). a) A1 as is: 0 passes everywhere. b) 0 refused in public 4 builds, a departure from A1, because under protocol 4 no older peer exists that could only send 0. **Recommend b.**
   - **The hash.** a) A1's FNV, with the coverage extended to every playable map; b) the outside review's SHA-256 over the manifest. **Recommend a.**
   The slice sends no fingerprint either way (Fields table).
9. **Mismatch wording:** the decided message is "a plain version-mismatch message" from a static mock-up checked by the player-experience reviewer (spec :24, user, 2026-11-21), built as "Your game is v%s; your friend's is different. Both of you need the same version." (`launcher.gd:110`). The outside review proposes new strings. **Recommend keeping today's strings**, and adding one line only when the fingerprint lands: a) "Your game files differ from the host's. Install the same build."; b) the player-experience review's "Your game differs from the host's. Both of you need the same version: reload the page or update Wargrid.", since browser players install nothing and "build" is jargon. **Recommend b.**
10. **G11: show who has pressed Play again?** a) yes: the rematch line names who pressed and who is still awaited, in the slice; b) no: one line, "Waiting for your friends…". **Recommend a**, since today's singular line is wrong with two friends and the relay already sends the seat. Words under a, per viewer, in today's style: a friend pressed, "P2 pressed Play again · waiting for you and P3"; you pressed, "Waiting for P2 and P3…", then "P2 pressed Play again · waiting for P3"; a leave, "P3 left · Play again needs every player". The starting line "P2 wants a rematch · waiting for P3" reads wrong for a host who has not pressed, and "rematch" is not the button's word.
11. **Does P9's lobby build on `main`'s lobby or after P38's roster?** P38 has a one page and 193 lines of failing launcher tests, and waits for owner answers. a) On `main` now, so P38 rebases onto three friend rows; b) after P38 merges. **Recommend a.** P9 is the day package, and P38's changes (row menu, start numbers) apply per row, so they rebase cleanly in kind.
12. **Which relay does the owner's match use?** a) An experimental relay app serving 2, 3 and 4, typed into the test builds' relay setting (`launcher_settings.gd:55-60`). It is a new app and costs money on the owner's account. b) The production relay, redeployed in an empty window after conformance passes on 2 and 3 bytes. Relays deploy only through `release.yml` on a tag or by hand (`fly deploy relay … -a wargrid-relay`, [development notes](../../development.md):174), and P9 is not merged before its harden step, so b is a manual production deploy of the branch's relay at a named sha, which the owner orders by naming the app and the operation. Any release from `main` before P9 merges puts back a relay without 4 until the merge. c) A relay on the host's Mac (`ws://` is allowed for a local relay), which friends outside the LAN cannot reach without port forwarding. **Recommend b.** The 2 and 3 bytes are pinned by conformance and the lobby tests, and the production relay must serve 4 before P9 ships anyway; no release from `main` until P9 merges. Under b, rollout steps (2) and (5) become one: the production relay is replaced before the owner's match. Two costs come with it: the G7 and G8 relay changes still need a second production relay deploy at P9's merge release, and the freeze on releases from `main` lasts the whole gate (G3, G5, G7, G8), not only until the owner's match.
13. **How does the host add or remove a friend slot?** Answered in War Room round `p9-lobby`, step `slots` (under question 2 b; under a, the same control sits on the page before Create match). A) "+ Add a second friend" under the friend rows in Team 1, built like the offline "+ Add ally bot" (`launcher.gd:515`), and the grey X (lobby-look A) on an empty friend row, tooltip "Remove this friend's slot"; B) the same button in the count line beside "+ Add enemy bot", with the same X; C) a "Friends 1 | 2" toggle on the Team 1 heading; D) Zero Hour's slot menu (Open, Closed) on each empty friend row (`LanGameOptionsMenu.cpp:734-737` @ GeneralsGameCode `7a8afad71`); E) A's button with P38's row menu in place of the X ("Bot rows: a row menu with 'Move to other team' and 'Remove bot' (reverses the 2026-11-26 one-click X) (user, 2026-12-05)", design answers :2171). A filled row never gets a remove (no kick; P11). **Recommend A**: it repeats two looks main has, and if P38 lands first its menu replaces this X as it replaces the bot rows' (E).
14. **What are the friends called in the lobby?** Answered in War Room round `p9-lobby`, step `names`. The owner's rule for bots: "Lobby Bot N stays Bot N in the match" (user, 2026-12-06, `result_panel.gd:302`). In the match and result, humans are "P2"/"P3" (`result_panel.gd:298-300`). A) "Friend 1"/"Friend 2" in the lobby (this page's first starting value), P2/P3 in the match, one apart; B) the match name first on every row: the host sees "P1 · You", "P2 · Friend", "P3 · Friend" (an empty one "P3 · Open"), a guest "P1 · Host", "P2 · Friend", "P3 · You"; C) "Your friend" titles with P2 or P3 in the grey line; D) "Friend 1"/"Friend 2" in the lobby and in the match. **Recommend B**, the bot rule applied to humans; under A, "Friend 2" in voice chat means P3.
15. **Where does "Make it a bot" sit?** Answered in War Room round `p9-lobby`, step `to-bot`. It shows on an Open friend row only while the other friend is in (question 6a, one slot); removing the bot it made reopens the slot, and the code still works. A) a text button in the action column (this page's first draft), 44 px wider than the 72 px column on that row, with no room for the X; B) a link in the row's grey line, "Waiting for your friend… · Play with a bot instead" (this page's earlier recommendation); C) a bot icon beside the X, which widens every row's action column to 90 px; D) a "Make it a bot" button in the faction column an Open row leaves empty, at the faction picker's 224 x 40 px, the X kept; E) Zero Hour's slot menu (Open, Bot) in the faction column; F) P38's row menu, holding "Make it a bot" and "Remove this friend's slot". **Recommend D**, departing from the earlier B: a labelled button is findable at the no-show moment and the press swaps it for the bot's faction picker in place; B's link sits in the grey meta line and is the launcher's only web-style link.
16. **Waiting footers for two friends.** Answered in War Room round `p9-lobby`, step `waiting`. Each is followed by today's clock. A) host "1 of 2 friends here", guest today's "Waiting for the host to start" (`launcher.gd:82`), which is wrong while the room waits for the other friend; B) host "Start match unlocks when both friends join · 1 of 2 here", keeping what today's `FRIEND_WAIT` says unlocks Start (`launcher.gd:80`), guest "Waiting for 1 more friend · then the host starts" (this page's earlier recommendation); C) host "Start match unlocks when P3 joins", guest "Waiting for P3 to join · then the host starts", with question 14's names, so the footer and the Open row ("P3 · Open") say the same name. **Recommend C**, departing from the earlier B: one name in both places. Seats fill in join order, so no option tells the host which friend to message.

## Out

- Browser or Deck bot hosts (gate measurement).
- The G7 diagnostics and the G8 eviction (later in P9).
- The teammate strip (G9) and the Q9, Q8 and Q10 builds and reason line (later in P9).
- Reconnect and the resume token (P8).
- Ready-up, humans on both sides and colour pick (P11).
- A teammate taking over a base (P10).
- Predicted starts.
- A host-side notice when a friend is refused for a version mismatch (the host keeps "Waiting for your friend…" with no reason; proposed 2026-11-16, tracked later).
- Capacity above 3 humans.
- Changing production `WARGRID_SEATS`.
- The guide chapter, benchmark and Deck rows (package gate).

## Does the slice fit one day?

**Not all of it.** The relay and the protocol are about half a day with their tests and conformance. Making the launcher handle two friends touches about twenty-five places (plan task 6 lists them; the reviews added the pick handler, guest presence, the start tips, the cue timer, the reset and the count line), and the in-match texts and teammate logic touch about ten more (plan task 7). Then come the pair look and the owner's match.

**Cut line:** the per-room seat count, the three-human lobby with Start on a full room (per question 2), the in-match texts, the rematch line and the 3-client scenario with bots fit one day; the owner's match closes it. Turning an empty slot into a bot (G2's conversion, owner questions 2, 6 and 15) is the first task after the cut, so the first match is played with both friends present.
