# P9 Defeat and digest: plan for Q9, Q8, Q10 and G7 (2026-12-13)

Sibling of the [slice plan](2026-12-13-p9-three-friends-slice.md), for the items its "Not in this plan" leaves to later P9 work.

Sources:
- the [design answers](../../reference/design-answers-2026-11-08.md#p9-owner-questions-user-2026-12-13);
- the [one page](../specs/2026-12-13-p9-three-friends-one-page.md) "Q9, Q8 and Q10 (G10)" and its G7 rows;
- the P9 row in [packages](../../packages.md);
- two private research notes, `defeat-leftovers-and-vision-2026-12-13.md` and `netplay-digest-fingerprint-2026-12-13.md`. They count as proposals where the answers do not record them.

Branch `p9-three-friends`. Code citations are at `68092936`, Zero Hour at `CnC_Generals_Zero_Hour` `0a05454`, Klotho at `0dab860`.

Who builds:
- builders run on Sonnet;
- task 3 (HUD), task 2's out lines and task 5's launcher part run on Opus ([AGENTS.md](../../../AGENTS.md) "How a package runs" step 4);
- every task touches the simulation, netplay, the relay, the protocol or the HUD, so each gets an Opus (high) review (step 3).

Test output goes to a file and is judged by its exit code. Every suite, netplay, conformance and lint call takes `timeout: 600000`.

**Updated match order (user, 2026-12-18).** Skip the solo check throughout this plan. Build tasks 4 and 5, then start P5. The friends' match remains the P9 playtest. The separate approval for redeploying the experimental relay still applies.

**Approved by the owner 2026-12-14: tasks 1-3 build now; tasks 4 and 5 later, their relay redeploy after the solo check.** Owner question answers (user, 2026-12-14), the recommendation unless noted:

- 1 a, 2 a, 3 a, 5 d, 6 b, 7 b, 8 a, 9 both proposed wordings, 10 a, 12 a, 13 b, 14 b, 16 a, 17 a, 18 a, 19 all three recommendations, 20 a.
- **4 a, not b:** no pings once defeated. Zero Hour, OpenRA (team chat moves to the spectator channel, `IngameChatLogic.cs:155` @ `b70cab2b43`) and Recoil (spectator marks reach spectators only, `InMapDrawModel.cpp:53,69` @ `ddb8fcce4d`) all cut a whole-map viewer's line to the living team.
- **11: generated at export, not a, b or c.** Exports pack scripts as binary tokens without their source (Godot's default `script_export_mode`, which no preset sets), so a runtime source hash cannot work there. One function hashes the sorted simulation scripts with `\r` removed plus `Engine.get_version_info()`; source runs call it live, `export_build.sh` writes its value into the pack as it writes `build_commit.txt`, and exports read that file. An export without the file sends no fingerprint and shows question 13's line.
- **15: the guest's web line asks both players to reload,** since the guest cannot tell whose copy is stale: "Your copies of Wargrid don't match. Both of you reload Wargrid, then rejoin." The relay telling the host waits for G8.
- **16 a, for another reason:** GDScript ints wrap, so FNV-64 would work; SHA-256 is built in, about 3x cheaper per tick in a headless 4.8 run, and already used (`match_settings.gd:25`).

## Before the build: owner answers

Recorded 2026-12-13 (design answers, the P9 row):

- **Q9:** "destroyed at once and the defeat latched, as in Zero Hour".
- **Q8:** "the whole map, as an observer".
- **Q10:** "everyone gets the text line 'P2 has been defeated' with an existing UI sound … no new announcer line". The loser's result panel says "Your team lost its last base building" under Defeat in team matches, and "You lost your last base building" in a 1v1.
- **G7 digest:** "every input executed in the 30 ticks before the hash tick, folded per tick with tick and player and reset at each hash tick; a computed 0 maps to 1".
- **G7 fingerprint:** "one SHA-256 identity over the simulation's rules and its unit, building and weapon tables; the selected map keeps its existing SHA-256 check … Public protocol-4 builds still refuse a missing or 0 fingerprint, with a test for a client whose fingerprint fails to compute".
- **Mismatch line, per device:**
  - web: "Your copies of Wargrid don't match. Reload Wargrid, then rejoin.";
  - desktop: "Your copies of Wargrid don't match. Install the same release as your friends, then rejoin.";
  - a different selected map keeps "Your copy of Ashfall differs from the host's".
- **Agent readings, reversible:**
  - the digest folds "every order handed to the simulation in a completed step, rejected ones too, in `take` order";
  - G7 also compares the final tick, the winner and the last partial window when a match ends.
- **The rider (user, 2026-11-27):** the P9 row puts named hash lanes and a hostile-frame table with a Go fuzz target into the same protocol bump.

Zero Hour, quoted at `0a05454` (`GeneralsMD/Code/GameEngine/Source/…`):

- **`GameLogic/ScriptEngine/VictoryConditions.cpp`:**
  - `:192` `m_isDefeated[i] = true;`
  - `:195` `ThePartitionManager->revealMapForPlayerPermanently( p->getPlayerIndex() );`
  - `:198` `TheInGameUI->message("GUI:PlayerHasBeenDefeated", p->getPlayerDisplayName().str() );`
  - `:200-201` `static AudioEventRTS leftGameSound("GUIMessageReceived");` / `TheAudio->addAudioEvent(&leftGameSound);`
  - `:219-220` `// destroy any remaining units (infantry if its a short game, for example)` / `p->killPlayer();`
  - `:236` `TheRadar->forceOn(TRUE);`
  - `:237` `SetInGameChatType( INGAME_CHAT_EVERYONE ); // can't chat to allies after death.  Only to other observers.`
- **`Common/RTS/Player.cpp`:**
  - `:2063` `team->evacuateTeam(); // force containers on team to dump contents`
  - `:2075` `team->killTeam();`
  - `:2102` `m_money.withdraw(m_money.countMoney()); // force $$$ to 0 on death`
- **`Common/RTS/Team.cpp`:**
  - `:1711-1726` `hasAnyBuildings(kindOf)` skips only dead or destroyed members, so a structure under construction counts.
  - `:2442` `evacuateTeam();`
  - `:2466-2469` tech buildings go to the neutral player, everything else gets `obj->kill();`. Wargrid has no tech buildings.
- **`GameLogic/Object/Object.cpp`:** `:1954` `void Object::kill(…)` sets `:1961` `damageInfo.in.m_sourceID = INVALID_ID;`. A lost object is counted only inside `:2914` `Object::scoreTheKill`, at `:2936` `victimController->getScoreKeeper()->addObjectLost(victim);`.
- **`GameLogic/Object/Body/ActiveBody.cpp`:** `:668-671` `if( damager ) { damager->scoreTheKill( obj ); }`. A sourceless kill is therefore not counted as lost (owner question 2).
- **`GameLogic/Object/Weapon.cpp`:** `:1104` `Object *projectile = TheThingFactory->newObject( getProjectileTemplate(), owningPlayer->getDefaultTeam() );`

## Decided for you (reversible on the owner's word)

- **Where the latch lives:** `match.defeated`, a list of player ids in latch order (ascending id within a tick).
  - The key appears only once someone is defeated, as `crates` does.
  - Digests of matches without a defeat keep their bytes.
- **Kill order:** passengers, then other units, then buildings, each in ascending id order, through `remove_object`.
  - The loop skips an id that a cascade already removed.
  - Credits then go to 0, after the refunds that `_remove_building` pays (`simulation.gd:1320-1323`), as `Player.cpp:2102` follows `killTeam`.
  - Zero Hour evacuates first (`Player.cpp:2063`, `Team.cpp:2442`). That changes nothing here, since a Wargrid container holds only its owner's units (`containers.gd:33` refuses `host.owner != command.player`).
  - Each object gets a `death` event, so the usual death sounds play.
- **The whole-map view is presentation only.**
  - The team's fog in the simulation does not change, so teammates and bots see as before.
  - Zero Hour reveals per player (`:195`); Wargrid's fog is per team.
- **The defeat line:**
  - it is read from `match.defeated` between refreshes in `match_screen.gd`, so a catch-up drain shows each defeat once;
  - it is shown after the director's `take_alert` (`match_screen.gd:781-782`), so a "Structure lost" (priority 8, `announcer.gd:6`) from the same refresh cannot replace it (`hud.gd:448` yields on equal priority).
- **Digest bytes:** `Lockstep.record` (`lockstep.gd:152-164`) folds the tick number and the `Wire.encode` bytes of each command.
  - Every client holds the same decoded command, since the sender also decodes its own frame (`lockstep.gd:199-205`).
  - The fold resets after `finish_tick` sends it at a hash tick (`:185-193`).
  - A tick's commands therefore belong to the next hash tick: `online_driver.gd:220-222` records tick T, then finishes T+1.
- **Lanes:** a new `StateHash.lane(section) -> String` gives 8 hex, `"%08x" % (section.hash() & MASK)`. That is the first half of `StateHash.digest` (`state_hash.gd:10-14`).
  - The four lanes are `units` (entities), `buildings`, `players` (players and last sequences) and `world` (the rest of the snapshot).
  - The client's end reason and desync report name the lanes that differ. The relay logs them in its `DESYNC` line.
  - `hash_rows()` keeps its format (`lockstep.gd:268-271`), because `run_netplay.sh`'s hash files and `playtest_session.py` parse it.
- **Final check:** `over` gains `final: {tick, value, cmds}`.
  - `value` is the record's end digest (`sim_pump.gd:297-304`). It covers the winner and the end tick, since the snapshot's `match` row holds both (`simulation.gd:183`).
  - The relay compares the finals of the seats that sent one and logs `DESYNC … final`. The player sees nothing new.
- **Fingerprint shape:**
  - 64 lowercase hex, sent in every protocol 4 hello, create and join (owner question 12);
  - missing, malformed or all zeros gets "invalid message"; a different value gets "fingerprint mismatch", after build and protocol;
  - a protocol 2 or 3 hello is left as it is, and a fingerprint in it is ignored;
  - the welcome carries no echo, because the experimental relay is redeployed with the check before the friends' match.
- **"Hostile-frame table"** means the `protocol/vectors/invalid_*.json` files. The client's `test_wire.gd` and the relay's `TestVectors` both refuse every one of them.

## Tasks

| Task | Waits for |
|---|---|
| 1 Defeat latched, leftovers destroyed (Q9) | owner questions 1-3 |
| 2 Whole map for a defeated player (Q8) | task 1; questions 4, 9 |
| 3 Defeat line and reason line (Q10) | task 1; questions 5-8, 10, 19; War Room `p9-tobot-pair-look` step `name` |
| 4 Command digest, lanes and the final check (G7) **[relay, protocol]** | questions 16-18 |
| 5 Fingerprint and the mismatch line (G7) **[relay, protocol]** | task 4 (same envelope, vectors and conformance files); questions 11-15 |

No task adds a simulation command, so the same-tick command tests (AGENTS.md "Verification") do not apply. Task 1 gets same-tick cases for the latch anyway.

**Relay deploy is owner-gated.**
- Tasks 4 and 5 change `relay/` and `protocol/`.
- The experimental relay `wargrid-relay-p9` gets them only when the owner names the app and the operation, and not before the solo check (night rule R7).
- Once redeployed, it refuses the solo-check builds, which send no fingerprint. So the relay and the new test builds go out together.
- New clients still play on today's `wargrid-relay-p9`, because it ignores unknown hello, hash and `over` fields (`relay/envelope.go:120-141`). There the checks simply do not run.

### 1. Defeat latched, leftovers destroyed (Q9)

- **`simulation.gd` `_evaluate_match` (`:209-216`):**
  - Before the team count, every match player not in `match.defeated` whose `_survives` is false (`:204-207`) is latched and destroyed by a new `_defeat(player)`, as listed in Decided for you.
  - That player's travelling projectiles go too, without impact (question 1 a). Point defence removes rows the same way (`point_defence.gd:27-28`).
  - The team count then reads "not latched".
  - It also runs on the tick that ends the match, as Zero Hour's loop (`:187-222`) does for every elimination.
- **`survivors()` (`:221-230`) and `alive` in `_player_snapshots` (`:1222`) read the latch.** `_survives` stays the building test. A latched player's buildings open no rebuild holes, since `RebuildHoles.building_removed` already asks `_survives` (`rebuild_holes.gd:23`).
- **Kill counting (question 2 a):** the defeat kill does not call `_count_death`. "Units lost" and the winner's "Enemy units lost" count only what was fought.
- **Tests,** in `game/tests/test_factions.gd`, through the simulation interface. Each is red until `_defeat` and the latch land.
  - `test_defeat_latches_and_destroys_leftovers` (`_team_world`, `:62-69`): seat 1 loses its barracks. After the step:
    - `match.defeated == [1]`;
    - seat 1 owns nothing and its credits are 0;
    - the step's `combat_events` hold one `death` per killed object;
    - `match_stats()` shows seat 1's losses unchanged (question 2 a).
  - `test_team_seat_defeat_is_final` replaces `test_team_seat_rebuilds_and_returns` (`:71-78`). After the defeat, `EconomyFixture.add_completed` gives seat 1 a barracks, and `survivors()` stays `[2, 3]`. Red on a revert of the latch alone.
  - `test_defeat_kills_passengers_first`: a loaded transport whose passenger has the higher id. The passenger dies first, nothing is released, and the event order is passenger then transport. Red with a plain ascending-id kill, which would remove the transport first and let `_release` (`containers.gd:176`) free the passenger.
  - `test_defeat_removes_projectiles_in_flight`: a `Projectiles.add` row of the defeated seat is gone after the step, with no `impact` event.
  - Same tick:
    - `test_two_defeats_in_one_tick` gives `match.defeated == [1, 3]`;
    - `test_site_placed_on_the_last_buildings_tick_keeps_the_seat`: the `build` lands in `_apply_orders` (`simulation.gd:481-487`) before `_evaluate_match` (`:762`), so the seat is not latched.
  - `test_last_defeat_ends_and_kills` (1v1): the loser's units die on the end tick, and `match.status == "won"`.
  - `test_converted_ally_bot_keeps_the_team_alive`: humans 1 and 3 and an ally bot 2 on team 1 (tonight's task 8 contract, `match_settings.gd` `player_teams`).
    - Humans 1 and 3 are latched while bot 2 holds a building, and the match goes on.
    - When bot 2 is latched, team 2 wins.
  - `test_no_defeated_key_without_a_defeat`. Red if the key is written empty.
  - Stays green: `test_team_seat_with_only_a_site_stays_alive` (`:80-90`). An unfinished site counts, as in Zero Hour (`Team.cpp:1711-1726`).
- **Pins the latch may move, all with the reason "defeat latch"** ([milestone prompt](../../milestone-prompt.md):59, "a pinned outcome changes … record old and new values and ask for sign-off"):
  - `TEAM_PIN` (`tools/run_netplay.sh:241`);
  - in `game/tests/test_team_match.gd`: `FINAL_DIGEST` and `TEAM_CORE_SERIES` (`:15`, `:17`, checked `:87-88`), and `DUO_TERMINAL_TICK`, `DUO_WINNER` and `DUO_CORE_SERIES` (`:19-21`, checked `:139-140`);
  - `S1_CORE_SERIES` (`game/tests/test_skirmish_match.gd:13`). Its series folds `core_check` over `range(TERMINAL_TICK + 1)` (`:21`), so it moves for sure once the loser's units die on the end tick.

  **Stop:** the builder records each old and new value in the task report.
  - A moved series or digest is re-pinned under owner question 3.
  - A moved winner or terminal tick goes to the owner before any re-pin.

  The `--defeat` hook already removes everything a seat owns (`headless_client.gd:419-433`), so `team-guest-defeated` and `team-defeated-host-leaves` keep their lines.
- **Defeat-tick cost.** Each removed building rebuilds the navigation union (`simulation.gd:1331`, `construction.gd:213-214`), so a base of about 30 buildings costs 30 unions in one tick.
  - Check: a headless timing of `step()` on that tick, beside the median step, reported against the ledger's step budget with its assumed slowdown ([performance ledger](../../reference/performance.md)).
  - Only if it is over, the rebuilds are batched into one union after the kill.
- **Docs,** each with its `Checked against` footer:
  - [sim interface](../../reference/sim-interface.md): `survivors()`, `snapshot().match.defeated`;
  - [guide 03](../../guide/03-entities.md) and [guide 08](../../guide/08-combat.md), where they describe `counts_for_victory`;
  - [guide 09](../../guide/09-ai.md):188 ("When you are out");
  - [guide 11](../../guide/11-multiplayer.md):249 (`survivors()` "lists the seats that still have one").

### 2. Whole map for a defeated player (Q8)

- **View switch.** In `match_screen.gd`, once the local seat is in `match.defeated`, the screen calls `driver.set_view_team(0)` once per match.
  - `0` is the unfiltered view (`sim_pump.gd:97`; [sim interface](../../reference/sim-interface.md) "Fog").
  - `OnlineDriver` gains `set_view_team` and `view_team`, as `OfflineDriver` has them (`offline_driver.gd:149-153`). The online driver sets the team view only at creation (`online_driver.gd:103`).
  - The minimap already lifts its radar reason for an out seat (`minimap.gd:279-280`, Zero Hour's `forceOn`) and hides its fog when the view has none (`:249-251`).
- **No pings once defeated** (question 4 a). Today a defeated guest can still ping (`online_driver.gd:302-303`); the ping key and the minimap ping do nothing for a seat in `match.defeated`. Test `test_defeated_player_cannot_ping`: red until the guard.
- **Out lines (question 9; Opus builder):**
  - the lines mention that the whole map is shown;
  - a variant covers every human of the team being out while the ally bot fights on. "Your teammates play on" and "it runs the bots for your teammates" (`online_driver.gd:520-526`) are wrong there.
- **Tests,** written with the task:
  - `test_defeated_player_sees_the_whole_map`, in `game/tests/test_ally_bots.gd` beside `test_out_line_while_an_ally_plays_on` (`:134-143`). After the defeat helper (renamed `_defeat_seats`, today `_defeat` `:52-55`):
    - `driver.view_team() == 0`;
    - the published view has no `fog` key;
    - an enemy unit outside the team's sight is in the view.
    Red until the switch.
  - `test_ally_view_keeps_its_fog`: the ally bot's `bot_state(2)` still carries the team's `fog`. Red if the reveal is put into the simulation.
  - `test_rematch_after_defeat_keeps_fog`: after Play again (`match_screen.gd` `_restart`, `:993`), the view is the team's again. Red if the switch-once guard is not reset per match.
  - `trio-bot-swap` with both humans defeated while bot 2 plays on: the out line is the ally-bot variant (question 9).
- **Docs:** [guide 05](../../guide/05-presentation.md), the fog view, with its footer.

### 3. Defeat line and reason line (Q10; Opus builder)

- **Defeat line,** in `match_screen.gd`, in the fresh branch after `take_alert` (`:779-782`):
  - Each player new in `match.defeated` gets "<name> has been defeated".
  - The name is `_row_name` (`:889-892`) without the faction tag, so "P2" or "Bot 2". That keeps "Lobby Bot N stays Bot N in the match" (`result_panel.gd:302`).
  - A defeat arriving while that line still holds (4 s, `hud.gd:498`) joins it (question 8): "P2 and Bot 2 have been defeated", or "P2, Bot 1 and Bot 2 have been defeated".
  - The local seat's own line is question 6. The converted ally bot's side is question 7. Its number follows War Room round `p9-tobot-pair-look` step `name`: the build names it Bot 1, the round's recommendation is Bot 4, and nobody has picked. Tests read the name through `_row_name`, not a literal.
- **Sound (question 5 d):**
  - a new cue in `sound_cues.gd`, reusing `ping` (`sfx/ping.wav`, today the announcer's tone, `announcer.gd:15`) at the owner's pitch, as `disabled` reuses the click at pitch 1.5 (`:38`);
  - it is queued through the director as `rejected` queues its beep (`sound_director.gd:64-66`);
  - no tone on the match's end tick, where the card and the voice already speak;
  - the owner picks the pitch by ear in War Room round `p9-defeat-tone` before this task is built;
  - the cue row carries `gain_db: -3.0`, so on the Effects bus it plays at the ping's loudness (the ping plays on Voice at -3 dB, `sound_player.gd:13-35`).
- **Reason line:**
  - `ResultPanel` gains a line under the heading, set only when the heading is Defeat from a `won` match (`result_panel.gd:292-296`);
  - its look is question 19;
  - it reads "Your team lost its last base building" when you have a teammate or an ally bot (the table's grouping rule, `match_screen.gd:869-875`), the converted ally bot included, and "You lost your last base building" otherwise (question 10);
  - there is no line under Victory, Draw or a leave heading.
- **Tests,** written with the task, in `game/tests/test_ally_bots.gd` (TWO_V_TWO, `:15`: player 2 is the ally Bot 1 (China), and players 3 and 4 are the enemy Bot 2 (FRC) and Bot 3 (USA), per AY10 `:126`):
  - `test_enemy_bot_defeat_line_and_sound`: player 3's defeat shows "Bot 2 has been defeated" once, with one request for the new cue. A second refresh repeats neither. Red until the line lands.
  - `test_defeat_line_once_across_a_catch_up`: a drain over several ticks still shows the line once.
  - `test_defeats_join_while_the_line_holds` (30 ticks apart) and `test_defeat_line_beside_an_own_building_loss` (same refresh). Both lines read as question 8 sets.
  - `test_no_defeat_tone_on_the_end_tick`: the end tick's sound requests hold no defeat cue.
  - `test_team_defeat_reason_line` (2v2), `test_one_v_one_defeat_reason_line`, and the converted-bot room's line (team): the text under Defeat, and none under Victory.
  - A layout check beside `test_alert_line_layout` (`test_camera_keys.gd:425`) and `test_2v2_end_texts_layout` (`test_online_scene.gd:3139`): the three-name line and the reason line fit at the HUD sizes.
- **Docs:** [guide 05](../../guide/05-presentation.md) (feed and result card) with its footer. The player-experience reviewer reads the texts and the sound once over the whole branch, after the owner's match.

### 4. Command digest, lanes and the final check (G7) [relay, protocol]

- **`lockstep.gd`:**
  - `record` folds the digest, hashed as question 16 sets. SHA-256 would use Godot's streaming `HashingContext`, which is new in the code.
  - `finish_tick`, at a hash tick, puts `cmds` (16 hex) and `lanes` into the hash entry, then resets the fold. A computed `0000000000000000` maps to `0000000000000001`.
  - `_verify_hashes` (`:334-345`): when `value` differs, the end reason gains the class and the differing lanes. The class is "input" when `cmds` differs, else "state". This is Klotho's rule (`KlothoNetworkService.cs:1934-1937`: `bool matched = local.state == remote.state; if (!matched) { string cls = local.cmd != remote.cmd ? "InputDivergence" : "StateDivergence";`), question 17 a.
  - `desync_report` (`:292-295`) gains `divergence: {class, lanes}`.
- **`wire.gd` `_tick_extras` (`:90-102`)** validates `cmds` (16 hex) and `lanes` (exactly the four names, 8 hex each) when present. `over` may carry `final` with an int `tick` and a 16-hex `value` and `cmds`.
- **Senders:** `online_driver.gd` `_finish` (`:447-456`) and `headless_client.gd` `_rematch_step` (`:372-378`) send `over` with `final`.
- **Relay:**
  - `relay/envelope.go` `parseHash` (`:74-88`) also validates and keeps `cmds` and `lanes`. Their absence stays valid, so protocols 2 and 3 keep their bytes.
  - The `over` case (`:140-141`) parses an optional `final`.
  - `relay/room.go` `recordHash` (`:466-486`) logs `class=` and `lanes=` with `DESYNC`.
  - `onOver` (`:528-540`) compares each `final` with the first one received and logs `DESYNC … final`.
- **Tests,** written with the task:
  - in `game/tests/test_lockstep.gd`:
    - `test_digest_classifies_an_input_divergence`: a command that differs at tick 17 and changes credits gives class "input" at hash tick 30. Red if `cmds` covers only tick 30's commands, as in A2.
    - `test_digest_sent_with_the_hash`: the sent frame's `cmds` differs at tick 30 for that command, checked apart from the class.
    - `test_digest_window_edge`: a command recorded for tick 30 changes the `cmds` of hash tick 60, not 30.
    - `test_digest_resets_at_the_hash_tick`: equal windows after an earlier difference give equal `cmds`.
    - `test_digest_never_sends_zero`: with the fold forced to 0, the wire carries `…01`.
    - `test_digest_folds_rejected_orders`: a refused order changes `cmds`.
    - `test_digest_of_a_fixed_window_is_pinned`: a fixed command list gives a pinned `cmds`, the same on CI's Linux and Windows and on the macOS trace compare.
    - `test_state_divergence_names_its_lanes`: a credits perturbation gives class "state" and lane `players`.
  - in `protocol/vectors/`:
    - valid: `tick_hash_lanes.json`, `over_final.json`;
    - invalid: `cmds` not hex or of the wrong length, a missing or extra lane, a lane of the wrong length, `final` without `value`.
    `test_wire.gd`'s file count moves with them. The relay's `TestVectors` (`envelope_test.go:26-30`) needs a nil envelope for each invalid tick or `over` vector, which the new parse gives.
  - in `relay/hash_test.go`:
    - `TestDesyncLogNamesClassAndLanes`;
    - `TestFinalMismatchLogsDesync`, where equal finals log nothing;
    - `TestLegacyHashBytesUnchanged`.
  - in `protocol/conformance`: a tick with a malformed `cmds` closes the sender with "invalid message", like a malformed `value` today.
  - `trio-perturb` stays `ended_desync`, and its report reads class "state".
- **Docs:** [guide 10](../../guide/10-determinism-and-replays.md) (digest, lanes, class) and [guide 11](../../guide/11-multiplayer.md) (the `tick.hash` and `over` rows), each with its footer.

### 5. Fingerprint and the mismatch line (G7) [relay, protocol; launcher on Opus]

- **New `game/scripts/net/fingerprint.gd`:**
  - the rules part (question 11, generated at export): the SHA-256 of every `game/scripts/simulation/**/*.gd` in sorted path order, with `\r` removed, plus `Engine.get_version_info()`; computed live in source runs, written by `tools/export_build.sh` into a packed file beside `build_commit.txt` (same `include_filter`, same cleanup trap) and read from that file in exports;
  - `definitions/` holds the unit, building and weapon tables as constants (`Usa.KINDS`, `China.KINDS`, `Frc.KINDS`, `Factions.FACTIONS`, `Shared.WEAPONS`), so one value covers rules and tables;
  - `static func value() -> String` returns it.
- **Both hellos send it:** `Launcher._send_hello` (`launcher.gd:1457-1467`) and `headless_client.gd` `_hello` (`:104-109`). An empty value means the client sends no hello and shows the line of question 13.
- **`launcher.gd` `_relay_reason` (`:1695-1708`):** "fingerprint mismatch" gives the web or the desktop line by `web` (`:196`). Under question 14 b, so does "build mismatch" (`:1703`).
  - The relay checks the build first (`room.go:251-256`), so without b the new lines would almost never show.
  - The old line prints a test build's version and commit (`launcher.gd:121`, `playtest_settings.gd:21-27`).
  - The map line (`match_settings.gd:74-75`) stays.
- **Relay, protocol 4:**
  - `relay/envelope.go` records `fingerprint` on a hello without refusing at parse, as `capacity` is recorded (`:124-131`).
  - The registry (`room.go:671-677`) refuses a missing, malformed or all-zero one with "invalid message".
  - `create` (`:712-723`) stores it.
  - `room.join` (`:246-261`) answers "fingerprint mismatch" after build and protocol.
  - Hello builders that gain the field: `relay/lobby_test.go`, `relay/envelope_test.go`, `protocol/conformance/client.go` and `protocol/conformance/lobby.go`.
- **Tests,** written with the task:
  - in `relay/lobby_test.go`:
    - `TestFingerprintMismatchRefusesTheJoin`;
    - `TestBuildMismatchBeatsFingerprint`;
    - `TestProtocol4HelloNeedsAFingerprint` (missing, malformed, all zeros; create and join);
    - the room stays open for another guest after a refusal.
  - in `protocol/conformance/lobby.go` `lobbyCases()`: the same, black-box, plus "protocol mismatch" for an unsupported protocol with a malformed fingerprint. Valid `hello_fingerprint.json` and `hello_join_fingerprint.json` go in; the refusals stay registry tests, as for `capacity`.
  - `test_rules_hash_covers_the_tables` (`game/tests/test_wire.gd`): the hashed list includes `definitions/usa.gd` and `definitions/shared.gd`, and a changed source line changes the value; `test_export_packs_the_fingerprint`: an `export_build.sh` pack holds a 64-hex fingerprint file.
  - in `game/tests/test_online_scene.gd`, beside `test_old_relay_mismatch_is_shown` (`:1118`):
    - `test_mismatch_line_per_device` (web and desktop, fingerprint and build);
    - `test_no_fingerprint_sends_no_hello`.
    The serialized host and join hellos carry `fingerprint`, as `test_team_hello_carries_bots` pins `capacity` (`test_launcher.gd:1650`).
  - `relay/envelope_fuzz_test.go` `FuzzParseEnvelope`, seeded from every `protocol/vectors/*.json`: no panic, and a non-nil envelope has a client type. `go test` runs the seeds; `go test -fuzz` is a manual run.
- **Docs:** [guide 11](../../guide/11-multiplayer.md) (hello, errors, admission order) with its footer.

## Verify (each task, then the whole branch)

The night's two-part form, so each part fits one 600 s call. Both parts are the slice plan's Verify block, with `trio-bot-swap` and `map-mismatch` added to the netplay loop. Relay part:

```sh
mkdir -p build; fail=0
(cd relay && go test -race ./... > ../build/p9-relay.log 2>&1) || { echo "relay failed"; fail=1; }
(cd relay && golangci-lint run > ../build/p9-lint.log 2>&1) || { echo "lint failed"; fail=1; }
sh tools/run_conformance.sh > build/p9-conformance.log 2>&1 && grep -q '^CONFORMANCE PASSED [1-9]' build/p9-conformance.log || { echo "conformance failed"; fail=1; }
for s in match kill left-mid trio-bots trio-perturb trio-bot-swap trio-play-on trio-left-first trio-result lobby lobby-left lobby-pick lobby-host-leaves team team-guest-defeated team-guest-quits team-host-leaves team-defeated-host-leaves rematch version map-mismatch; do
  sh tools/run_netplay.sh "$s" > "build/p9-netplay-$s.log" 2>&1 && grep -q "^NETPLAY PASSED $s " "build/p9-netplay-$s.log" || { echo "$s failed"; fail=1; }
done
echo "fail=$fail"; [ "$fail" -eq 0 ]
```

Game part:

```sh
mkdir -p build; fail=0
WARGRID_TEST_ONLY=test_launcher sh tools/run_tests.sh > build/p9-launcher.log 2>&1 && grep -Eq '^TESTS PASSED [1-9]' build/p9-launcher.log || { echo "launcher failed"; fail=1; }
sh tools/run_tests.sh > build/p9-suite.log 2>&1 && grep -Eq '^TESTS PASSED [1-9]' build/p9-suite.log || { echo "suite failed"; fail=1; }
sh tools/run_checks.sh > build/p9-checks.log 2>&1 && grep -q '^CHECKS PASSED 5' build/p9-checks.log || { echo "checks failed"; fail=1; }
echo "fail=$fail"; [ "$fail" -eq 0 ]
```

Expected red until its task lands: the tests named in that task, and task 1's listed pins until the owner signs off. Any other failure is a regression.

- Tasks 1-3 run both parts, since the latch changes the end state of every match that ends by a defeat.
- Tasks 4 and 5 run both parts after each relay change.
- Hardening is the slice plan's "Harden once, at the end", over the whole branch, with a rendered benchmark row and the Steam Deck rerun, because tasks 2 and 3 change what is drawn.

## Not in this plan

- Per-section ring sub-hashes (question 18).
- F56's decode ranges for `start.delay` and welcome or start seats. That is its own row: "decode checks before M9 hosting".
- A host-side notice for a guest refused on a mismatch beyond question 15 b. A relay message waits for G8.
- G8 eviction, G9 teammate strip, G5 measurements, G3 exit gate.
- The production relay deploy (at P9's merge release) and the redeploy of `wargrid-relay-p9` (owner-gated, after the solo check).

## Owner questions

Each gives the reference first, then the options and a recommendation.

1. **A defeated player's shots in flight.** Reference: a Zero Hour projectile is a member of its owner's team (`Weapon.cpp:1104`), and `killTeam` kills every member (`Team.cpp:2466-2469`). Whether a killed missile still bursts is not traced.
   - a) removed, no impact;
   - b) they land and hurt.

   **Recommend a**, so "destroyed at once" holds for everything the player owns.
2. **Do the destroyed leftovers count as lost?** Reference: Zero Hour's `kill` has no source (`Object.cpp:1961`), and a loss is counted only for a kill with a damager (`ActiveBody.cpp:668-671`, `Object.cpp:2936`).
   - a) not counted, Zero Hour's way;
   - b) counted in "Units lost" and "Buildings lost", which also raises the winner's "Enemy units lost" (`match_screen.gd:901-905`).

   **Recommend a.**
3. **Re-pins from the latch.** Task 1 records old and new values for each pin it lists.
   - a) re-pin moved series and digests on the record, and bring a moved winner or terminal tick back to you one by one;
   - b) every moved pin comes back to you.

   **Recommend a.** The kill on the end tick moves `S1_CORE_SERIES` for sure, and the outcome pins move only if a defeat changes who wins.
4. **Can a defeated player still ping?** Reference: Zero Hour after the local defeat, `// can't chat to allies after death.  Only to other observers.` (`VictoryConditions.cpp:237`). Wargrid has no chat; pings are its team channel.
   - a) no pings once defeated;
   - b) pings stay, as today (`online_driver.gd:302-303`).

   **Recommend b.** Online a team only plays against bots (`match_settings.gd:41-46`), so a ping from the whole-map view wrongs no human. Revisit with P11's humans on both sides.
5. **The sound with the defeat line.** Reference: Zero Hour plays `GUIMessageReceived`, its chat-message chime (`:200`). Every existing Wargrid sound already means something else: the teammate ping tone (`announcer.gd:15`), the error beep ("you did wrong"), and the click (barely heard).
   - a) the ping tone;
   - b) the click;
   - c) the error beep;
   - d) the ping tone at another pitch, as `disabled` reuses the click at 1.5 (`sound_cues.gd:38`).

   **Recommend d.** You pick the pitch by ear in a War Room listening step before task 3 is built. The pitch is your number.
6. **Your own defeat on your own screen.** Reference: Zero Hour shows everyone the same message, the defeated player included (`:198` runs on every machine).
   - a) "P1 has been defeated", as everyone else reads it;
   - b) "You have been defeated".

   **Recommend b.**
7. **Whose side a defeated bot is on.** Reference: Zero Hour names the player only (`:198`). In a converted-bot room "Bot 4 has been defeated" does not say it was your ally.
   - a) the name only, as decided;
   - b) the name drawn in its owner colour;
   - c) "Your ally Bot 4 has been defeated".

   **Recommend b.**
8. **Defeats close together.** Reference: Zero Hour sends one message per player (`:198`, inside the loop at `:187`) and stacks them. Wargrid's feed shows one line for 4 s (`hud.gd:498`).
   - a) join a new defeat into the visible line: "P2 and Bot 2 have been defeated", and with three, "P2, Bot 1 and Bot 2 have been defeated";
   - b) one line each, the later replacing the earlier.

   **Recommend a.** Either way, no tone on the match's end tick.
9. **Out lines for a defeated player** (your words). Today's lines say "Your teammates play on" or "it runs the bots for your teammates" (`online_driver.gd:524-526`).
   - A variant is needed when every human of the team is out and only the ally bot plays on. Proposed: "You are out. Your ally bot plays on: watch, or leave from the menu (Esc)."
   - Mentioning the whole map. Proposed: "… watch the whole map, or leave …".

   **Recommend** both, in your wording.
10. **The reason line when you are alone on your team against several bots.** Reference: the rider's "You lost your last base building", under Defeat; the answer gives the singular for "a 1v1".
    - a) the singular whenever you are alone on your team (1v1, 1v2, 1v3);
    - b) the singular in a 1v1 only, and no reason line otherwise.

    **Recommend a.**
11. **What "the simulation's rules" means in the fingerprint.** Reference: A1 (private sweep) is "an own FNV over sorted definition tables + map data + a `SIM_RULES_REVISION` constant"; the answer says "the simulation's rules" without saying what they are.
    - a) a committed SHA-256 of the simulation scripts, tables included, recomputed by a test;
    - b) A1's hand-bumped `SIM_RULES_REVISION` plus the tables;
    - c) a manifest generated at export (the research branch).

    **Recommend a.** A hand-bumped number gets forgotten. The costs: every simulation edit updates one constant, and two simulation branches always conflict on it at merge, which is resolved by rerunning the test.
12. **Which builds check the fingerprint.** Reference: the answer says "Public protocol-4 builds".
    - a) every protocol 4 build, test builds included;
    - b) public builds only, with test builds kept apart by their `-dev+<sha>` build string.

    **Recommend a**: one path, and the tests and the friends' match run it.
13. **The line when a client cannot compute its fingerprint** (your words). This path is an agent reading: the answer asks only for a test.
    - a) the device mismatch line;
    - b) its own line. Proposed: "Wargrid could not check its game files. Reload Wargrid." on the web, "… Reinstall Wargrid." on desktop.

    **Recommend b**: no friend is involved.
14. **The build-mismatch line.** Reference: the decided "plain version-mismatch message" (user, 2026-11-21), built as "Your game is v%s; your friend’s is different. Both of you need the same version." (`launcher.gd:121`).
    - a) the per-device lines for a fingerprint mismatch only;
    - b) for a build mismatch too.

    **Recommend b.** The relay checks the build first (`room.go:251-256`), so under a the new lines would almost never show. The old line also prints a version and commit on test builds (`playtest_settings.gd:21-27`).
15. **The host is never told why a guest was refused.**
    - a) as today, nothing;
    - b) the guest's web line also asks the host to reload;
    - c) the relay tells the host, a protocol change.

    **Recommend b now and c with G8.**
16. **The digest's hash.** Reference: A2 is "an FNV over that tick's executed, canonically ordered commands" (Klotho `ComputeCommandDigest`).
    - a) SHA-256 cut to 16 hex, built in;
    - b) FNV as A2.

    **Recommend a.** GDScript has no unsigned 64-bit multiply, so an FNV-64 needs wraparound pins on every platform.
17. **When the digest is compared.** Reference: Klotho compares command digests only inside a state mismatch, as "diagnostic logging only" (`KlothoNetworkService.cs:1928-1937`). The owner's research branch proposes "even when state agrees".
    - a) Klotho's way;
    - b) also compare when the states agree, and log;
    - c) b, and end the match.

    **Recommend a.**
18. **Per-section ring sub-hashes.** Reference: the rider's "named hash lanes with per-section sub-hashes" (user, 2026-11-27), and A3's "per-section partial hashes … in each of the 64 ring rows".
    - a) wire lanes only;
    - b) ring sub-hashes too.

    **Recommend a.** The desync report carries the hash-tick snapshot, which `desync_diff.py` compares section by section.
19. **Looks nobody picked** (your numbers).
    - Reason line: as the heading's subtitle in the status style (16 px, `#d4d4d4`, `result_panel.gd:66-68`), or in the Match length style. **Recommend** the status style.
    - Defeat line colour: the feed's `text` colour, or `warn` (`hud.gd:452`). **Recommend** `text`, with the ally's case under question 7.
    - New lines use straight apostrophes as the answers write them ("don't"), while `launcher.gd:121` uses a curly one. **Recommend** straight in every new line.
20. **A line when a defeated player leaves?** Reference: the M9 question asks about a defeat "or drops" ([M9 drops](../../questions/next-m9-drops.md):59); the answer covers defeats only. Today a defeated seat's leave is silent, and any other drop ends the match.
    - a) no line;
    - b) "P2 left".

    **Recommend a.**
