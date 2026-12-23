# Design answers, 2026-11-08 (user wizard)

The user answered these one by one on 2026-11-08 after research agents looked up the Zero Hour behaviour for each (sources: ZH source @ 0a05454 and the retail `INIZH.big`, cited per line; the research files stayed outside the repo in `~/projects/wargrid-overnight-work/questions/`). They are user decisions and inputs for the named milestones' planning, not designs: each milestone still gets its own design and plan. "Zero Hour default" means the user picked Zero Hour's behaviour.

This file is in the order its sections were added, roughly by date of the answer, not by topic; new answers are appended at the end as a new `##` section and added to this index under their topic. The links below are the same anchors other documents use. "Superseded" marks a later decision in this file or a note inside the section that replaces part of it; read the note before quoting the old line.

**Scope, process and packages**

- [Overnight run](#overnight-run), undated
- [Friend's playtest](#friends-playtest-reported-by-the-user-2026-11-08), 2026-11-08
- [Main branch audit](#main-branch-audit-user-2026-11-11-night), 2026-11-11
- [Planning overhaul: packages and playtest tooling](#planning-overhaul-packages-and-playtest-tooling-user-2026-11-11-night), 2026-11-11, partly superseded
- [Package review](#package-review-user-2026-11-13), 2026-11-13
- [Package review, second pass](#package-review-second-pass-user-2026-11-13-night), 2026-11-13
- [P3 timed playtest](#p3-timed-playtest-user-2026-11-17), 2026-11-17
- [Fun-first reorder](#fun-first-reorder-user-2026-11-20), 2026-11-20
- [Director's newcomer proposals](#directors-newcomer-proposals-user-2026-11-20), 2026-11-20
- [Fun-first prep](#fun-first-prep-user-2026-11-21), 2026-11-21, partly superseded
- [Licensing direction](#licensing-direction-user-2026-11-30), 2026-11-30
- [Day run 2026-12-05](#day-run-2026-12-05-user-2026-12-05), 2026-12-05
- [Night reviews at kickoff](#night-reviews-at-kickoff-user-2026-12-07), 2026-12-07
- [Knowledge audit decisions](#knowledge-audit-decisions-user-2026-12-10), 2026-12-10

**Economy, bases and builders**

- [Repair](#repair-friends-playtest-user-2026-11-08), 2026-11-08
- [Dock-hold experiment](#dock-hold-experiment-user-2026-11-12), 2026-11-12
- [Dock option C follow-up](#dock-option-c-follow-up-user-2026-11-12-night), 2026-11-12
- [frc7 gap follow-up](#frc7-gap-follow-up-user-2026-11-12-night), 2026-11-12
- [Hybrid economy frame](#hybrid-economy-frame-user-2026-11-22), 2026-11-22
- [Late-income wizard round](#late-income-wizard-round-user-2026-11-22), 2026-11-22
- [Income points proposal round](#income-points-proposal-round-user-2026-11-22), 2026-11-22

**Units, movement and combat**

- [Unit avoidance: scope](#unit-avoidance-scope), undated
- [Avoidance spike](#avoidance-spike-night-of-2026-11-08), 2026-11-08
- [Veterancy (ground batch A)](#veterancy-ground-batch-a), undated
- [Ground batch A systems](#ground-batch-a-systems-user-2026-11-09), 2026-11-09, partly superseded
- [Unit avoidance: behaviour](#unit-avoidance-behaviour), undated
- [Movement and pathing](#movement-and-pathing-user-2026-11-10), 2026-11-10, partly superseded
- [Turret aiming](#turret-aiming-user-2026-11-10-impact-note), 2026-11-10
- [Movement design](#movement-design-p21-rider-user-2026-11-14), 2026-11-14
- [General's powers light](#generals-powers-light-user-2026-11-15), 2026-11-15
- [Zero Hour mechanics rounds](#zero-hour-mechanics-rounds-user-2026-11-29), 2026-11-29
- [P27 answers](#p27-answers-user-2026-12-01), 2026-12-01
- [P15](#p15), inside Fun-first prep
- [P15 advisory round](#p15-advisory-round-user-2026-12-08), 2026-12-08

**Bots**

- [Bots (M8.1)](#bots-m81), undated, partly superseded
- [Bots (M8)](#bots-m8), undated
- [Bot vision](#bot-vision-user-2026-11-17), 2026-11-17
- [Bot difficulty design](#bot-difficulty-design-user-2026-11-18), 2026-11-18
- [Bot plan round](#bot-plan-round-user-2026-11-18), 2026-11-18, partly superseded
- [P7 part 1](#p7-part-1) and [part 2](#p7-part-2), inside Fun-first prep
- [P25 bot answers](#p25-bot-answers-user-2026-12-01), 2026-12-01
- [Bot hosting for P9](#bot-hosting-for-p9-user-2026-12-06), 2026-12-06

**HUD, controls and menus**

- [HUD (M7.6)](#hud-m76), undated, partly superseded
- [Minimap (M7.6)](#minimap-m76), undated
- [Controls](#controls-friends-playtest-user-2026-11-08), 2026-11-08, partly superseded
- [Result panel A/B](#result-panel-ab-user-2026-11-15), 2026-11-15
- [Player-experience review](#player-experience-review-user-2026-11-16), 2026-11-16
- [P2.3a groundwork questionnaire](#p23a-groundwork-questionnaire-user-2026-11-17), 2026-11-17, partly superseded
- [P2.3a A/B lab picks](#p23a-ab-lab-picks-user-2026-11-18), 2026-11-18
- [P2.3a design round](#p23a-design-round-user-2026-11-19), 2026-11-19, partly superseded
- [P2.3b War Room round](#p23b-war-room-round-user-2026-11-21), 2026-11-21, partly superseded
- [Queue follow-up round](#queue-follow-up-round-user-2026-11-23), 2026-11-23
- [Production strip round](#production-strip-round-user-2026-11-23), 2026-11-23, partly superseded
- [P2.3b top strip round](#p23b-top-strip-round-user-2026-11-22), 2026-11-22, partly superseded
- [Esc menu round](#esc-menu-round-user-2026-11-24), 2026-11-24
- [Faction guide round](#faction-guide-round-user-2026-11-27), 2026-11-27
- [F55 rebuild site click](#f55-rebuild-site-click-user-2026-12-10), 2026-12-10
- [P2.3a2 owner questions](#p23a2-owner-questions-user-2026-12-10), 2026-12-10, partly superseded
- [P35 re-order mark](#p35-re-order-mark-user-2026-12-10), 2026-12-10

**Art, marks and looks**

- [Map art: faction shapes](#map-art-faction-shapes-m75-user-2026-11-13), 2026-11-13, partly superseded
- [Visual and UX proposal review](#visual-and-ux-proposal-review-user-2026-11-15), 2026-11-15
- [Visual and UX proposal, second pass](#visual-and-ux-proposal-second-pass-user-2026-11-15), 2026-11-15, partly superseded
- [Battlefield art round](#battlefield-art-round-user-2026-11-26), 2026-11-26
- [P22 fog looks round](#p22-fog-looks-round-user-2026-12-01), 2026-12-01
- [Visual polish workshop](#visual-polish-workshop-user-2026-12-05), 2026-12-05, partly superseded
- [Workshop rounds answered](#workshop-rounds-answered-user-2026-12-06-recorded-2026-12-07), 2026-12-06
- [P31 selection brackets round](#p31-selection-brackets-round-user-2026-12-07), 2026-12-07
- [Coral lightness round](#coral-lightness-round-user-2026-12-07), 2026-12-07
- [P40 pair look](#p40-pair-look-user-2026-12-08), 2026-12-08
- [P35 order marks](#p35-order-marks-user-2026-12-09), 2026-12-09
- [Attack-move mark](#attack-move-mark-user-2026-12-09), 2026-12-09
- [P39 cursors](#p39-cursors-user-2026-12-10), 2026-12-10
- [P39 pair look](#p39-pair-look-user-2026-12-10), 2026-12-10
- [P39 cursor re-pick](#p39-cursor-re-pick-user-2026-12-12), 2026-12-12
- [P37 shadow looks](#p37-shadow-looks-user-2026-12-08), 2026-12-08
- [P37 pair look](#p37-pair-look-user-2026-12-08), 2026-12-08
- [Day 2026-12-05 advisory round](#day-2026-12-05-advisory-round-user-2026-12-08), 2026-12-08

**Maps and fog**

- [Fog of war (M7.9)](#fog-of-war-m79), undated, partly superseded
- [Pre-research follow-ups: converter drops, Defcon6, web timing](#pre-research-follow-ups-converter-drops-defcon6-web-timing-user-2026-11-15), 2026-11-15

**Sound**

- [Licensed audio round](#licensed-audio-round-user-2026-11-24-written-2026-12-01), 2026-11-24

**Netplay, relay, launcher and lobby**

- [Play with a friend](#play-with-a-friend-user-2026-11-13), 2026-11-13
- [New launcher](#new-launcher-user-2026-11-13), 2026-11-13, partly superseded
- [Quick rematch slice 1 questionnaires](#quick-rematch-slice-1-questionnaires-user-2026-11-15), 2026-11-15
- [Relay guards questionnaire](#relay-guards-questionnaire-user-2026-11-15), 2026-11-15
- [Online teams refinement](#online-teams-refinement-user-2026-11-16), 2026-11-16, partly superseded
- [Quick rematch slice 2 questionnaire](#quick-rematch-slice-2-questionnaire-user-2026-11-16), 2026-11-16
- [Relay availability questionnaire](#relay-availability-questionnaire-user-2026-11-16), 2026-11-16
- [P12 Notes that never block questionnaire](#p12-notes-that-never-block-questionnaire-user-2026-11-17), 2026-11-17
- [Lobby prototype answers](#lobby-prototype-answers-user-2026-11-24), 2026-11-24
- [Lobby round](#lobby-round-user-2026-11-26), 2026-11-26, partly superseded
- [Lobby build answers](#lobby-build-answers-user-2026-11-26), 2026-11-26, partly superseded
- [Lobby look after the first bot match](#lobby-look-after-the-first-bot-match-user-2026-11-26), 2026-11-26
- [Lobby look round](#lobby-look-round-user-2026-11-26), 2026-11-26
- [Live room in P20](#live-room-in-p20-user-2026-11-26), 2026-11-26
- [Lobby after the friend match](#lobby-after-the-friend-match-user-2026-11-26), 2026-11-26
- [P20 slice 2 look](#p20-slice-2-look-user-2026-11-27), 2026-11-27

**Performance and simulation architecture**

- [Simulation core and state digest](#simulation-core-and-state-digest-user-2026-11-09-late-evening), 2026-11-09, partly superseded
- [Native simulation core spike](#native-simulation-core-spike-user-2026-11-10-evening), 2026-11-10
- [Performance next](#performance-next-user-2026-11-11), 2026-11-11
- [After performance next](#after-performance-next-user-2026-11-11-evening), 2026-11-11
- [Worker-thread experiment preparation](#worker-thread-experiment-preparation-user-2026-11-14), 2026-11-14
- [Worker thread A/B and the sim boundary](#worker-thread-ab-and-the-sim-boundary-user-2026-11-15), 2026-11-15, partly superseded
- [Low-end research decisions](#low-end-research-decisions-user-2026-11-19), 2026-11-19, inside the P2.3a design round
- [Low-end report loose ends](#low-end-report-loose-ends-user-2026-11-20), 2026-11-20, inside the P2.3a design round
- [Night 14 prep](#night-14-prep-user-2026-11-21), 2026-11-21, inside the P2.3a design round (the Steam Deck frame goal)
- [Cheaper step](#cheaper-step-user-2026-11-15), 2026-11-15
- [Sim boundary critique review](#sim-boundary-critique-review-user-2026-11-18), 2026-11-18
- [SB5 planning answers](#sb5-planning-answers-user-2026-11-24), 2026-11-24

**Reference reviews**

- [Netplay reference review](#netplay-reference-review-user-2026-11-13), 2026-11-13
- [Simulation reference review](#simulation-reference-review-user-2026-11-13), 2026-11-13
- [OpenRCT2 review](#openrct2-review-user-2026-11-16), 2026-11-16
- [Zero-K review](#zero-k-review-user-2026-11-16), 2026-11-16
- [OpenRA review](#openra-review-user-2026-11-16), 2026-11-16
- [Hypersomnia review](#hypersomnia-review-user-2026-11-16), 2026-11-16

**Tooling and War Room**

- [Decision app](#decision-app-user-2026-11-19), 2026-11-19, inside the P2.3a design round (War Room's design)
- [Tooling night](#tooling-night-user-2026-11-20), 2026-11-20

## Overnight run

- Night pings: none; questions collected for the morning summary.
- Coordinator: Sonnet; plans and reviews on Opus subagents.
- Morning summary: final message plus ~/projects/wargrid-overnight-work/morning-summary.md, every commit listed.
- Spare time after both work items: more research on the next open design points, adding questions; no decisions.
- Converted maps design: open points approved as proposed (map dropdown, Credits button and panel, joiner refusal wording, --map for headless_client).
- Unattended rules: exceeded budgets on the new maps recorded and continue; bots that never attack or collect: smallest fix inside existing bot code, else finding.

## Fog of war (M7.9)

All Zero Hour defaults.

- ~~Map starts black (shroud) until explored (PartitionManager.cpp:1243).~~ Superseded (user, 2026-11-09): follow retail Zero Hour multiplayer, where the map is revealed at the start (`data\ini\multiplayer.ini:38 UseShroud = No` in root `INIZH.big`; `GameLogic.cpp:1752-1753` calls `revealMapForPlayer` when shroud is off in multiplayer). Enemy units and bases still hidden by fog until seen: from the research note `questions/next-m79-fog.md` (`PartitionManager.cpp:2972-2981`), not re-checked.
- Explored areas nobody looks at turn grey (fogged) and hide enemy units (PartitionManager.cpp:1382-1391, 1672-1675).
- Enemy buildings already seen stay shown in their last seen state while fogged; mines stay hidden (PartitionManager.cpp:1672-1677).
- A building under construction reveals nothing (Object.cpp:4842).
- Teammates share vision (ZH: PartitionManager.cpp:3965 "Look/Unlook are the ones sending Ally info").

Follow-up answers (user, 2026-11-09; questions and sources in the overnight `questions/next-m79-fog.md`, not re-checked unless noted):
- An area turns grey 5 s after the last viewer leaves (`data\ini\gamedata.ini:442 UnlookPersistDuration = 5000`).
- Vision is a plain circle; hills and cliffs do not block it (PartitionManager.cpp:3969-3990).
- Direct-fire units need a clear line over terrain and obstacles to auto-target; artillery does not (`data\ini\default\aidata.ini:31 AttackUsesLineOfSight = Yes`, AIUpdate.cpp:4612-4616, PartitionManager.cpp:4496-4566). This changes M6's "elevation affects passability only"; it lands in ground batch A with artillery.
- High ground gives no other combat bonus in Zero Hour: attack range is measured in 2D (Weapon.cpp:79-85 `ATTACK_RANGE_IS_2D`) and no weapon bonus condition names height (Weapon.h:172-204); projectile and scatter code not read. Wargrid adds no high-ground mechanic beyond the line-of-sight rule above (user, 2026-11-22; source at 0a05454).
- Explicit attack orders work on remembered buildings in the fog and on ground; only automatic targeting needs vision (WeaponSet.cpp:531-542, AIUpdate.cpp:4634-4641).
- A supply pile in the fog shows its last-seen amount (frozen picture as for fogged immobile objects, PartitionManager.cpp:1665-1684; inferred for piles).
- Firing does not reveal a fogged shooter (no such rule found; only superweapons reveal to all, Object.cpp:5005-5014).

Inputs from the OpenRA review (user, 2026-11-16, OpenRA review (private)), for the fog package's design:
- **Edge-update scheme for the fog map** (user, 2026-11-16), later: update only the cells a viewer's circle gains or loses, not the whole map each tick.
- **Ghosts of fogged buildings inside the fog package** (user, 2026-11-16), later: not a separate step.
- **Open question: the trail of a moving unit** (user, 2026-11-16): what stays shown where a unit just left; the 5 s linger above is already decided.
- **Dev commands as orders** (user, 2026-11-16), with fog: reveal-map and similar go through the command stream, not around it.
- **Bot reaction delay** (user, 2026-11-16): a bot level lever once fog exists; see the [Hypersomnia review](#hypersomnia-review-user-2026-11-16) section below.

## HUD (M7.6)

Zero Hour defaults.

- Production queue holds 9 entries per building (ProductionUpdate.cpp:109).
- Minimap flashes where an off-screen unit is attacked (Radar.cpp:1171-1185), in addition to the existing announcer line.

Follow-up answers (user, 2026-11-09; [next-m76-hud.md](../questions/next-m76-hud.md)):
- Every building can be sold (`data\ini\commandset.ini:770`), for 50 % of its cost (`gamedata.ini:390`).
- Selling takes 3 s while the building un-builds and can still be destroyed (BuildAssistant.cpp:177, 1499-1603); a "being sold" state blocks production and repair.
- Health bars show for selected or damaged objects (Wargrid today, not Zero Hour's selected or hovered).
- Veterancy chevrons show above every unit with a level, enemies included (Drawable.cpp:2807, 3797-3815; enemies inferred); bots may treat enemy veterancy as public information.
- No selection limit (`data\ini\ingameui.ini:7`).
- A Guard order: attack inside 1.8 x vision, chase to 2.2 x vision for up to 10 s, then return (`data\ini\default\aidata.ini:18-20`).
- Map pings for teammates without text (against Zero Hour's 3 text beacons per player, `multiplayer.ini:37`); one per player, a new ping replaces the old (OpenRA), lasting 30 s; plain ping only, no icon kinds (2026-11-09 HUD round).

HUD round on a click page (user, 2026-11-09 late evening; [re-check](../questions/hud-modern-recheck.md), [mock-up review](../questions/next-m76-hud.md); recommendations unless noted):
- Minimap attack flash at most once every 10 s per area (about 250 units), so an attack elsewhere still flashes (Zero Hour as written; retail's bug makes it map-wide). (Later, 2026-12-06, user: the unit alert's caption and chime use one map-wide 10 s timer per line type, as Zero Hour plays, while the minimap flash keeps the per-area dedupe; see F88 in [STATUS](../STATUS.md).)
- No health-bar setting: fixed "selected or damaged" (against the recommendation of an "Always" option); the unit under the mouse also shows its bar (Zero Hour, OpenRA). Under review: an art lab A/B of three rules, Zero Hour's selected or hovered, this one, and damaged or hovered ([second pass](#visual-and-ux-proposal-second-pass-user-2026-11-15), user, 2026-11-15).
- Health bars keep the green-yellow-red fill; a thin frame shows own / ally / enemy colour (compromise with look Q13).
- Teammates' attacks also show on your minimap, in a different colour (AoE IV).
- Idle builder button with a count only; no idle-army button (against the recommendation; the comma hotkey for idle army stays).
- Control-group row with unit counts, click selects (SC2, BAR).
- Production overview strip: each factory's current item and progress, click jumps there (AoE IV); no queueing from the strip.
- Keep formation: Zero Hour's opt-in Ctrl+F.
- Layout: the compact direction, one bottom dock with the minimap inside, optional panels as toggles (HUD v3 compact).
- The army panel and a pinned factory panel side by side; the factory never takes army orders.
- Production hotkeys by button position, the same grid in every building (AoE IV / BAR style). Open for M7.6 planning: with the pinned factory beside the army panel, the grid must not use Attack Move `A`, Guard `G` or Stop `S`.
- Large selections show cards per kind with count and total health; click filters, shift-click adds.
- Alert feed kept (click jumps to the event); team strip as a toggle in the compact dock; "Show performance" in the Esc menu or settings, next to F3.

HUD v4 mock-ups, round 1 on a labelled A/B page (user, 2026-11-13; picks as recommended unless noted). The clickable pages, the build spec and the survey are working files in the private notes repository (`hud-v4/`); the final pictures of all three rounds are in [HUD v4](../images/hud-v4/notes.md) ([120 units](../images/hud-v4/full-many.webp), [Core factory](../images/hud-v4/core-factory.webp)). Critique of [v2](../images/hud-v2/wargrid-hud-v2.png) and [v3](../images/hud-v3/wargrid-hud-v3-notes.md) that led here (agent assessment): one accent colour doing six jobs, an outline on every box, shrunk world sprites as unit pictures, and a v3 coverage figure that left out the decided strips.
- **Direction:** the HUD need not look like Zero Hour; parity is mostly about gameplay. It should be modern, take the best of well-regarded modern RTS games, keep Wargrid's own look, add something others lack, be beautiful and clear with good contrasts, and follow UI practice.
- **Look:** the flat look of the [fancy launcher set](#new-launcher-user-2026-11-13): matte slabs, cyan for a selected or armed control only, owner colour for whose a panel is, no gradients or glow. World selection stays white ([blueprint M7.5](../blueprint.md), look answers); cyan is for HUD controls.
- **Dock: slabs that hug their content.** Minimap, selection panel and context panel each are their own slab in a fixed place on the bottom edge; an unused place shows the world. This refines "one bottom dock" above. Measured on the round 1 mock-up at 1280x800 (superseded by the round 3 figures below): 5.6 % of the screen with nothing selected, 20.7 % with a 120-unit selection and a pinned factory; a full-width bar is 23 to 24 % in every state.
- **Status on the top edge** (against the recommendation of a ledge on the dock): credits, power and the production strip sit top left; the group row and the idle-builder button stay on a ledge above the dock.
- **HUD size: scaled with the screen,** as the game does today (a 1280x720 layout stretched to the window, world and HUD together; `game/project.godot`), so a bigger screen of the same shape shows no more map; with P2.1's stretch aspect `expand` a wider or taller one shows more at the same scale. No pixel-size mode. The mock-up's own text floor of 12 px (agent choice) becomes 18 px at 1080p.
- **Glyph plus word.** Resolves the blueprint's "command buttons with icons" against the launcher's "no icons": HUD buttons, cells and rows carry a single-colour silhouette in front of the name. A glyph is added to a worded cell and changes no size.
- **Flat buttons** (no recommendation was given)**;** the cyan outline is the only thing that marks an armed or selected control.
- **Amber means "needs you now" only:** under attack, low power, cannot afford. Money is plain text. No red warnings, because red is an owner colour. This narrows amber for the HUD only: in the launcher it stays the one start button.
- **Two sets on one layout.** Core is the early package: words only and only the panels the game can feed today (selection panel, build and production grid with position keys Q W E R T, queue of nine, credits, power, Attack Move, Stop), with no simulation change. The position keys are an input change: E produces today, and W is a camera key in the sandbox scenes only; settled in the questionnaire below. Full adds glyphs, minimap, group row, idle builder, production strip, alert feed, Guard, Sell and the pinned factory, each with its feature. Core uses the flat dark look from the start, not today's grey. Placement: [packages](../packages.md).
- **Rows per kind, not cards** (user, 2026-11-13, confirmed after round 2): a large selection lists rows of name, count and health in two columns, so names are never cut and the panel has one width with or without glyphs. Replaces "cards per kind" above; click filters and shift-click adds as before.
- **Drawing calls, confirmed in the questionnaire below:** Core queue slots show the key of the cell that made the item; Sell appears only on a selected building, never on the pinned panel; no rally button, right-click on the ground stays, with a "Right-click ground: rally point" line in the factory panel. Still an agent call: minimap dots differ by shape as well as hue.
- **Checked against published criteria** (survey with quotes in the private notes; fetched 2026-11-13): Steam Deck asks for text of at least 9 px at 1280x800 and recommends 12 px; the Xbox Accessibility Guidelines ask for 18 px on PC at 1080p; the flat dark tokens pass the WCAG contrast pairs computed on the page (4.5:1 text, 3:1 non-text), today's grey fails two. Not tested in the game.
- **Round 2, all six additions taken** (picks as recommended):
  - *Reason at a blocked cell:* a small card above the dock names the cause with its number ("150 credits short") when a build or production cell cannot be used (Stormgate, Beyond All Reason). Needs a read-only "can I, and why not" query per cell on the simulation interface.
  - *Forecast before a purchase:* the same card shows credits and power after the purchase and warns when a building would cause low power (own idea; not found in the surveyed games). HUD arithmetic on the definitions.
  - *Time until affordable:* "about 7 s at current income" on a cell blocked by credits (own idea; not found). Income arrives in truckloads, so the figure jumps and says "about".
  - *Queued count on the production cell* (Beyond All Reason). The option as drawn also named shift-click to queue five; five queue commands in one tick are a same-tick case for the plan.
  - *Income and spending per minute beside the credits* (Beyond All Reason). Its "wasting" warning is not taken: Wargrid has no storage cap.
  - *Edge arrows* at the screen edge to an off-screen attack (amber) or teammate ping (ally colour), click jumps there (Forged Alliance Forever). Comes with the alert events.
  - Left out of round 2: a box selection that skips workers (Zero-K) and a range ring while placing (Beyond All Reason).
  - *In the Core package (P2.3):* the queued count, the credits shortfall on the card (cost minus credits; other reasons need the simulation query and come later) and the forecast, all HUD arithmetic. Income, time until affordable and the edge arrows come with later packages.
  - The card is small and was missed once on the page; the questionnaire below adds the forecast to the top strip.
- **Round 3, look** (picks as recommended):
  - *Judged on the game's own colours:* sand ground and the owner colours of `game/scripts/presentation/palette.gd`, not v3's muted backdrop. The dark slabs separate more clearly on the light ground.
  - *One type scale:* three text sizes with fixed roles and tabular numbers; the top strip is 32 px high with the credits at 16 px. Both liked as drawn.
  - *Typeface Inter* (SIL Open Font License) over Barlow Semi Condensed. The game needs a font file; this is the one to add with the theme. **Superseded 2026-11-14 (user):** Public Sans is the UI font ("Font" in [New launcher](#new-launcher-user-2026-11-13)); P2.3a re-checks these pictures in it.
  - *Glyphs, third pass:* bright top faces as the dominant mass, one ground line, at most six shapes each. Mock-up drawings, not game art.
  - *Dock height: tight.* The polished dock was 16 px taller, and that was feared to take too much of the screen (user, 2026-11-13). A second flip kept the type scale and took the height back: dock 168 px in the 1280x720 layout, rows 26 px, buttons 32 px, and the queue label moved into the title row so a production panel is only as wide as its nine slots (376 px against 484). Build cells grew from 88 to 100 px so a four-digit cost clears the key chip, which costs about one point of coverage while placing (agent call, confirmed in the questionnaire below against 96 px cells with a smaller glyph).
  - Coverage with all picks, measured on the mock-up at 1280x800: Full 6.6 % with nothing selected, 20.0 % with 120 units and a pinned factory, 21.8 % while placing; Core 1.0 %, 8.1 % and 16.9 %.
  - Agent call: the mock-ups show power as used / available ("11 / 10" is low power); today's status line prints supply / demand.
  - The mock-ups use the art sheets' lighter owner blue for the panel edge and progress bars; the questionnaire below decides for the game's own colours.
- **Questionnaire after round 3** (user, 2026-11-13; all as recommended; the new decisions are not in the pictures, the confirmations in the last line but one are):
  - *Keys:* W, A, S, D are no camera keys; W and E are grid keys (A and S are already Attack Move and Stop). In a match the camera already pans with the arrow keys only (`game/scripts/skirmish_main.gd`); W, A, S, D pan only in the sandbox scenes (`game/scripts/main.gd`) and are dropped there too, so the keys mean the same everywhere. Edge scrolling and right-drag come with P3. The question as asked said W pans the camera today; that was wrong for matches (agent error), which makes the answer cost nothing there.
  - *Refused orders:* the reason shows on one amber line just above the dock for about 3 s, in Core and Full. It replaces the status line's error text.
  - *Key hints:* the status line's key hints go; every button shows its own key, the mouse rules move to a short Controls list in the Esc menu, and Unload gets a button with its U key when a transport is selected.
  - *A selected enemy unit* shows in the selection panel like an own unit, name and health, with its owner's colour on the panel edge and no command buttons.
  - *Owner colour on the HUD* (panel edge, progress bars): the colour the game draws that owner's units in, the Neon set included when it is on, lightened only where it misses 3:1 against the dock. Agent arithmetic, not measured in the game: owner 1's blue is about 3.3:1, owner 2's red about 3.2:1, the purple about 2.8:1.
  - *Forecast in the top strip too:* while a building is armed for placement, the credits and power figures themselves show the values after the purchase, with the low-power warning; the card stays for hovering.
  - Confirmed as drawn: Sell only on a selected building; no rally button, with the rally line in the factory panel; key letters in Core queue slots (against a list of names, and against bringing glyphs into Core); build cells 100 px wide.
  - Next for the HUD: a headless check whether the game's shape parts can be drawn into a UI control, because it decides what glyphs cost; evidence only. The P2.3 design follows it. Run on 2026-11-13, headless and then in one window: baked shape parts draw in a `Control` in the right order and colours, and two-tone silhouettes read at 28 px ([map art](#map-art-faction-shapes-m75-user-2026-11-13), questionnaire after round 3).
- **Edge scrolling against the dock** (user, 2026-11-13, P2.3 planning): P3's edge scrolling works in a band at every screen edge, also where a dock slab touches it, as in Zero Hour (a 3 px band at all four edges with no HUD exception, `GeneralsGameCode` @ `afc2a103f` `LookAtXlat.cpp:80,358`).

- **HUD v5 mock-ups** (user, 2026-11-16; [pictures and source](../images/hud-v5/notes.md), [layout reference](hud-v5-layout.md)). A full redraw before the P2.3a design. Reason: the StarCraft II style command card ([player-experience review](#player-experience-review-user-2026-11-16)) does not fit v4's dock (three rows of v4's 72 px cells with their title row and padding need about 260 px, agent arithmetic; the dock is 168), and v4 predates Public Sans, the picked map art, the white map marks and the [mock-up rules](../art-direction/ART_DIRECTION.md#12-interface-mock-ups). v4's look, top strip, rows per kind, amber and cyan rules stand, and its pictures stay as history. v5 is drawn under the mock-up rules: Public Sans from `game/fonts/`, pictures at 2x, the page source beside the pictures, 13 states. A last pass put it on the [theme rules](#visual-and-ux-proposal-second-pass-user-2026-11-15) (square corners, spacing only 4, 8, 12, 16, 24, 36), which v4's 2 px corners and gaps of 6, 10 and 18 predate. Eight picks on a labelled A/B page, all as recommended; where one replaces a line above it says so. The page, its backdrops and the scripts that re-make the pictures and the layout export sit beside the pictures, self-contained (user, 2026-11-16); the page's build spec, the recorded picks and the backdrop generator are working files in the private notes repository (`hud-v5/`).
  - *Commands leave the selection panel.* One command card holds a 4 x 3 lattice of cells whose key is their position (`Q W E R` / `A S D F` / `Z X C V`). This replaces v4's command row in the selection panel, its one-row context panel and the position keys `Q W E R T` of "Two sets on one layout".
  - *Cell shape: two lines, 100 x 60* (cost and key chip on the first line, the name on up to two lines below, a glyph in front of the cost later). The card is 432 wide and 204 high with three rows, 36 above the old dock line. Against one-line cells of 148 x 40 in a lower, wider card, which would have taken glyphs out of card cells and left no room for the pinned factory at 1280.
  - *The card sits in the bottom right corner,* the same place whatever is selected and whether or not the minimap exists. Against beside the selection panel, where it would move with the panel's neighbours.
  - *Panels are as tall as their content.* The selection panel hugs its lines; the card's slab runs from the top-most row in use down to the screen edge, so cells never move and only the slab's top edge does. This extends "slabs that hug their content" to height. Cost, seen and accepted: in the Full set the bottom slabs have different heights. Against fixed-size panels (one unit: about 17 % of the screen against about 10 %, reviewer's measurement on the page before the spacing pass below).
  - *The production queue sits in the factory's selection panel,* with `QUEUE 4 / 9` in the title row; the card never grows for it. Against under the cells in the card, which the player-experience reviewer preferred (cause next to effect, 44 px more card for factories).
  - *The build menu has a Back cell* on `V` with the key chip `Esc`; while a building is armed it reads `Cancel`. Against the key alone. Both `Esc` and `V` trigger it (questionnaire below).
  - *A mixed selection shows shared commands only.* Against one active kind with Tab (StarCraft II): no hidden state, and Tab is the browser's focus key. Clicking a kind row narrows the selection to it and brings its card, as before.
  - *Core starts at the left edge;* the selection panel moves once, by 176 px, when the minimap lands. Against holding the minimap's corner empty until then.
  - *A cell the player cannot use yet stays readable:* no opacity; a quieter fill (`#16212a`), name and cost muted, a cost the player cannot afford amber at full strength. v4's 45 % fade put the name at 3.7:1 and the amber cost at 2.9:1 (page arithmetic); the quiet cell is 6.4:1 and 10.5:1. Replaces the fade drawn in v4.
  - **Questionnaire after the picks** (user, 2026-11-16; as recommended):
    - *Build on `Q`,* the first cell, so `Q` then `Q` builds a Power Plant.
    - *Guard on `D` and Unload on `F`,* so the row reads Attack Move, Stop, Guard, Unload. Replaces Unload's `U` key in "Key hints" above; Guard's `G` was never a grid key.
    - *No title row in the card* (the player-experience reviewer advised the same): the cells say which card it is and the selection panel names the selection. The playtest watches whether new players find Back; a "Back · Build" label is the fallback.
    - *Esc backs out innermost first:* an armed placement, then the build menu, then the game menu. The Menu chip hides its `Esc` chip while a menu or a placement is open.
    - *The refusal line sits at the bottom centre,* centred just above the 168 dock line, where it is nearest to the pointer and meets neither the cell card nor the group row. Refines "just above the dock" in "Refused orders" above. Against above the card (the reviewer's pick) and above the selection panel.
    - *Confirmed as drawn:* a grey, not amber, edge on a supply pile's panel (amber stays "needs you now"); no card for a selection without commands, such as a Power Plant; `Queue full` on the cell card with the cells in the blocked look; Attack Move shows when any selected unit can attack, and a unit without a weapon just moves, as today; the playtest checklist as a chip top right under Menu; empty card positions as quiet wells, so the twelve positions teach the keys; the pinned factory as a 220 px click-only placeholder without keys, to be settled in its own package; without keys it no longer competes with the card, which closes the open point in the HUD round above that the grid must not use `A`, `G` or `S`.
    - *Reasons on the cell card in Core:* the credits shortfall, a missing prerequisite (from the building's one `prerequisite`) and a full queue are HUD arithmetic and come with P2.3b. This narrows "other reasons need the simulation query and come later" in round 2 above to the reasons that are left.
    - *`V` also goes back* (after the reviews): the Back cell keeps its `Esc` chip, and its position key `V` works too, so every cell is reachable by position.
    - *Sell: decided in its own package.* It is drawn as a button in the selection panel, as v4 confirmed, on every own building; whether it stays there or becomes a card cell is open until then. Until then it is the one exception to "commands leave the selection panel".
  - **Findings on the page** (agent measurements, not in the game):
    - Every unit and building name of the three factions fits a two-line cell; the widest name is 102.1 px at 12 px semi-bold.
    - None of the eight lifted owner colours needs lightening against the dock slab `#121c24`; the lowest, purple, is 3.10:1. This replaces the arithmetic in "Owner colour on the HUD" above, which used today's colours.
    - The game prints a refused order as "Rejected: " plus the simulation's own text (`game/scripts/match/match_screen.gd:157` at `2fbdd4e` and `:310`), wording written for developers ("Obstacle overlaps building or source"). The pictures' "Cannot build here" is a proposal; the P2.3a design needs a table from each simulation refusal to player wording.
    - On a touchscreen there is no hover, so the reasons on the cell card ("Needs Power Plant", the credits shortfall) cannot be reached: input to the Steam Deck controls spike.
  - Coverage with the picks, measured on the page at 1280x800 (the cell card and the refusal line are not counted): Core 1.5 % with nothing selected, 9.8 % with one unit, 13.1 % with 120 units, 15.1 % with a factory, 13.1 % while placing; Full 6.8 %, 15.5 %, 21.7 %, 21.5 % and 18.7 %. Against v4 (Core 1.0, 7.7, 8.1, 14.1, 16.9; Full 6.6, 12.6, 20.0, 19.0, 21.8): the card costs ground while an army is selected and gives some back while building.
  - Proposed, not decided (agent): the grid table across factions on the page (build menu `Q` Power Plant, `W` supply building, `E` Barracks, `R` factory, `A` defence; Barracks `Q` rifle, `W` rocket infantry; factory `Q` light vehicle, `W` tank), for the P2.3b design.
  - Checked: a script on the page over 702 screens (13 states, both sets, 1280x800, 1280x720 and 1920x1080, the picks and each single alternative) for cut text, overflow, overlaps, a key on two controls, the colour rules, square corners and the spacing scale, with no failure beyond the alternative fade's contrast; the player-experience reviewer on the pictures and the alternatives; two independent reviews of this record against the code and the export (Opus, and Codex with gpt-6-astra), whose findings are worked in (the enemy tank's health, Sell on every building, the labels, the self-contained source). Not drawn: Barracks, a building being sold, two factories selected, buildings and units selected together, a transport, the playtest note dialog. Not tested: anything in Godot, a real Steam Deck, colour-vision deficiencies, real hover and clicks.
- **Tabular numbers render in the web build** (agent check, 2026-11-16): Public Sans has `tnum`, the web build shapes with HarfBuzz, and Firefox and Safari give the same digit widths as native once a `FontVariation` turns `tnum` on; the open item from the [second pass](#package-review-second-pass-user-2026-11-13-night) is closed. Evidence: [tabular numbers web check](tabular-numbers-web-check.md).

## Unit avoidance: scope

- Re-pin every trace and pinned test once, at the end; no switch to turn avoidance off.
- Extra simulation cost on the 300-unit benchmark: about 0.5 ms per tick at most (half of today's headroom under the 1.82 ms budget).
- Experiments: the benchmark layouts (dense walls with gaps, docks) first, then Dry Wells.
- First version covers moving units only; arrival spreading keeps today's reserved destination cells.
- Revised (user, 2026-11-13): the order "movement and pathing is its own milestone before the unit avoidance milestone; avoidance is then designed on the finished movement model" becomes a core avoidance package right after core movement and advanced avoidance later, both on the new movement base, behind a toggle key ([second pass](#package-review-second-pass-user-2026-11-13-night)).

## Avoidance spike (night of 2026-11-08)

- Two approaches prototyped side by side (e.g. cell-based queue/nudge and the closest to Zero Hour's way).
- A few screenshots per approach (chokepoint, dock), linked from the morning summary.
- Cost also measured in the browser build (web bench export, tools/serve_web_bench.py).

## Bots (M8.1)

- Three selectable play styles besides "random": aggressive, economic, defensive. (Superseded: five, with raider and adaptive; blueprint M8.1 scope of 2026-11-29, confirmed by the user 2026-12-10.)

## Veterancy (ground batch A)

All Zero Hour defaults, checked in the retail `gamedata.ini` and `default\object.ini`.

- Four levels: Regular, Veteran, Elite, Heroic (GameCommon.h:206-218).
- XP only from kills, per unit type (ExperienceValue / ExperienceRequired in the object INI; Object.cpp:2940-2965).
- Bonuses: damage 110/120/130 %, rate of fire 120/140/160 %, max health 120/130/150 % (gamedata.ini:333-338, 352-354); current health keeps its ratio.
- Elite and Heroic self-heal 10 HP per 1000 ms, starting 5000 ms after the last hit (default\object.ini:101-106).

## Ground batch A systems (user, 2026-11-09)

Questions and sources: [next-batch-a.md](../questions/next-batch-a.md).

- Researched upgrades stay when the building that researched them is destroyed (Zero Hour default).
- Add-ons die with their vehicle (Zero Hour default).
- Prerequisites are checked only at queueing: queued units finish after the prerequisite is lost, new orders are refused until it is rebuilt (Zero Hour default).
- A shell bends toward its moving target by up to 100 units/s, so no vehicle dodges it; only shells scattered against infantry miss (Zero Hour default, `weaponobjects.ini:4770`, GeneralsGameCode `0f43d371d` `DumbProjectileBehavior.cpp:600-623`; corrected 2026-12-01: the earlier "flies to where its target stood; a fast unit can dodge" came from a search for the wrong INI key, user, 2026-12-01).
- Tank shells hit structures and walls on the way (Zero Hour default).
- Tank shells scatter against infantry by Zero Hour's per-weapon radius (Crusader 10 units), using the simulation's seeded random (Zero Hour default).
- A unit ordered to attack inside its minimum range backs away until the target is past it, then fires (Zero Hour default).
- Poison and radiation fields hurt everything on the ground, own and allied units included, not aircraft (Zero Hour default).
- A small poison field lives a fixed 10 s; a new field cleans its spot first, so fields never stack (Zero Hour default; replaces the blueprint's "duration after the last hit").
- Hazard damage follows Zero Hour's armour table: tanks 25 % poison and 50 % radiation, trucks 50 % poison, buildings 1 % poison and 0 % radiation, Hazmat troops immune (Zero Hour default).
- The FRC Palace's garrison cannot be cleared by flame or toxin clear-building weapons (Zero Hour default).
- USA buildings self-heal 0.3 % of max health per second after 3 s without damage, not while under construction or being sold; other factions' buildings do not (Zero Hour default; capability data, not a faction branch).
- FRC rebuild holes (raised by the user): most FRC buildings leave a hole when destroyed (Zero Hour GLA: 500 HP, heals 0.5 % per second, `HoleMaxHealth` / `HoleHealthRegen%PerSecond` in retail `data\ini\object\factionbuilding.ini:143-144`, 11 `RebuildHoleExposeDie` buildings); after 20 s (`WorkerRespawnDelay`) a worker spawns and rebuilds the building unless the hole is destroyed; a killed worker or rebuild restarts the wait (`RebuildHoleBehavior.cpp:200-335`). Lands in batch A gate A4 (FRC), Zero Hour behaviour. The rebuild is free: money is withdrawn only when `isRebuild` is false (WorkerAIUpdate.cpp:408-416; checked 2026-11-09).

## Minimap (M7.6)

- Free with the Command Center for all three factions for now (Zero Hour differs per faction: USA free, China $500 upgrade, GLA $500 radar van; revisit when those items exist).
- Goes blank at low power until power returns, with an "offline" voice line (ZH Player.cpp:3260-3272).
- Goes blank when the last radar provider is lost or captured; a second provider keeps it (ZH RadarUpgrade.cpp:72-120, Player.cpp:3160-3200).

## Bots (M8)

- Start from Zero Hour's behaviour (enemy choice AISkirmishPlayer.cpp:485-563, target scores AI.cpp:683-720, wave timing), then develop Wargrid's own, better rules: bot intelligence should be unique and really good at this game; moving far from Zero Hour parity is fine for bots. Sources the user collected: docs/reference/fair-bots-research.md.
- A losing bot never gives up; it rebuilds lost base buildings (ZH RebuildDelayTimeSeconds = 30).

## Unit avoidance: behaviour

Zero Hour defaults unless noted. Paths are under `GeneralsMD/Code/GameEngine/` (AIPathfind/AIUpdate/AIStates/AIGroup in `Source/GameLogic/AI/` or `Source/GameLogic/Object/Update/`).

- A standing friend on the route steps aside; busy units (shooting, building, using an ability) do not (AIPathfind.cpp:6306-6316, 10112-10187, 10166-10178).
- Head-on deadlock: the unit with lower right of way sidesteps a cell or two, then both continue (AIUpdate.cpp:1521-1535, AIPathfind.cpp:10195-10360).
- Right of way: dozers/builders over everyone, vehicles over infantry, then the unit in front, then a fixed tie-break (AIUpdate.cpp:1215-1253).
- Infantry pass through all infantry; only vehicles block them (AIPathfind.h:51, AIUpdate.cpp:1332-1338). Refines the 2026-11-07 "units go around each other": vehicles stay solid.
- Last resort: two vehicles still blocking each other pass through after about 5 s (ZH: crossing/opposite units after 1 s, AIUpdate.cpp:1355-1362; user chose 5 s so units mostly go around).
- Supply trucks on a supply run drive through all units, others yield to them, as Zero Hour (AIStates.cpp:6170, AIUpdate.cpp:1445). Supersedes "trucks included" of 2026-11-07.
- Tanks, trucks and dozers crush ordinary enemy infantry they drive over (not heroes, never allies), so those soldiers never block vehicles (SquishCollide.cpp:97-131; crusher levels in retail INI).
- Re-route: at once if the blocker stands still, otherwise after 2 s blocked (AIUpdate.cpp:1511-1519, AIStates.cpp:1821).
- Standing units are walls to enemies; enemies are never asked to step aside (AIPathfind.cpp:6265-6270, 10156).
- A unit that is shooting holds its spot; the friend goes around (AIPathfind.cpp:10166-10171).
- Factory exit: friends at the door step aside, but the new unit stays solid (ZH instead lets it drive through for up to 10 s, AIUpdate.cpp:1698-1708).
- Long group moves travel as a column on one shared route, infantry 3 wide and vehicles 2 wide, each unit at its own speed (AIGroup.cpp:528-638).
- A unit that stepped aside stays there; it does not walk back (inferred from AIStateMachine.h:185-186).
- A fast unit behind a slower friend slows and follows, then tries a way past after about 2 s (AIUpdate.cpp:1258-1292, AIStates.cpp:1821).
- "Keep formation" command (ZH Ctrl+F): later, with the M7.6 HUD, not in the avoidance milestone.
- Aircraft do not take part in avoidance; ground units only.

Follow-up after the avoidance spike (user, 2026-11-09 evening; open questions from the spike note on `spike-avoidance` (since archived as tag `archive/spike-avoidance`), `docs/reference/unit-avoidance-spike.md`):
- A unit within one cell of its destination ignores blockers and squeezes in; overlaps there are spread out afterwards (Zero Hour default, AIUpdate.cpp:1303-1311).
- Each unit keeps its own reserved destination cell (today's rule) together with the squeeze-in rule; if packed moves still cannot finish within the cost cap, OpenRA-style "stop near enough when close and blocked" is the allowed fallback (user asked for its trade-offs first: cheaper, no fight for the last cells, but irregular end positions and a tail that can stop short).
- The +0.5 ms cost cap applies to every 300-unit row, the all-infantry horde row included.
  - That means all six rows (docks included; "five" was a slip, user, 2026-11-10): HEADLESS movement open and dense, docks, COMBAT open and dense (150 v 150), and COMBAT hordes300.
  - A miss on COMBAT open or dense counts as a movement-row miss for the near-enough fallback below (user, 2026-11-09).
- The next spike round builds on approach A (Zero Hour-style yielding) and borrows B's "claim the next cell" only where A's retry cost shows up (a hypothesis to test).
- The about-5-s last resort counts "no progress towards the goal", not consecutive blocked ticks, so circling units are caught.
- A move order is never given up because the unit is stuck; it fails only when no path exists (Zero Hour default, AIStates.cpp:1880-1895).
- Speed matching (a fast unit follows a slower friend) is part of the first version, not a follow-up; it is expected to cut A's per-tick retries as well (inferred, not measured).
- Narrow passages are tested twice: a synthetic benchmark layout with a 2-3 cell gap, and the narrowest real passage found on the three converted maps (the spike's Dry Wells "choke" was a 20-cell lane).
- The next round adds a mixed-owner scenario (tanks driving through an enemy infantry blob) so crushing and its cost are measured.
- Per-unit avoidance state goes into the snapshot and state hash already in the next spike round, so its measured cost is honest.
- Existing tests that fail because behaviour changed (G3, P3, S8, BM6 in round 1) are listed with what changed and a proposed rewrite; the user decides per test before the avoidance milestone. The spike does not change them.
- Screenshots colour units by moving group, so crossings and who yielded are visible.
- The overnight run of spike round 2 may open short-lived game windows for screenshots (no sound, closed by the run); this pre-approval covers that run only.
- Round 2 continues on branch `spike-avoidance` (since archived as tag `archive/spike-avoidance`) (worktree `../wargrid-wt-avoid`), rebased onto current `main` first.
- If round 2 still misses the cap: record the exceeded rows and what costs most, never loosen. If the miss is on the movement rows, also measure the near-enough fallback as a separate variant next to the main one and report both; if only the horde row misses, report only (near-enough does not reduce bookkeeping cost). The user decides the next step (revised from "report only" after the user asked why not; 2026-11-09).
- Round 2 is measured natively and in the browser (Firefox web bench, as round 1).
- Steam Deck measurement by the user after round 2, only if round 2 passes the cap on the Mac.

After round 2 (no variant met the cap; user, 2026-11-10):
- Round 3 is a cost experiment on R1, no rule changes: trim the cheap path, merge the per-class grid fills, skip the grid for all-infantry, re-measure against r0 in the same interleave. Hard stop after one round: if it does not close the gap, the next step is a design brainstorm for a different structure (for example grids only near vehicles), not another experiment.
- Round 3 verdict (user, 2026-11-10, round 2 open question 2): a row passes only if its median-of-3 delta p95 against r0 is at most +0.500 ms; the spread is reported, there is no noise allowance.
- Round 3 also changes the movement benchmark legs so packed moves can finish (round 2 open question 8; user, 2026-11-10). Risk raised before the answer: spreading destinations makes `run_benchmark.sh` pass while the in-game "select 300, click one spot" jam remains. So the new legs apply identically to r0 and the variant, the old packed one-anchor move stays in the jam harness as a reported jam row, r0 is measured on old and new legs so the budget shift is visible, and only on the spike branch (main's benchmark is unchanged).
- Round 3 measures the browser (Firefox Web Bench, a dedicated profile, never the user's own Firefox) only if the native cap passes; otherwise it is skipped and said so (user, 2026-11-10, round 2 open question 13).

After round 3 (brainstorm; user, 2026-11-10; round 3 missed the cap on one row and packed moves still jam):
- The user asked what Zero Hour, OpenRA and Recoil do when there is no room. Two independent source readings (main session and a subagent; notes outside the repo in `~/projects/wargrid-overnight-work/avoidance/brainstorm/`) agree: all three have a fallback and none relies on hard blocking alone; Zero Hour lays goals out so units rarely have to pass a standing one (`AIGroup.cpp:480-514`, `:990-1012`, `:1696-1700`), while Wargrid hands goal cells out by unit id (`destination_allocation.gd`).
- Next is a spike, not a milestone (user): first Zero Hour's goal layout, then a no-room fallback (goal swap with a standing friend), then a small slice of column moves to get a feeling for them. Draft plan: [avoidance round 4](../superpowers/plans/2026-11-10-avoidance-round4-spike.md); not approved yet, and open to change from the subagent's findings (user).
- (Not built: round 4 was narrowed to `s1` and `s3`, user 2026-11-10.) Added from the subagent's reading, as a measured variant only: crossing movers pass through each other after 1 s, Zero Hour's rule (`AIUpdate.cpp:1355-1362`). It contradicts the "about 5 s" answer above for that case; **not decided**, the user rules after the results.
- Column moves make a group long and thin, so the front arrives well before the tail (Zero Hour has the same trait); the user judges that by seeing it.
- Friend's playtest (competitive RTS experience, reported by the user 2026-11-10, in substance): the pathfinding grid looks as coarse as the building grid, and units "move strangely, probably because there is no 360° movement". Checked: routes use four directions on the same cell grid that buildings block (`grid_navigation.gd:19-24` at `2f3bb01`), one cell is 25 Zero Hour world units; Zero Hour paths on 10-unit cells and smooths the path (`AIPathfind.h:439`, `AIPathfind.cpp:474`). Movement in any direction is an **open design question**, to be asked before the avoidance milestone because the blocking rules depend on it; round 4 only shows an eight-direction probe.
- **Decided (user, 2026-11-10):** units path on a finer grid than buildings and drive at any angle, as Zero Hour does, "unless there is very good reason not to". Wargrid may use its own method, closer to what modern RTS games do, as long as it feels similar. Design not done yet: grid size, path smoothing method, cost on the browser target. The movement brainstorm must also investigate a navmesh and flow fields (user, 2026-11-10), not only a finer grid with smoothing.

## Movement and pathing (user, 2026-11-10)

Questions and research: [movement and pathing brief](../questions/movement-pathing-brief.md). The decisions that started it (finer grid, any angle, own method allowed, navmesh and flow fields investigated) are under "After round 3" above.

- Priority (user, 2026-11-10): for movement and pathing, units not getting stuck and good performance matter more than exact Zero Hour parity. The method choice and any later trade-off are judged on these two first.
- Base method: measured first (finer grid with smoothing, hand-written navmesh, flow fields; pathing timing spike note `docs/reference/pathing-timing-spike.md` on branch `spike-pathing`, commit `70026c5`), then **chosen provisionally (user, 2026-11-10, questionnaire after the art lab; the user was unsure on some items: the movement milestone shows in-game A vs B examples, like the avoidance round 4 feel session and the art lab, before any item is locked)**:
  1. **Rectangle navmesh (B)** as the base method, with the same straightening; the finer grid (A) stays as the reference that B's paths are checked against. The milestone's first task is a moving-units prototype that checks stuck behaviour; if B fails it, fall back to A.
  2. Big group orders: **individual routes first**; shared trunks or flow fields later, only if measured jams or cost need them.
  3. Path budget: **keep 8 route requests per tick** (`simulation.gd:18` at `fdf3e49`) and measure; a Zero Hour style searched-cell cap (`AIPathfind.cpp:1103`) only if measurement shows spikes.
     Superseded: path searches are budgeted by route cells, `PATH_CELLS_PER_TICK = 384` in `56cfcb2` (2026-11-14).
  4. **Three size classes: infantry, vehicle, large**, one mesh per class.
  5. Building placement: **local update** (re-widen and rebuild only the tiles around the building) in the milestone, measured.
  6. Straightening: **body-safe line test** (the unit's full width along the line), because a centre-line test can clip a corner by about half a cell (spike part 7).
  7. **Own navmesh code is acceptable** (rectangle building and incremental updates; the search stays Godot's `AStar2D`).
  8. Determinism: **cross-platform path test early** (fixed scenarios compared across macOS, Linux and Windows CI, like the trace comparison); if paths differ, switch to integer costs in an own search.
  Feel goal (user, 2026-11-10): movement does not have to play exactly like Zero Hour, but like a polished modern RTS. So responsiveness wins over Zero Hour's wave start where they conflict, for example a large order should get every unit moving within a tick or two (today 8 routes per tick means about 1.3 s until the last of 300 units starts).
  Movement lab, the milestone's first task (in the art lab style: `[` `]` question, `Tab` variant, click page), in this order of gameplay impact: (1) route budget per tick (8 vs 32 vs all at once, watching the response to the click and the cost); (2) body-safe vs centre-line straightening (corner hugging, scraping, getting stuck); (3) individual routes vs shared trunk for big orders (broad stream vs column); (4) navmesh vs finer grid path shape. No A/B for the local building update (same paths when correct: proved by a test) or cross-platform determinism (a test).
- Grid size: 2x2 pathing cells per building cell (12.5 Zero Hour units; Zero Hour uses 10, `AIPathfind.h:439`). Ashfall becomes 388x374 cells, so the map cap of 256 per side (`grid_navigation.gd:15` at `2f3bb01`) must rise.
- Turning needs no new decision: units already turn at a per-kind rate, wheeled vehicles only while rolling (`locomotion.gd`), as Zero Hour (retail `locomotor.ini`: `TurnRate`, `MinTurnSpeed`).
- Unit size: **revised (user, 2026-11-10)** to a few size classes, Recoil-style (2 or 3, for example infantry, vehicle, large vehicle; each kind assigned one; one pathing layer per class), after the priority above; soldiers still fit where tanks do not. Superseded: "per unit kind, as Zero Hour" (its width gives 1 to 5 pathing cells across, `AIPathfind.cpp` `getRadiusAndCenter`), chosen earlier the same day. Other games: OpenRA uses whole cells for vehicles and five shared slots for infantry (`mods/ra/rules/world.yaml:15`, `MapGrid.cs:118-124`); Recoil one pathing layer per size class (`QTPFS/PathManager.cpp:397-400`).
- Order: movement and pathing is its own milestone before the unit avoidance milestone; avoidance is then designed on the finished movement model (two trace re-pins accepted).
  - Revised (user, 2026-11-13): movement and avoidance ship as core slices soon and advanced slices later, both on the new movement base ([second pass](#package-review-second-pass-user-2026-11-13-night)).
- The timing spike for the three methods runs right after avoidance round 4, before the art lab: scratch scripts, no simulation change, every row labelled as a GDScript cost to be re-read after the native simulation core spike (a native core could make navmesh or flow fields cheap).
- Feel: units keep Zero Hour's weight (per-kind turn rates, rolling turns for wheels, acceleration and braking); not made snappier.
- Permafrost Engine (`~/projects/permafrost-engine` @ `083a99c`, GPLv3 or later; evaluated read-only 2026-11-10, report `~/projects/wargrid-overnight-work/engines/permafrost-engine.md`): read as a reference only, not used as code, engine or core (C and Python 2.7, x86_64 Linux and Windows only, no WebAssembly, no lockstep, float and threaded movement). **Into the movement or avoidance milestone design (user, 2026-11-10):** moving units never lock grid cells; only stopped units mark cells blocked, with a reference count (`src/navigation/nav_data.h:132-137`); moving units steer around each other with velocity-based avoidance, ClearPath/HRVO (`src/game/clearpath.c:36-41`); waiting units wake when a counter bumps as a cell frees up (`nav_data.h:138-142`). Determinism of the steering maths (square roots, vector maths, no trigonometry) is a design point.
- **Deferred (user, 2026-11-10):** if the native simulation core spike decides on Rust or C++, evaluate Permafrost's chunk flow fields (A* over chunk portals, per-chunk fields cached by chunk, target and layer, a line-of-sight field for straight driving; `src/navigation/a_star.h:128`, `field.c:2186`, `fieldcache.c:61-65`, `field.h:206-214`) against the chosen method; in GDScript one chunk field is estimated at about 55 ms in the browser (inferred).
- Left open on purpose: shared group routes or flow fields for big orders (waits for the round 4 column feel session and the timing spike). Proposed, not decided (technical, measured in the spike): budget path work in searched cells per tick as Zero Hour does (5,000 per frame, `AIPathfind.cpp:1103`) instead of 8 routes per tick; raise the map cap to 512 cells per side.

## Friend's playtest (reported by the user, 2026-11-08)

Reported points, verbatim in substance: units in a building's footprint should move away when it is placed (as the friend remembers Zero Hour); queue buildings with Shift, and which Zero Hour keys to support; a USA bot on Dry Wells built only one Chinook and put its supply depot far from the boxes; defences such as the missile tower can be built anywhere (the friend thinks Zero Hour restricts this, maybe per faction); no way out after "Create match"; do dozers and workers auto-repair structures; the match code should be copy/pastable; can the camera move without arrow keys.

- Launcher, tonight in the converted-maps task (user, 2026-11-08): a Cancel button while waiting for player 2 closes the connection and returns to the launcher; a Copy button next to the shown match code puts it on the clipboard (browser clipboard unverified until tested).
- Bot economy, tonight in the converted-maps task (user, 2026-11-08): collectors per supply center, counting the depot's free one, same at every difficulty: USA 2, China 3, FRC 5 (down from 7), as human players do (Zero Hour's skirmish AI uses 2 + 1 for America and China, aidata.ini ResourceGatherers, AIPlayer.cpp:190-215); per-collector inflow already differs by data (USA helicopter 8 boxes but slow unload, China truck 4 boxes at speed 1.6, FRC laborer 1 box at speed 1.0). Revisit in M8: stronger levels should make increasingly optimal economic decisions. Pins moved by this change may be re-pinned overnight, with old and new values recorded, in their own commit. The depot target ignores small piles and aims at the nearest full dock. The bot's supply-center slot is chosen by the map converter as the open spot nearest the supplies, up to 12 cells from the start (today 16-27 cells from supplies on all three maps). The proper fix comes with M8: the bot chooses its depot site near supplies itself (Zero Hour buildBySupplies/findSupplyCenter); recorded in the blueprint's M8 entry so it is not forgotten.
- Building placement (user, 2026-11-08; Zero Hour behaviour checked in BuildAssistant.cpp:908-1067, which has no distance or ownership check): your own units standing on a placed building's footprint move to the nearest free cell (Zero Hour: friendly units "politely move out of the way", BuildAssistant.cpp:942-943, but it also moves teammates' units and picks a random spot); teammates' units are not moved; an enemy unit on the footprint refuses placement and is highlighted (BuildAssistant.cpp:758-767). No build radius and no defence- or faction-specific placement rule, as Zero Hour: a builder that reaches and sees a spot in the enemy base can build a tower there. Once fog exists (M7.9), placement needs currently visible ground (BuildAssistant.cpp:922-940). A refused placement shows the red ghost, a text reason and the blocking object highlighted (InGameUI.cpp:1478-1500, 4020-4060). Milestone: the move-away belongs with unit avoidance (it reuses step-aside); the visibility rule with M7.9; the blocker highlight with M7.6.

## Controls (friend's playtest; user, 2026-11-08)

Zero Hour's key map is in the retail `EnglishZH.big` `data\english\commandmap.ini` (the `INIZH.big` copy is an empty header). Findings: Shift never queues in Zero Hour (it adds to the selection); waypoints are queued by holding Alt and right-clicking; dozers cannot queue buildings (a new order replaces the old one and the half-built site stays, DozerAIUpdate.cpp:1982-1996).

- Mouse stays StarCraft style (left selects, right orders), with no option to switch to Zero Hour's default left-click orders. A short right-click orders, a right-drag pans the camera, as Zero Hour's "Alternate Mouse Setup" (LookAtXlat.cpp:221-233 starts the scroll regardless of the mouse mode).
- Edge scrolling, also in a window and the browser (Zero Hour: 3 px band, fullscreen only, LookAtXlat.cpp:69, 301).
- Space jumps to the last alert (CommandXlat.cpp:2867-2884); H centres on the Command Center (CommandXlat.cpp:2861).
- Builders queue several buildings with Shift+place; plain placement still replaces (a Wargrid addition: Zero Hour has no building queue).
- Units queue move points with Shift + right-click (Zero Hour: hold Alt).
- Number keys become control groups as in Zero Hour (Ctrl+0-9 make, 0-9 select, Shift adds, Alt centres). With the HUD, building and production are mainly done with the mouse, plus Zero Hour's per-button letter hotkeys, shown on the buttons (the letters come from the localized `generals.csf` `&` markers, not decoded yet). (Superseded 2026-11-13: position keys, see "W, A, S, D are no camera keys" in the HUD v4 answers.)
- No Q (select all) or E (select same type) hotkeys; double-click keeps selecting a type.
- Ctrl + right-click forces an attack, as Zero Hour (retail commandmap BEGIN_FORCEATTACK = Ctrl).
- Period (.) jumps to and selects the next idle builder, as Age of Empires II DE ("Pressing the '.' Key will move you to and select an idle Villager", ageofempires.com Match Goals & Hotkeys, read 2026-11-08; StarCraft II uses F1, Blizzard game guide); comma (,) does the same for idle army units (community guides; not on the official page).
- Camera spots on F1-F8 (Zero Hour SAVE_VIEW/VIEW_VIEW): later. No middle-click zoom reset; the wheel keeps Wargrid's fixed zoom levels.

## Repair (friend's playtest; user, 2026-11-08)

Wargrid has no repair today (`rg -i repair game/scripts`: nothing). All Zero Hour behaviour, retail values identical for the USA dozer, China dozer and GLA worker:

- Idle builders repair damaged own buildings by themselves: after 5 s idle, the nearest damaged own building within 150 Zero Hour units, about 6 Wargrid cells (DozerAIUpdate.cpp:1111-1128; BoredTime 5000, BoredRange 150). Not enemy buildings, full-health ones or ones under construction (ActionManager.cpp:383-433).
- A builder can also be ordered to repair: right-click a damaged own building.
- Rate 2 % of max health per second per builder, free, several builders add up (RepairHealthPercentPerSecond 2 %; DozerAIUpdate.cpp:719, 725-727). Construction does not: several Workers speeding up one build was dropped (user, recorded 2026-11-13), because a second builder is refused for a building another one is actively building, Workers included (`ActionManager::canResumeConstructionOf` and its comment, `ActionManager.cpp:485-489`; `WorkerAIUpdate.cpp:182` runs the Dozer state machine; `DozerAIUpdate.cpp:324`; `GeneralsGameCode` @ `afc2a103f`), and Wargrid has one `builder_id` per building.
- Bot builders use the same scan range as humans (Zero Hour doubles it for bots, aidata.ini AIDozerBoredRadiusModifier 2.0; not copied, fair bots).
- Pins moved by the depot-slot change (Ashfall team match digest, core series, peak units) may also be re-pinned overnight, recorded with old and new values, in their own commit (user, 2026-11-08).

## Simulation core and state digest (user, 2026-11-09 late evening)

Questions from [sim core options](sim-core-options.md) (Q1-Q15) and [state digest research](state-digest-research.md) (Q1-Q8). Own engine is out of scope unless done for fun; C++ in Godot is acceptable; Rust in Godot is the leaning; the browser stays the primary target, a reduced browser mode is only a measured fallback (user).

- Write down the simulation's public interface (commands in, snapshot and events out) as a short note now.
- New tests check the game only through that interface; the 19 existing test files that read internals are not migrated now.
- Replace Godot's `Dictionary.hash()` in the online desync digest with our own hash over every field (one re-pin).
- The hash walks every field automatically with sorted keys (not Zero Hour's hand-written per-class list).
- Hash function: 64-bit FNV-1a with a fold, 16 hex characters on the wire (relay unchanged).
- If the full hash is too slow on a hash tick, spread one hash over the next 30 ticks (desync detected about 1 s later), not Zero Hour's every-100-ticks.
- 0.0 and -0.0 hash the same (as Godot today), so a Python checker can verify the JSON desync dump.
- The new hash ships together with the golden test scenarios: one re-pin.
- A new game version keeps old and new clients apart (the relay already refuses a build mismatch); no protocol bump.
- The CI replay traces switch to the same digest (today a Godot-only SHA-256 over `var_to_bytes`, `test_replay.gd:56` at `2b9fdb6`).
- The simulation performance spike starts with a one-day check that a tiny Rust extension (godot-rust) runs in Firefox on the Steam Deck.
- If native code wins: Rust, with C++ only if Rust fails in the browser.
- Pass line: Rust must show at least 5x after the data hand-off cost. **Superseded 2026-11-10** by the ratio rule in "Native simulation core spike" below (the user called the 5 arbitrary on 2026-11-09).
- If native wins, production also sends the cross-origin isolation headers (needed for any extension in the browser; refines the earlier "test app only").
- Whole simulation port or hot loops first: decided after the spike (the data hand-off cost decides).
- During any port the GDScript simulation stays the reference until the golden scenarios match (the rollback).
- Fixed-point (integer) simulation maths, like OpenRA's 1024 units per cell (`OpenRA.Game/WDist.cs:22`): not now; floats with written determinism rules and a CI check, and switch to integers as part of a Rust port if one happens (one re-pin). User asked for the upsides first (determinism by construction, cross-language for free, simpler hashing).
- Browser fallback trigger (if the browser proves too slow): either skirmish simulation p95 over 10 ms in Firefox on the Steam Deck after the spike's fixes, or frame p95 over 16.7 ms at Low.
- In that fallback the browser defaults to Low graphics; High stays available with a warning (graphics are per player).
- In that fallback the host can pick a lower unit cap per match (a simulation switch, identical for all players).
- No reduced update rate for far-away or idle units until measured (it changes fights).
- Per-match switches travel with the host's match settings in the start message; only the code fingerprint (R1.1) gates rooms.
- Golden scenarios get a horde-style case only when a horde mode is planned.

## Native simulation core spike (user, 2026-11-10 evening)

Interview before the overnight run of the handoff (`native-sim-spike-prompt.txt`, private); evidence in [its verification file](native-sim-spike-verification.md).

- Verdict by the ratio rule (language gain K, hand-off H, effective gain E, template tax T against the need Q), not by "5x"; the old quantity is still reported as E.
- Headroom factor 1.5: the projected gain must reach Q x 1.5 (today 1.45 x 1.5 = 2.18).
- The Rust core is engine-independent as a requirement: it builds and passes its tests with no Godot installed.
- Slices: the horde step and the movement of moving units, ported in parallel (movement is rewritten by the next milestone, which does not matter for ratios).
- Added probe: what it costs to hand 400 unit records from Rust to Godot as today's Dictionary-shaped snapshot against packed number arrays.
- Template tax measured on the simulation benchmark and on the rendered web benchmark.
- Emscripten 3.1.74 is the main version (documented by godot-rust); 4.0.20, the engine's own, gets a comparison row.
- Linux x86-64 binaries are built in a container on the Mac; nothing is installed on the Deck beyond one folder.
- The user sets up the Deck (Desktop Mode, mains power, no sleep) before starting; without it the run continues on the Mac and the outcome is at most CONDITIONAL GO.
- If the Deck does not work during the night: "run the stuff on the mac and follow your best judgement" (late evening, after the Deck preflight passed: Desktop Mode, mains, no screen-off, no lock, "when inactive: do nothing").
- Overnight a stop condition takes its written default and the run continues; only push, deploy and loosening a budget or pin are never defaulted.
- Local commits on `spike-native-sim` are pre-authorized; no push, PR or merge.
- Models: Sonnet coordinator; Opus 5.5 and Sonnet 5.5 subagents by difficulty (the plan names one per task).
- If the run is not finished in the morning it keeps going; the user checks in.
- One phone notification, when the report is done or nothing can continue.
- Browser windows on the Mac and on the Deck are allowed during this run (user: "fine to spawn windows, play sounds, run benchmarks, launch browsers").
- Coordinator calls (not the user's, change if wanted): Vivaldi is the Chromium browser on the Mac; no C++ fallback is built at night (a morning decision if Rust fails in a browser); parallel code tasks get their own task worktree and branch, and their commits reach `spike-native-sim` by `git cherry-pick`, because `git merge` asks for approval and a night session denies what asks.


## Turret aiming (user, 2026-11-10; [impact note](turret-aiming.md))

- A tank's turret must point at its target before it fires: it turns at its rate and fires once aligned (Zero Hour default, TurretAI.cpp:1169-1199). Replaces "firing ignores heading" (blueprint M6).
- It lands in ground batch A, together with travelling shells and minimum range, so one re-pin covers all of them. Until then turrets are drawing only (the art lab uses that stand-in).
- Soldiers (no turret) turn their whole body to within about 2 degrees of the target before firing, at their turn rate (Zero Hour default, AIStates.cpp:5051-5072; at most about 0.36 s).
- Each turreted kind keeps its own Zero Hour turret rate (Crusader 180, BattleMaster 120, Scorpion 100, Technical 240 deg/s; table in the impact note). China/FRC kind mappings are inferred from display names: re-check with `tools/zh_ini.py` at batch A planning.
- After losing its target a turret holds for `RecenterTime` (2 s; Humvee and Scorpion 5 s), then turns back to face forward (Zero Hour default, TurretAI.cpp:200, :1439).
- Turreted units fire while driving at whatever is in range once their turret is aligned; units without a turret still stop to fire (Zero Hour: the turret's idle state picks targets on its own timer, TurretAI.cpp:879-900, :1306-1327; `getNextMoodTarget` has no movement check, AIUpdate.cpp:4495; source reading, not every guard traced). Check each unit's `AutoAcquireEnemiesWhenIdle` with `tools/zh_ini.py` at batch A planning.

## Performance next (user, 2026-11-11)

Asked one at a time after the native sim spike; analysis and experiments in [performance next](performance-next.md).

- **Goal row:** a 210-unit 3v3 must run smoothly in Firefox on the Steam Deck. 400 units fighting at once (hordes300) stays a reported stress row, not the goal. Budgets, F and gates in the [ledger](performance.md) are unchanged by this answer.
- **Motive:** no performance problem is felt in play. All playtesters have gaming PCs; no low-end tester exists yet. The work is driven by the ledger, a possible horde mode later, and fixing architectural base issues now so later work is easier.
- **Horde mode size:** 1,000 enemies "for now". Not thought through; a spike comes first so the user can see whether the mode makes sense. The horde spike is approved (benchmark, then a playable throwaway scene).
- **Threads:** a threaded browser build may send the cross-origin isolation headers in production if the experiment shows a clear win (replaces "test app only" for that case). The user still wants threads together with Godot's "Separate" render thread measured (asked 2026-11-09 as perf question Q11, never run).
- **Tick rate:** split rates. Movement and firing stay at 30 per second; unit decisions may run less often, staggered across units. Asked first how modern RTS games do it (StarCraft II 22.4, OpenRA 25, Recoil and Zero Hour 30, Permafrost movement 20 and combat 10; sources in the note).
- **Order:** experiments first (speed-built web template, simulation on a thread, packed-array horde spike), then decide the data layout, before the movement and pathing milestone starts.
- **Budgets:** may be re-derived from a new structure (simulation on its own thread or frame) as an explicit proposal with measurements and a ledger row for the user's approval; nothing is loosened silently.
- **Measuring host:** the Mac mini; the Steam Deck gets a break. Windows and non-headless runs on the Mac mini were approved for 2026-11-11 while the user was away.
- **Working style (user):** other engines' sources (OpenRA, Recoil, Permafrost) are one input, not the only one: "we have looked at the other engines before and not fixed our own engine so far".

## After performance next (user, 2026-11-11 evening)

- Interpolation rework (presentation only, folds in T4b, changes WB18's golden batch by design, needs a rendered A/B): before the movement milestone.
- Packed-array storage for per-unit simulation state: inside the movement milestone, not as its own refactor task; after the golden scenarios plan.
- Test app: final tree, single-threaded (deployed 2026-11-11 as fly release v11 of wargrid-web-test); the threaded build with isolation headers stays in `~/projects/wargrid-perf-work/threaded-deploy/`.
- Next run to start: the golden scenarios plan ([plan](../superpowers/plans/2026-11-09-state-digest-golden-scenarios.md)).
- Worker thread for the simulation: the user wants to pursue it ("unless you tell me it is not worth it"); design in [worker thread design](../superpowers/specs/2026-11-12-worker-thread-design.md), stage 1 (single-threaded `SimPump` boundary) first, the thread itself after a browser measurement.
- Order of the next work (user agreed, 2026-11-11): 1 golden scenarios, 2 interpolation rework, 3 worker thread stage 1 (`SimPump` boundary), 4 the worker thread itself only if a browser measurement shows a main-thread win. Each is started by the user explicitly.

## Worker-thread experiment preparation (user, 2026-11-14)

- First deliverable: a scratch experiment with measurements, not a production `SimPump` implementation. Architecture reference: [worker thread design](../superpowers/specs/2026-11-12-worker-thread-design.md).
- Base: One controller after integration, not its unmerged branch.
- Overnight scope: headless checks. Rendered browser measurements remain an attended follow-up; headless results alone do not establish the design's browser performance go/no-go.
- These choices define preparation scope; implementation still requires an explicit start.
- Second round (user, 2026-11-14): Flatter worst ticks first; the spike goes at the end of the night lane. A Safari and Chromium check of a threaded export comes first, attended. Thin scope: a scratch worker driver in the real match scene, a headless digest check, threaded exports built overnight, plus one fault probe (a script error in the worker fails loudly, no hang); the full reader audit and other fault probes only after a go. Lever A1 (step and hand-off in separate frames, no threads) is a third arm in the browser A/B. Go rule: a gain above twice the A/A spread on skirmish3v3 and the team match against the better of current `main` and A1, no worse frame tails; hordes300 reported as stress, outside the rule.
- Third round (user, 2026-11-15): the spike moves to next in the night lane. A third outcome besides go and drop: **park**, when skirmish3v3 and the team match miss the go rule but hordes300 or the late-game 3v3 canary show a gain above twice the A/A spread; they stand in for the simulation cost later packages add (P5 routes, P6 avoidance, fog, the batches), with no projected numbers. A parked experiment is re-run on the newer tree at the P6 and fog of war gates. The results also give the hand-over cost per unit (copy time over unit count at the workloads' unit counts), so a park predicts how the tax grows toward the 210-unit target. A read-only reader inventory made before the go is kept as input for the plan (user, 2026-11-15), although the second round put the full reader audit after a go; the thin scope stays.

## Main branch audit (user, 2026-11-11 night)

Answers to an outside audit of `main` at `ec78012` (audit and fix list kept outside the repo in `~/projects/wargrid-overnight-work/audit-2026-11-11/`). Fixes applied the same night on branch `verify/2026-11-11`: WB18 made platform-stable, CI check in kickoff and wrap-up, web desync download, lockstep queue bound, `chases` in the snapshot, release actions pinned by SHA.

- **Golden order (changes "After performance next" item 1):** pin as few new golden digests as possible until the movement milestone has landed; the golden scenarios plan moves after movement. The snapshot restore round-trip test comes with the movement milestone's unit schema, not before.
- **Presentation tests:** no byte-exact goldens over drawn geometry; use counts, summed coordinates with a tolerance and colour digests (as WB18 now does).
- **Reference-trace parity:** a gate only for units that change locomotion feel; otherwise a tool used when a unit feels wrong.
- **Design questions:** research only for the next one or two milestone packages.
- **Bot memory:** stays outside the snapshot while each netplay client runs only its own seat's bot; revisit when M9 bot takeover runs bots on every client.
- **Relay Origin check:** skipped for now (friends only); revisit in M9.
- **Fuzz and invariant test:** before the movement milestone. **One targetability predicate:** before ground batch A. **Controller chain flattening:** with the controls task, together with the `SimPump` seam.
- **Performance:** now a `BUDGET EXCEEDED` summary line and a report-only worst-tick line; the forward budget per unbuilt system after measuring the browser against native on the team match (desktop-only 3v3 is decided from that measurement); a report-only late-game canary before the movement design.
- **Roadmap:** a thin playable slice (controls task, minimal real HUD, order acknowledgement sound, regular 1v1 playtests) directly after the movement milestone; fog (M7.9) before ground batch A; the roster stays at four units per faction until three recorded 1v1 matches are reviewed (dropped 2026-11-20, see [Fun-first reorder](#fun-first-reorder-user-2026-11-20)).
- **Unit autonomy (human vs AI behaviour):** decided at the M8 design, leaning toward a per-unit stance; count "units just stood there" and "ran off" remarks in playtests first.
- **Documentation:** `docs/ARCHITECTURE.md`; a `docs/STATUS.md` that replaces the status bullets in the development notes' Start here; symbols instead of line numbers in living documents; a short table at the head of the performance ledger. Logs are not moved.
- **README:** current screenshot and a short fight clip (needs a window: ask first), remove "placeholder shapes for now", CI badge once `main` is green, three lines on what Wargrid does differently. Align `AGENTS.md` with the README's "inspired by" wording; open item: a qualified opinion on deriving the roster's numbers from retail data before wider distribution.
- **Next (user):** overhaul milestone planning into smaller packages that each give players a meaningful increment and can be shipped and playtested on their own, plus tooling that focuses playtests on the current aspects and makes feedback easy, clear and directed. Starts right after the audit batch, with brainstorming.

## Planning overhaul: packages and playtest tooling (user, 2026-11-11 night)

- **Feedback moments:** both mid-match and afterwards: a quick in-match marker plus a short after-match form that shows the markers again.
- **Players:** mostly the user alone; a friend joins only for online parts.
- **Playtest length per package:** 15 to 20 minutes, one or two matches.
- **Cadence:** a new package every 2 to 3 days.
- **Package rule:** mostly every package changes something the player can feel in a match; a pure engine package is allowed now and then, without a playtest.
- **Big changes (movement, avoidance):** ship behind a toggle, old and new side by side in the build, flipped with a key like the art lab, before the new one becomes the default.
- **Where packages go:** every package to the test app (`wargrid-web-test`); a public release bundles a week's packages. (Superseded in practice: a release goes out when the owner asks for it, see `AGENTS.md` "Reference handling and Git"; the [fun-first reorder design](../superpowers/specs/2026-11-20-fun-first-reorder-design.md) of 2026-11-20 plans one release after P15.)
- **Playtest findings:** a problem in what the package was about is fixed before the next package; other findings go on a list that orders later packages.
- **In-match marker:** one key (for example F2) opens a quick note, Good / Bad / Confusing plus an optional line of text, pausing offline; it saves tick, camera spot, selection and a screenshot.
- **Focus:** the launcher shows a card per build (what is new, what to try); in a match a toggleable checklist ticks items off as they are done.
- **After-match form:** in the game, shown after the match: three to five rating questions about the package's focus, and the session's markers listed again to comment on; works in the browser and on desktop.
- **Hand-off:** one file per session, saved on desktop and downloaded in the browser (the desync report's download path); the user drops it in a folder the agent reads.
- **First package:** the playtest helper (marker key, focus card, checklist, after-match form, session file).
- **Open playtest backlog** (M7 FRC checks, art-lab defaults never seen in a match, M6 fixes checked headless only): three 15-minute focus cards, one per area, played with the helper.
- **Focus cards:** the agent drafts each from the package plan; the user approves it with the plan and may edit it before playing.
- **Re-plan depth:** the next five packages in detail (about two weeks), the rest of blueprint §7 re-cut roughly, re-planned as playtests come in.
- **Order (replaces "playable slice directly after the movement milestone" above):** interleave: playtest helper, camera controls, movement part 1 behind a toggle, order controls (control groups, Shift-queue, acknowledgement sound), movement part 2, and so on.
- **Engine-only audit items** (fuzz test, `BUDGET EXCEEDED` line, browser against native measurement): riders, one small item per package next to its player change.
- **Naming:** P1, P2, ... with a player-facing name (for example "P3 Camera that follows you"), tracked in `docs/STATUS.md`; M-numbers stay for history.
- **Helper scope:** on by default in the test app and dev builds; off in public releases unless switched on in the settings, so friends can send session files too.
- **Session file contents:** the match's command log (so the agent replays the match headless and jumps to each marker's tick), the notes, answers, build id, map and seed, and each marker's screenshot as a small JPG (about 640 px wide) inside the one file.
- **Plan home:** `docs/packages.md` (next five packages in detail, the rest rough); blueprint §7 links to it and keeps design scope; `docs/STATUS.md` shows state.
- **Session inbox:** `~/projects/wargrid-playtests/`, outside the public repository; the agent reads new files at kickoff.
- **Earlier order kept:** the interpolation rework becomes its own package ("Smooth motion", P4) before movement (P5); the `SimPump` seam goes with controller flattening in the HUD packages; writing the movement design is P3's rider.
- **Session:** one sitting; one file holds every match of the sitting; a short marker review after each match, the focus questions once when the session ends.
- **First plan covers:** `docs/packages.md`, `docs/STATUS.md` and the blueprint §7 link; P1 with its rider; all three backlog focus cards. Only card 1 blocks P2; findings from cards 2 and 3 go on the list unless they block play. Design: [packages and playtest helper](../superpowers/specs/2026-11-11-packages-and-playtest-helper-design.md).

## Dock-hold experiment (user, 2026-11-12)

Evidence: [dock-hold experiment](dock-hold-experiment.md).

- **Dock model:** adopt neither split nor queue yet; measure option C next (one pile lock per credit for every collector, rest of the stand unlocked), with a per-phase breakdown for the unexplained FRC 7-worker loss and the saturation and payback metrics.
- **Gated multi-collector targets:** change them (steady window, re-measured values) together with the change that adopts a dock model, not before.
- **Code location:** harness tooling and the note on `main`; the split and queue variants stay on the local branch `dock-hold` as evidence.

## Dock option C follow-up (user, 2026-11-12 night)

Answers to the open points of the [dock-hold note](dock-hold-experiment.md#option-c-and-saturation-2026-11-12):

- **Dock model:** none chosen yet; the frc7 shortfall is investigated first, because it decides whether any dock rebuild pays (c1 18 of 22 rows, split 17, hold 16, c2 15).
- **USA 2-Chinook overshoot:** up to +5 % above Zero Hour is acceptable (c1's usa2 far +4.3 % steady is inside).
- **frc7 shortfall** (Wargrid loses 14.4 % against the pile bound, Zero Hour about 7 %): one small evidence-only investigation: phase breakdown at n = 1 and n = 7 on both sides, the gap between a pile release and the next grant, and the far-depot cycle length.
- **Economy metrics:** saturated income per dock site with spend to 90 %, and marginal income with payback, become standing report rows (cap, n90, spend90 per curve, payback only up to n90, a flag when a pile empties); the basket metric waits until a basket is chosen.
- **Branch `dock-hold`:** stays local; nothing is cherry-picked or pushed until a dock decision.
- **c1 and c2 in CI:** run only when named (`WARGRID_DOCK_MODELS`); the default suite runs hold, split and queue.

## frc7 gap follow-up (user, 2026-11-12 night)

Answers after the [frc7 gap measurement](dock-hold-experiment.md#frc7-gap-measurement-2026-11-12) (one extra cell walked per trip with several workers; no dock lock rule touches it):

- **Dock model:** c1 is chosen for a clean rebuild (one pile throughput rule, 184 ticks per 300 credits; usa2 far +4.3 % is inside the +5 % allowance). Order: the dock rebuild comes before the movement fix, so FRC income leaves hold's cap (frc7 close 1590 against Zero Hour's 2850) without waiting for it.
- **Release first:** release 0.11.0 before any of this, so the live site gets the new graphics (top priority).
- **Then:** the c1 rebuild plan (Opus-written), then its run; frc7 close and far rows stay reported, not judged, because the movement fix will lift them about 8 %. The evidence-only spike on the rule behind the extra cell (trace one leaving worker's cells against the standing workers' cells, then the route, arrival-cell and exit-cell code) runs after it or in a second worktree.
- **Start-dependent n = 7 rates** (split sweep 2385 against opening 2625; Zero Hour 30 apart): a caveat in the note for now; revisited after the movement fix.
- **Zero Hour far opening:** three new games approved and run (`open_worker_u3125_x7`, 3 of 3).

## Netplay reference review (user, 2026-11-13)

Evidence: [netplay reference review](netplay-reference-review.md). Placements: Relay guards and Adaptive input delay in the rough rest of [packages](../packages.md), the deploy wait as a rider on Is Wargrid healthy, the rest in [blueprint §7 M9](../blueprint.md#m9--3v3-online), the M7.9 fog section (map hacking) and Later; snapshot rejoin answers [dropped players](../questions/next-m9-drops.md) Q11.

- **Anti-cheat without a server simulation:** the Relay guards package covers what a relay can see (lead bound, hash comparison, later the byte budget). Map hacking cannot be stopped in lockstep, because every client holds the full state; accepted for friends' matches, revisit at fog (M7.9) if matches become public. A server-authoritative simulation stays rejected.
- **Metrics:** both. Relay `/metrics` into fly's hosted Grafana stays the Is Wargrid healthy package (live health); `MATCH END` log fields carry the per-match detail (frame bytes, desync groups). The 2026-11-08 removal of Prometheus does not block that package.
- **Hidden browser tab:** observe it at the next browser playtest (hide the tab 3, 8 and 15 s in Firefox, Chrome and Safari; note the time to stall and to `left`) before designing anything for it.
- **Rejected or deferred (agreed with the review's §10):** a second transport for native clients (UDP or ENet, QUIC, WebTransport, WebRTC) is rejected, revisited only if the M9 burst-loss scenario shows stalls that redundancy would remove; a server-authoritative simulation is rejected, lockstep stays; relay-side tick stamping (OpenRA) and a relay clock that never waits (Recoil) are rejected for now, adaptive delay goes in-band (Warzone 2100); binary encoding instead of JSON is deferred, the fallback if fewer frames per second (M9 relay CPU item) is not enough.
- **Also deferred or skipped:** an external store such as Redis for room state (deferred; clients already hold the same data, so it is not the first availability option); per-subsystem sync hash rings in the running game (deferred until a desync does not reproduce on command-log replay); an Origin check on the WebSocket upgrade (skipped; nothing to steal, native clients send no Origin, the M9 lobby tickets are the gate).

## Simulation reference review (user, 2026-11-13)

Evidence: [simulation reference review](simulation-reference-review.md). Packages: Sim quick wins and Flatter worst ticks in the rough rest of [packages](../packages.md).

- **Movement design inputs** (for the movement milestone design, P3's rider; built in P5): path delivery is deferred and deterministic: a request at tick T gets its route at T+1 at the earliest, served in (request tick, unit id) order under a budget of searched nodes (a started search finishes; no new one starts once the budget is spent); search inputs stay frozen until delivery, and undelivered routes are simulation state in the snapshot. The search over the rectangle navmesh ([Movement and pathing](#movement-and-pathing-user-2026-11-10)) becomes Wargrid's own typed GDScript with an explicit tie-break (f, then g, then node index), replacing item 7's `AStar2D` search, whose tie-breaks are Godot's and unread, if it is fast enough: the P5 plan measures it first (review X3: the pathing spike's 200 pairs against `AStar2D` on the same mesh). Group orders share one search per (goal, size class, tick), dropped at the end of the tick, so who shares depends only on (goal, size class, tick, request order). Mesh updates when buildings land are capped per tick.
- **Avoidance design inputs** (for the avoidance milestone): moving units are soft (they push and are pushed, with pressure damping so crowds settle), parked units block their cell for search and movers, waiting units wake when a cell frees; each unit sums the pushes on itself so the result does not depend on iteration order. The neighbour query comes from one packed per-tick index (review X5: packed rebuild against incremental against today's grid). Hard cell occupancy for movers (OpenRA) matches the avoidance spike rules that jammed packed moves.
- **Split rates scope** (refines the [split rates decision](#performance-next-user-2026-11-11)): slower cadence applies to target rescans, retaliation joins and return-home scans; keeping the current target (lookup, hostility, range, engage or chase) stays per tick, because it decides how fast a unit reacts. The per-unit cost is expected to fall from packed storage, not from cadence.
- **Browser digests (review X7):** the golden scenarios run in the Firefox web bench and their digest lines are compared with native, as part of the golden scenarios work after the movement milestone; a CI job later only if cheap.
- **Rejected (agreed with the review's §8, among them):** fixed-point maths now (the 2026-11-09 decision stands: only with a native port); an ECS or component framework (packed columns per system instead); parallel work inside a tick (the compute-then-apply-in-order shape stays for kernels); a lower global simulation rate; GPU movement; path caches kept across ticks; hard cell occupancy for movers; a bot thread with a state copy; a whole port to Rust or C++ now (the native spike's conditional verdict is unchanged); a `streflop`-style libm (nothing to fix: only `sqrt` is allowed); diff-based range queries everywhere.

## Package review (user, 2026-11-13)

Questionnaire over the packages after two days of additions; result in [packages](../packages.md).

- **c1 dock rebuild:** tracked as package P1.1 "Laborers that pay" before P2, without renumbering P2 to P5; its card is a replay of card 1 (`p1-frc-economy`); F2 (Laborer back pack) rides on it.
- **P2 scope:** widened with menu quick wins (including the F5 paste fix) and F1 (scale legend), because the order sound alone is thin for a session.
- **P5:** P3's rider, the movement design, ends with movement cut into packages of 2 to 3 days each; P5 is the first of them.
- **Canary:** the late-game 3v3 canary and the recorded playtest match row move from P5 to P2's rider, so they feed the movement design (the audit answer wanted the canary before that design).
- **Engine packages:** a night lane: headless, unattended, no focus card, at most one between two day packages. Order: Sim quick wins, Flatter worst ticks, Relay guards, Adaptive input delay.
- **Adaptive input delay:** if a measured gain adopts it, one online session with a friend before it becomes the default; P1's card 2 is played in that session.
- **Card 3:** played soon in a free sitting on 0.11.0 with the helper switched on.
- **Roadmap page:** `docs/packages.md` becomes the one-screen "what comes when" page (now, day lane, night lane, later); scope stays in the blueprint and the reviews.
- **Blueprint:** a small pass later in its own session: take order and status out of §7 (they live in packages and STATUS) and check every done or not-done claim against its evidence; no full renumbering.
- **README roadmap** (branch `spike-visualization`): kept next to packages; its check is re-keyed from blueprint §7 headings to package names and its rows refreshed, merged in its own session after this one.

## Package review, second pass (user, 2026-11-13 night)

Questionnaire over the packages after the HUD v4 and map art additions; result in [packages](../packages.md) and [STATUS](../STATUS.md#packages).

- **P2.3 HUD core splits into two day packages** (user, 2026-11-13): P2.3a "See your selection" (flat dark theme and Inter (Public Sans since 2026-11-14), top strip, selection panel, refusal line, owner colour, stretch aspect `expand` and edge anchoring: everything P2.5 needs) and P2.3b "Build from the dock" (build and production grid with position keys, queue, forecast and shortfall card, Unload, key on every button, Controls list in the Esc menu). P2.5 needs P2.3a only; P3's edge scrolling is built against P2.3a's dock.
- **Controller flattening (FIX-6) becomes its own night package, "One controller", before P2.3a** (user, 2026-11-13): night 2 after Tighter gates; the later night packages move down one. The `SimPump` seam stays in Later 3, which changes "the `SimPump` seam goes with controller flattening" from the [planning overhaul](#planning-overhaul-packages-and-playtest-tooling-user-2026-11-11-night).
- **The movement design moves from P3's rider to P2.1's** (user, 2026-11-13), written during the launcher days so P5 can be planned when its turn comes; P3 has no rider. Day lane order unchanged.
- **Gates of P2.3a and P2.3b:** a rendered benchmark row with the HUD in the scene and a 120-unit selection (user, 2026-11-13).
- **P2.1 keeps the Fullscreen setting; stretch aspect `expand`, HUD anchoring and the non-16:9 layout test move to P2.3a** (user, 2026-11-13), because anchoring today's status line would be thrown away. `expand` shows more map on a wide screen, which is a vision edge online and a draw cost the 1280x720 benchmark misses, so P2.3a also gets a rendered row at a wide window size.
- **Hello deadline and unstarted-lobby expiry move from Relay guards into P2.2 Quick rematch** (user, 2026-11-13): P2.2 lets a lobby wait minutes, so the cap on that wait ships with it. Relay guards keeps the lead bound, the relay hash comparison, the per-IP limits, the `MATCH END` byte fields and the `WebSocketPeer` rider.
- **The web hotkey check moves to order controls as its first step** (user, 2026-11-13): which decided keys a browser takes before the game ([F10](../STATUS.md#findings-list)); P3 checks Space itself. The only check left before the P2.3 designs is whether tabular numbers render in the web build; the glyph silhouettes were checked in a window inside the [map art spike](#map-art-faction-shapes-m75-user-2026-11-13).
- **HUD glyphs come after P2.6** (user, 2026-11-13): in the windowed check Vehicle Factory and Headquarters were the same rhombus until the faction bodies exist.
- **Order controls gains** the comma key for the next idle army unit, the control-group row and the idle-builder button (user, 2026-11-13), so each HUD Full item lands with its control.
- **Later 3 is renamed** (user, 2026-11-13): it holds the minimap rectangle, the base-under-attack alert and the `SimPump` seam, no longer a "minimal real HUD" and no longer FIX-6.
- **Findings list destinations** (user, 2026-11-13): budget rows exceeded go to Sim quick wins and Flatter worst ticks; F10 to order controls' hotkey check; air collector full load, F8, F9 and the repeat friend match are parked.
- The names "See your selection", "Build from the dock", "One controller" and "Minimap and attack alerts" are proposed (agent, 2026-11-13) per the [wording rule](../roadmap-wording.md).

Movement and avoidance, same questionnaire (user, 2026-11-13):
- **Core slices soon, advanced slices later, both on the new movement base.** Avoidance is not built on today's grid, because the new base changes the cell model: moving units lock no cells. This revises the order "movement and pathing is its own milestone before the unit avoidance milestone" ([movement and pathing](#movement-and-pathing-user-2026-11-10)).
- **Core movement** (day package P5, replacing "Smarter paths (toggle)"): the provisional base method in minimal form (rectangle navmesh B, the finer grid A as reference and as fallback if B fails the stuck check), individual routes, body-safe straightening, moving units never lock cells (only stopped units, reference-counted, the Permafrost rule above), behind a toggle key. First step: the seeded fuzz and invariant test, moved from P4's rider. The movement lab is reduced to what core needs: navmesh against finer-grid path shape, body-safe against centre-line straightening. The cross-platform path determinism test comes early (item 8 of the 2026-11-10 list).
- **Core avoidance** (day package P6, after core movement): moving units yield and steer around each other, starting from the avoidance spike's Zero Hour style yielding (approach A, branch `spike-avoidance` (since archived as tag `archive/spike-avoidance`), `docs/reference/unit-avoidance-spike.md` there), behind a toggle key; cost cap as in [unit avoidance: scope](#unit-avoidance-scope) (about 0.5 ms per tick on the 300-unit benchmark).
- **Advanced slices, later packages:** three size classes, local navmesh updates on building placement, the route budget per tick (8 against 32 against all, or a searched-cell cap), shared trunks or flow fields for big orders, formations and keep formation; arrival spreading, crusher rules, the open questions of avoidance round 2, soft movers. Each toggle becomes the default with one trace re-pin, so the "two trace re-pins accepted" count stands (one for movement, one for avoidance).
- **Day lane order:** P2.3b, core movement, P2.4, core avoidance, P2.5, P2.6, then P3 camera and P4 smooth motion. P4 stays its own package after P3.
- **The movement design** (P2.1's rider) designs the core movement and core avoidance packages and cuts the advanced ones into packages.
- **Golden scenarios** stay after movement: after the advanced movement packages make its toggle the default.
- The names "Units that find their way", "Units that make room", "Smoother big moves" and "Crowds that sort themselves" are proposed (agent, 2026-11-13).

Answers to the contradictions found while placing these (user, 2026-11-13):
- **P6 starts from soft movers** (user, 2026-11-13): moving units push and are pushed, with pressure damping, and parked units block their cell, as in the [simulation review answers](#simulation-reference-review-user-2026-11-13). Approach A (yielding) stays a reference only. Pressure tuning, crusher rules and the round 2 questions stay in advanced avoidance. Replaces "starting from approach A" above.
- **The path budget goes into P5** (user, 2026-11-13): deferred path delivery under a searched-node budget, as the simulation review answers placed it, because a big order must get every unit moving within a tick or two. The 2026-11-10 lab's "8 against 32 against all" comparison moves into P5's lab as the budget size check (response to the click against cost). Shared group searches and trunks or flow fields stay advanced. Replaces the route budget in the advanced list above.
- **P6 keeps the 0.5 ms per tick cap** (user, 2026-11-13): its design measures the soft-mover cost first; going over the cap is a stop for the user to decide, never loosened. No avoidance spike variant met the cap (rounds 1 to 4).
- **One controller is planned as small resumable tasks with a resume record and may span one or two nights** (user, 2026-11-13). The audit's manual offline and online match in a window becomes a short attended check before P2.3a starts, not part of P2.3a's playtest.

## Play with a friend (user, 2026-11-13)

Questionnaire after a research pass on simple ways to play 1:1 with a friend (research note private). Placements: the P2.2 row and a line under "Not ordered yet" in [packages](../packages.md).

- **Channel-neutral:** Discord was only an example of where a link gets sent (chat, SMS or a phone call do as well). Nothing is optimised for or integrated with a chat or storefront service: no Discord Activity or bot, no Steam features.
- **Target flow now: link only.** Host: Create, Copy link, send it by any channel; friend: click, pick a faction, Join (built in P2). A second, simpler round of questions the same day replaced the first round's "easy codes now" and "code before room" answers.
- **Hidden tab while sending the link (P2.2):** a lobby still waiting for its second player tolerates minutes of silence instead of the 10 s read deadline; the 10 s rule stays for started matches; the client's 5 s silence rule (`RelayTransport.silent`) gets the same lobby tolerance. Checked before deciding: the lobby phase ends before the relay's `start` message, from which replays, seeds and traces begin, so the wait does not touch replays or determinism; it fits the Relay guards package (hello deadline before `hello`, unstarted-lobby expiry of about 15 min as the upper bound, [netplay reference review](netplay-reference-review.md) S3/S4); the open M9 question of pausing or continuing while a seat is away in a running match ([dropped players](../questions/next-m9-drops.md) Q1) is unaffected. Whether browsers keep a hidden tab's WebSocket open for minutes: unverified, observed at P2's playtest with the hidden-tab check.
- **Rematch (P2.2):** a "Play again" button after a match: the room stays open, both press it, a new match starts with the same opponent and no new link.
- **Word codes:** only if reading a 6-character code to a friend on a call proves painful.
- **Permanent friend link, quick match:** the friend link is re-explored with the M9 lobby, together with other modern, easy ways to match up with friends; quick match comes after M9.

## New launcher (user, 2026-11-13)

Every screen is drawn in two sets with one layout, kept in [launcher mockups](../images/launcher-mockups/): `minimal-*` is P2.1, `fancy-*` is for later packages. Placement: P2.1 in [packages](../packages.md).

- **First round:** light tabs on top (Vs. Bot, With Friend, Settings; mockups deleted) in the dark game look, own package right after P2; superseded the same day by the sidebar decision below.
- **Second round: sidebar** with separate Vs. Bot and Play with Friend pages, drawn by ChatGPT in a primitive grey and a rich dark version (mockups deleted). The sidebar stays; its pages and the rich skin were superseded the same day by the picks below, made on labelled A/B pages.
- **Structure: one Play page.** Sidebar: Play, Join, Settings, Credits, version at the bottom. [Play](../images/launcher-mockups/minimal-play-bot.webp) holds your faction, an opponent slot switched between Bot and [Friend](../images/launcher-mockups/minimal-play-friend.webp), and the map; [Join](../images/launcher-mockups/minimal-join.webp) takes a match code. The Vs. Bot and Play with Friend pages are dropped: a 3v3 with friends and bots fits neither, so that split would have changed again at M9.
- **Two sets, one layout:** the minimal set keeps today's grey; the [fancy set](../images/launcher-mockups/fancy-play-bot.webp) uses the flat look of the [art direction](../art-direction/ART_DIRECTION.md): matte fills, square slabs, owner blue and red on the chosen faction, cyan for selected only, amber for the one start button, no icons, no backdrop. The ChatGPT skin (gradients, painted backdrop, painted map) is dropped.
- **Factions and map: dropdowns** in both sets. The fancy set adds the faction emblem and a map preview panel (thumbnail, start positions, supply sources).
- **Waiting for the friend: its own view** ([minimal](../images/launcher-mockups/minimal-waiting.webp), [fancy](../images/launcher-mockups/fancy-waiting.webp)): invite link with Copy, both player slots, the map, Cancel match. Part of P2.1.
- **Fast bot start:** the launcher opens on Play with Bot selected and the last settings preselected; no quick-match button. Part of P2.1.
- **Bot level and play style:** hidden in the minimal set until they exist (supersedes "shown, only Normal enabled" from the same day); the fancy set shows levels 1 to 5 and the play style.
- **No Back button** (every page is one sidebar click away) and **no mode-card start screen** (a dark start screen with two mode cards, mockup deleted); the launcher opens on a page directly.
- **Starting resources, game speed, Expert:** left out until the features exist; each control comes with its feature.
- **Emblems:** Wargrid's own, not the Zero Hour faction emblems the ChatGPT mockups resembled (EA trademarks). Single-colour, so each works in any owner colour (colour is ownership, art direction §6); abstract badge shapes, no machines: [USA](../images/launcher-mockups/emblem-usa.svg) a split arrowhead, [China](../images/launcher-mockups/emblem-china.svg) two chamfered plates with the lower one wider, [FRC](../images/launcher-mockups/emblem-frc.svg) a broken ring of three unequal pieces. Stars, wings, national symbols and letters are out. No search against existing logos was done (agent note: the arrowhead is the one to check before the fancy set ships).
- **Open points settled** (user, 2026-11-14, questionnaire): while waiting for the friend the sidebar is locked and only Cancel match leaves; an invite link (`?code=`) opens on Join with the code filled in, and the friend picks a faction and clicks Join; the host row keeps its READY badge as decoration, so the slot is there when the M9 lobby adds a real ready step (no ready step exists today, the match starts when the friend joins); the sidebar lock gets a P2.1 playtest card question (is it annoying?); the Fullscreen switch is desktop only, and the launcher fills a non-16:9 window without black bars, the match keeping them until P2.3a; the selected side of the Bot/Friend toggle takes the selected sidebar item's green fill, the other side stays dark; a remembered setting that no longer exists falls back to its default per field, silently; match codes stay 6 characters (the mockups' 4 are a sketch); the launcher remembers your faction, the bot's faction and the map in a `[launcher]` section of `user://settings.cfg`, and still opens with Bot selected. **Launcher colours (user, 2026-11-14):** selected things (sidebar item, Bot|Friend side, Quality Low|High) are neutral grey `#666a6c`; the one action per page (Start match, Create match, Join match, Copy link) is amber `#f7c871` with dark text `#1a1408`; switches are off as the field dark `#2b2b2b` with a grey `#808080` knob and on as `#d4d4d4` with a dark knob. Green leaves the launcher. Picked on A/B pages (seven palettes, four switch styles) against the first build's two greens (`#2f6b55` selected, `#2fb58a` action), which the user found too close; amber matches the fancy set's start button, so the later fancy look adds cyan for selected without changing what a colour means (the HUD keeps amber for "needs you now", the launcher for its one start button, as decided for HUD v4). **Font (user, 2026-11-14):** Public Sans 2.001 (uswds/public-sans, SIL OFL 1.1) is the game's UI font, for the launcher now and the HUD in P2.3a; it supersedes Inter from the HUD v4 decisions. Picked on an A/B page that drew the launcher mockups and the HUD v4 page in Helvetica Neue (the mockups' font), Inter, IBM Plex Sans and Public Sans at the same CSS sizes; Geist was rejected earlier the same day. Public Sans has the mockups' x-height (0.517 of the em, Helvetica Neue 0.517, Inter 0.546) and is 1 % wider, so mockup sizes carry over 1:1. It sets slightly larger than Inter in the HUD v4 page, so P2.3a checks the HUD v4 pictures again in Public Sans before fixing dock sizes (user: keep the overall look as intended). For M9 (user, 2026-11-14): joining should gather the players in a room where the host may still change the map and starts the match, instead of today's relay rule that starts a room once it is full; recorded in the blueprint's lobby look.
- **Fancy set notes (agent assessment, for its planning):** the map picture is a thumbnail rendered from the real map data in Wargrid's look, not painted art; the thumbnails in the fancy mockups are sketches.

## Map art: faction shapes (M7.5; user, 2026-11-13)

A design spike on branch `spike-art`: no game code changed. Candidates were shown on labelled A/B pages that draw the game's own shapes: a headless script exported every shape of `game/scripts/presentation/shapes.gd` with the palette and projection, and the page redraws them with the same bake rules, so a candidate is the same data edited. Judged at the three zoom steps, smallest first, on the game's ground and owner colours, each role beside the other factions' version, in a small base under the [HUD v4](../images/hud-v4/notes.md) mock-up layer, and as a single-colour silhouette at HUD glyph size. The pages, the build spec, the exported shapes and the candidate data are working files in the private notes repository (`art-spike/`). Pictures: [map art](../images/map-art/notes.md).

Starting point (inventory of the code at `10b9423`): 37 definitions, of which 24 share 9 shapes across factions, colour being the only difference: Headquarters, Supply Depot, Vehicle Factory and Barracks in all three factions (FRC calls its own Supply Cache and Vehicle Yard), Power Plant in USA and China (FRC has none), rifle and rocket infantry in all three, the bulldozer in USA and China, the light vehicle in USA and FRC. Factory and Headquarters share one slab; the factory adds a door, the Headquarters one roof box.

**Round 1, the five shared buildings** (user, 2026-11-13; all six picks as recommended, no comments; the recorded view at each pick was the base view at zoom 0.5 with the Neon set on the dark ground):
- **Own body per faction ("bold") for Barracks, Vehicle Factory, Headquarters, Supply Depot and Power Plant,** against "restrained" (today's body with faction parts on and beside it) and against today's shared shape. The role cue is the same in every faction (barracks low with repeated rooms, power plant two drums, depot an open pad under lifting gear, factory one hall with a wide dark door, headquarters the tallest with a tower or mast); the faction changes the construction: USA symmetric with centred modules, China a thick plinth and mass that steps inwards, FRC unequal boxes pushed together off-centre. These three constructions were proposals in the [art direction](../art-direction/ART_DIRECTION.md); for buildings they are now picked.
- **No wedge primitive.** China's buildings were also drawn with true sloped faces; stepped boxes were picked, so "boxes and cylinders" stands. Agent note: the slopes clearly helped only the factory; vehicle hulls are the stronger case and may be asked again.

Agent assessment from the round, not user decisions:
- At zoom 0.5 the restrained factories and barracks of the three factions could not be told apart; their faction parts were 2 to 4 px.
- Cost is shape data plus splitting five roles by faction in `Shapes.role()` and its pinned test. The picked bodies no longer use the shared four-part slab, so each needs its own rule for the decided damage look (missing corner, darker roof); the drawing agents described one per shape, none was drawn.
- All candidates pass a JavaScript port of the shape audit's paint-order and footprint rules (`game/tests/test_shape_audit.gd`) at heading 0, undamaged. Not run in Godot.
- At zoom 0.5 the game draws a cylinder with four sides (`game/scripts/presentation/shape_bake.gd`), so the power plant's drums are square posts at the smallest zoom.
- Baked from the shape parts as one flat colour, most buildings are the same lozenge at 22 and 28 px; two tones help somewhat. A headless probe drew baked shape parts into a `Control` through the same call the world uses without errors; pixels are unproven without a window (windowed run: questionnaire after round 3 below). Both feed the HUD's choice between baked and hand-drawn glyphs.

**Round 2, the four shared unit shapes** (user, 2026-11-13; no comments; the recorded views were the base view on the dark ground with the default set, three of four at zoom 1; asked afterwards, the dark ground was only being looked at, so rounds keep opening on sand):
- **Rifle and rocket infantry get faction versions, the "restrained" ones:** today's body and height, the faction in headgear, pack or weapon. Picked against the agent recommendation to keep one shared soldier.
- **Bulldozer: own body for USA and China ("bold").** USA narrow with a tall rear cab, China low with a wide blade. FRC builds with the Laborer, which keeps its shape.
- **Scout Car and Armed Pickup become two vehicles ("bold"):** a low closed car, and a pickup with an off-centre cab, an open bed and a gun on a post. The picked car is lower than a tank; today's shared shape is taller than one.

Agent assessment from round 2:
- At zoom 0.5 a soldier is about 8 px tall at the decided true size. Three drawing agents and the coordinator each found that the faction cannot be read on infantry there in either option; it shows from zoom 1 and in the HUD glyphs. So the requirement to tell faction apart at the smallest zoom is met for buildings and vehicles and not for infantry.
- The picked bulldozers and the Scout Car change heights that `game/tests/test_shapes.gd` pins, and four more roles split by faction.
- The shape audit limits infantry: one thin weapon per soldier, the launcher touching the torso and under 0.4 cells long, and an owner-colour share of the drawn area (`game/tests/test_shape_audit.gd`).
- Candidates were checked for paint order at eight headings; the game's audit samples two of its 64 heading steps for paint order. Today's shared rifle infantry has one wrong sample at a heading the game does not test.
- The four tanks were not redrawn; their hulls differ by 0.05 to 0.15 cells, 1 to 3 px at zoom 0.5, and the two China tanks share one hull.

**Round 3, the placeholders** (user, 2026-11-13; all five picks as recommended, no comments; judged on sand with the default set). Covers findings F6 and F7 of the [status list](../STATUS.md#findings-list) as far as the look goes:
- **Supply piles show their fill as rows of pallets that empty from one end,** so the share of cargo against bare pad is the fill level; picked against one stack that loses height. Both pile sizes, no text. This gives the 2026-11-09 answer "the stack shrinks; the number is in the selection panel" ([look questions](../questions/next-m75-art-look.md) Q12) its form: the cargo still shrinks with the box count, as rows, not as one stack (confirmed when asked, user, 2026-11-13). Today the pile draws the same four crates from 40 to 400 boxes. Agent note: one pallet per 20 boxes would give the big source 20 steps from one shape.
- **Cargo colour pale steel `#DDE4E6`** in place of amber `#F7C871`, which is also the HUD's "needs you now" colour. Computed against sand: amber 2.01, pale steel 2.44 (pure white would reach 3.14, so no cargo colour passes 3:1 there); amber sits at a colour distance (CIE76) of 21 from the gold owner, pale steel at about 42 from the nearest owner colour of either set. Cargo is the neutral owner's colour in `game/scripts/presentation/palette.gd`, so the change reaches everything neutral-owned.
- **Salvage crate: a small crate beside a drum on an oblong ground mat,** in place of the 4 px square. Agent assessment: the mat makes it findable beside a crowd at zoom 0.5; on a dark plate the same crate looked like a small supply pile.
- **Construction: the building rises inside four thin corner posts at its final height,** so progress reads as how full the frame is and posts alone mean just started or paused. Picked against today's rise without the text, where half built reads as a finished, lower building (the game scales the shape's height, `game/scripts/presentation/world_batch.gd`). The building still rises as answered on 2026-11-09 (Q14), now inside the posts.
- **Supply Helicopter: a tandem-rotor transport,** a long owner-coloured hull with a rotor cross at each end and a cargo pod, picked against a single rotor with a slung load. Both rotors stay fixed parts: a fixed part keeps its own orientation while its pivot turns with the hull (`game/scripts/presentation/shape_bake.gd`), so each rotor follows its end of the body.

Agent assessment from round 3:
- The pile and construction text carries numbers the player uses (boxes left, collectors docked and waiting, build percent). With the text gone they belong in the selection panel, as answered on 2026-11-09 (Q11, Q12); that is HUD work, so the two should land together or the gap be accepted.
- Cost: shape data, a few lines of drawing code for the pile's fill steps, the crate and the site posts (the posts are not part of the building's shape), one palette value. Removing the labels removes the game's only text on the map.
- Open after the picks: the crate's top took the cargo colour and would sit pale on its mat; the pictures show an agent choice made afterwards (grey crate, dark drum, cream mat), accepted in the questionnaire below. The helicopter's cargo pod is in the skin colour, the only pale neutral a unit shape has, because colour slots resolve per owner. The paused construction case was not drawn.
- Today's helicopter rotor is a fixed part 0.1 cells off the anchor with no pivot, while the hull, also 0.1 off, turns about the anchor, so hull and rotor drift apart as it turns; possibly part of F7's "moves oddly". Read from the shape data, not checked in the game. Motion stays with the aircraft work.

**Questionnaire after round 3** (user, 2026-11-13; all as recommended except the last but one):
- The numbers the map text carried go into the HUD core package: its selection panel shows boxes left and collectors docked and waiting for a selected pile, and build percent for a selected construction site. P2.5 then removes the text with no gap.
- P2.4 "Three armies" goes before the HUD core package if it is ready first.
- The game's shape audit checks paint order at eight headings from P2.4 on, and today's rifle infantry gets its one-sample fault fixed there.
- Every ground batch package brings its new units' shapes in the picked faction look; no later art pass over them.
- The salvage crate's colours stay as drawn: grey crate, dark drum, cream mat. Known weak spot (agent): the crate's top is the grey of rubble; mat and size tell them apart.
- The windowed check of shape parts in a UI control is run at once (the recommendation was the next session). Result (agent run), one window, Godot 4.7.2 with the compatibility renderer, today's shapes at 22, 28 and 64 px on one dark slab colour: the shapes draw in a `Control` through the same call the world uses, in the right order, hard-edged and without seams; the control must clip its contents; sizes are layout pixels, because the game stretches its 1280x720 layout. As one flat colour, infantry and, barely, the helicopter read at 22 px, the tank loses its barrel at 22 px, and Vehicle Factory and Headquarters are the same rhombus at every size. In two tones (top faces light, other faces muted) all five tested shapes are recognisable at 28 px; at 22 px the two buildings differ by a roof block of 2 to 3 px. Agent assessment: baked two-tone glyphs are workable for units and need the picked faction bodies to tell buildings apart; a glyph control is about 40 lines on public calls, no game change. Not proven: other renderers and GPUs, the web build, the game's stretched and HiDPI scales (the run turned the stretch off), clipping inside scrolled containers, the cost of many glyphs.
- Second half of the spike, in this order: damage looks for the 14 new building bodies (P2.6's first step), tanks with the wedge asked again for hulls, detail per zoom step, the weak spots of rounds 1 to 3; then ground, owner colours, cliffs and decoration.

**Round 4, prettier shapes** (user, 2026-11-14; all six picks as recommended, no comments; judged on sand with the default set, Row view):
- **Damaged buildings lose their corners on the camera side:** at 70 % one corner facing the camera goes and the remaining roof turns dark, at 35 % a second, different corner goes and one thin smoke column rises, clear of doors and the Headquarters tower. Drawn for all 14 picked bodies; picked against corners taken off the rear and the skyline, and against today's shared-slab rule. This is P2.6's first step.
- **Tanks tell their faction by hull outline, boxes only:** USA long and slim, China broad (both China tanks share the hull and differ by turret: one long barrel against a short twin-barrel block), FRC short with a set-back, lopsided turret. Picked against the same tanks with sloped hull plates, so "boxes and cylinders" stands for hulls too.
- **Zoom 0.5 draws the same parts as zoom 1;** **zoom 2 adds up to four finishing parts per shape** (window bands, vents, track bands, hatches) that leave the outline unchanged. This narrows the 2026-11-09 answer "one detail level per zoom step" to an added level at zoom 2; at zoom 0.5 cylinders still lose sides as today.
- **Weak spots fixed:** China's power plant drums now clearly top its barracks, which is the lowest building again; FRC's barracks reads as three unequal rooms in a row; the USA soldier's pale head shows under the helmet; the Scout Car's and Armed Pickup's guns are at least 2 px at zoom 1.

**Questionnaire after round 4** (user, 2026-11-14; all as recommended):
- FRC's tank goes back to today's hull length (0.7 cells) and the Armed Pickup is shortened to about 0.65, so the tank stays the bigger vehicle; the round 4 drawing had the tank at 0.56 and the pickup at 0.86.
- The zoom-dependent drawing code (`_build_parts` reading the detail level, which today it ignores) rides with P2.4, with its units' zoom 2 versions; P2.6 brings the buildings' zoom 2 versions.
- Round 5 (ground, owner colours, cliffs, decoration) follows in the same session.

Agent assessment from round 4:
- Cutting a corner out of one box means splitting it, so a damaged body can have more primitives than the healthy one; the healthy shape is unchanged.
- At zoom 0.5 every building and tank part is already at least 2 px wide; only weapons on small units are thinner, and dropping them removes the unit's role cue. So a reduced zoom 0.5 level gains nothing; the thicker weapons go into the shape at every zoom instead.
- At zoom 0.5 a sloped hull plate is a slightly darker face, too little for a new primitive.
- The faction tanks change hull sizes that `game/tests/test_shapes.gd` pins; the USA soldier fix widens the torso slightly to keep the owner-colour share above the audit's 30 %. Neither is checked in Godot.
- The zoom 0.5 and zoom 2 tank versions on the page were built on today's hulls; P2.4 redraws them on the picked hulls.

**Round 5, the world** (user, 2026-11-14; all six picks as recommended, no comments; judged in the base view at zoom 0.5, mostly on sand):
- **Darker unit and building sides** (`SIDE` `#1c2e39`, `SIDE_DARK` `#0e1b23` in `game/scripts/presentation/palette.gd`), so the dark side band reaches 3:1 on both grounds (`SIDE` 4.46 on sand and 3.05 on the dark ground, against 2.63 and 1.80 today); picked against today's sides with a tighter, darker contact shadow.
- **Lifted default owner colours:** `44adf4 d54f3b 4fc389 ecdc3c e08522 9249ac 008d8d ffa5d4` in place of today's set. Every owner pair stays at least 22 apart (CIELAB distance) in normal vision and under simulated deuteranopia and protanopia (today's blue and purple: 5.2), and gold moves away from sand. No owner top reaches 3:1 against sand, which would need an almost black or almost white colour; the side band carries the outline. Picked against richer, darker owners.
- **Neon stays opt-in;** the default set stays the default.
- **Firmer cliffs:** top lightened 0.22 and sides darkened 0.55 (today 0.15 and 0.4), height unchanged, so the side reaches 3.23 against sand (today 2.3); picked against today's cliffs with a thin lit rim on the top edge.
- **Decoration lies flat on the ground:** roads as lighter strips, rock plates and tree discs with flat shadows, water as a muted blue-grey surface; nothing has height, so nothing can hide a unit. Picked against low raised rocks and tree clusters. None of it exists in the code.
- **Fog at 0.65 brightness** rather than half, so frozen buildings and the side band keep more contrast and the fog edge stays visible.

**Questionnaire after round 5** (user, 2026-11-14; all as recommended):
- Fog brightness 0.65 replaces half brightness (Zero Hour's default, answered 2026-11-10 with "re-check once the ground is sand") as the fog package's starting value; the fog package confirms it in the game, since the page only multiplied brightness.
- The palette changes (side band, owner colours, cliffs) ride with P2.4.
- Flat decoration lands with the next map ports, whose converter learns roads, rocks, trees and water.
- The Neon set fails the colour-vision check (blue against purple 1.5 under deuteranopia) and its teal `#00d8e8` sits close to the HUD's cyan: recorded on the findings list.

Agent assessment from round 5:
- With the darker sides, building sides look nearly black at zoom 1 on the dark ground and doors on side faces lose contrast.
- A unit standing right in front of a cliff face loses its side band against the dark face (contrast 1.1 to 1.5) with either cliff option; its owner-coloured top carries it there.
- Under either fog value some frozen owner pairs fall under the colour-vision distance of 20.
- Raised decoration would have to be drawn in the terrain layer and sorted with the cliff cells to stay under units; the picked flat decoration needs neither. Raised cliff cells are blocked today, so no unit stands on top of a cliff.
- The game's per-cell ground shade is at most 4 % either way.

Contrast, computed (WCAG relative luminance): no owner colour of the default set reaches 3:1 against the sand ground `#A88E5C` (blue 1.68, red 1.72, green 1.27, gold 1.30, orange 1.02, purple 1.94, teal 1.05, pink 1.19), and the Neon set does not either (best: yellow 2.40). A shape separates from the sand through its dark side faces (`#263842` 3.87, `#3D515F` 2.63). On the dark biome `#7B7566` the side faces drop to 2.65 and 1.80, and only Neon yellow passes (3.50). **Owner colour against ground goes to an A/B in a later round (done: round 5, 2026-11-14) of this spike** (user, 2026-11-13), part of its second half.

**P2.4 prep questionnaire** (user, 2026-11-14; all eight as recommended, after the research below; P2.4's design and plan are written when the package starts):
- Straight swap: the picked unit shapes replace today's; no look toggle.
- The palette changes (side band, owner colours, cliffs) go in their own commit inside P2.4, so the golden output re-pins once for colours and once for shapes; whatever fixes the Neon finding F12 (not yet picked) rides in that commit.
- P2.4 starts with the eight-heading paint-order audit, run on today's shapes, with zero wrong samples allowed at every heading.
- P2.4 draws the missing zoom 2 versions: the three rocket infantry, both bulldozers, the Armed Pickup and the four tanks on their picked hulls (the page's zoom 2 tanks sit on today's hulls).
- Tanks are nudged to exactly 3 units tall, keeping the Zero Hour height-to-length rule (picked: USA 3.1, 3.2 at zoom 2; FRC 2.9). Light vehicles and bulldozers keep their drawn heights and are re-pinned (Scout Car 2.7, Armed Pickup 3.95, USA bulldozer 4.95, China bulldozer 4.2; today 4.5).
- The identity audit's rule becomes "zoom 0.5 and zoom 1 draw the same parts; zoom 2 keeps every part and primitive and adds at most four", so zoom 2 versions are drawn as supersets.
- The firmer cliff factors (top lightened 0.22, sides darkened 0.55) apply to the dark biome too, which has hand-set cliff colours today.
- Branch `spike-art` was rebased onto `main` first (clean).

Research for the questionnaire (agent, 2026-11-14; page-side counts from the spike's own triangle counter, which matches the game's exported counts at heading 0; nothing run in Godot):
- **Triangles per tick (estimate),** mean over the 64 headings, today against picked: team match army (210 units and 6 builders) 5487 to 7250 at zoom 0.5 (+32 %), 6974 to 8964 at zoom 1 (+29 %), 8370 to 11837 at zoom 2 (+41 %). The rendered benchmark's open, dense and Ashfall layouts are 300 Scout Cars, the unit that grows most: 7050 to 10575 (+50 %; +75 % at zoom 2). Horde layout +22 %. Zoom 2 counts use the zoom 1 parts where no zoom 2 version exists yet, and the page's zoom 2 tanks sit on today's hulls, so they are provisional. At a rough two-point slope from the art lab's headless Low and High rows (about 0.075 ms per 1000 triangles per tick; shadows and a higher detail level are mixed in; [performance ledger](performance-archive.md#art-lab-exit-rerun-2026-11-10-tree-96f89e8)) that is about +0.26 ms rendered tick-frame p95 on those layouts at zoom 0.5, from 64-70 % to about 73-79 % of the budget against the single-run P2 gate rows (worst: open; runs on one tree spread by about 0.5 ms), and about +0.18 ms on the horde layout, which has no P2 gate row and last measured about 6 ms (art lab, 2026-11-10). Agent judgement, not measured: the cost is the CPU append in `WorldBatch.build`, and counts this small barely load the GPU. The gate overstates a real match, whose mix grows by about a third.
- **Tests the picks touch:** in `game/tests/test_shapes.gd` the role map SH7, turret parts SH9 and SH9b (USA tank turret is the third part, FRC pivot moves), heights SH12, hulls SH13 (USA 0.9 x 0.4, China 0.76 x 0.68, FRC 0.7 x 0.46), tank parts SH14 (USA and FRC tracks and deck), side colours SH15, infantry SH16 (the USA helmet is a fourth cylinder, the USA torso 0.17 wide and its head 1.15 tall, against 0.16 and 1.3), the bulldozer and head-fan checks SH17 and SH18 (they name shared roles; under the USA helmet SH18 finds no head top), cliff factors W1; in `test_shape_audit.gd` the shared role lists and SA7's infantry and laborer pair, identity SA3, paint order SA4 (two headings), owner-colour share SA5 (China rifle at zoom 2 about 23 % on the page's raster against SA5's 30 % floor, USA rocket at zoom 0.5 and USA tank at zoom 2 at the floor), the weapon rule SA6 (China's rocket launcher sits 0.13 cells off the torso and is 0.4 long, limits 0.08 and under 0.4); in `test_world_batch.gd` the golden output. At eight headings today's three rifle infantry have one wrong sample at heading 6, the picked FRC rifle two. The list as of round 6, with line numbers and the other packages' tests: [map art shapes](map-art-shapes.md).
- **Code:** `Shapes.role()` already gives each tank its own role; rifle and rocket infantry, bulldozer and light vehicle split by faction. `_build_parts` reads the detail level only for the fallback shape; its cache is already keyed by detail. `WorldBatch.INFANTRY_ROLES` gives infantry their wide click box, so faction infantry roles must join it (a view test covers only the USA rifle). Palette: `OWNER_BASE`, `SIDE`, `SIDE_DARK` and the cliff factors in `ground_set`; the art lab's sand steps reuse `ground_set`.

Where the game differs from decided answers (inventory, 2026-11-13; none changed by this spike): selection is drawn green (`game/scripts/presentation/world_view.gd`), decided white; supply sources show two lines of text and construction a percentage, decided no text on the map; vehicle wrecks exist only in the art lab, and a death shows a dark ground patch that fades in two seconds, not a body that fades; a zoom step changes only the number of cylinder sides, decided one detail level per zoom step; big supply sources look the same from 40 to 400 boxes; salvage crates are a 4 px square.

Not tested: anything in the game, motion, effects, fog, a fight, the rendered benchmark, colour-vision deficiencies beyond a computed table on the page.

**Round 6 scope questionnaire** (user, 2026-11-17; 18 answers in five rounds, all as recommended; after an agent check of the map art against the decisions made since round 5; design: [map art round 6](../superpowers/specs/2026-11-17-map-art-round-6-design.md)). Nothing here starts a package or changes game code:
- **Round 6 is a consolidation with one short pick round,** against consolidation only, a wide prettiness round, and no round 6. Reason (agent): rounds 1 to 5 are page data never run in Godot, so more page picks are kept few.
- **Pick topics:** the supply pile pad with the Neon fix (F12); the map edge and canvas; the missing states (paused construction, vehicle wrecks, the low-power and dark-defence look of F21). Ground and decoration polish was not picked and stays with the map ports.
- **Files:** a trimmed, self-contained copy of the page and the picked data beside the pictures, as HUD v5 has; one export file of the picked shapes as expected values for the shape tests; one reference doc with a section per package (P2.4, P2.5, P2.6); the art bible rewritten as v2 with the decided rules.
- **Pictures:** all re-shot at 2x; the tank row gets the FRC correction, the zoom 2 versions on picked hulls stay P2.4's; the base scenes get the picked colours and no HUD layer; defences, the Laborer, the supply truck and rubble are checked beside the picked look, and only one that clearly clashes gets a pick step.
- **Later decisions drawn in:** one picture of the white map marks on sand and on the dark ground; the 2:1 unit shadow in the re-shot pictures; one reference picture that shows all five screenshot marks.
- **The capture script stays its own item, before P2.4,** outside round 6.
- **One palette step** for the pile pad, doors on side faces and building sides on the dark ground; the round 5 side band stands.
- **Art lab items stay in the art lab** (the occluded-unit cue F17, pale roof edges, the contact mark, the completion settle, dark ground on Ashfall, bar size); round 6 only lists them under their package.
- **Left with their packages:** the Power Plant drums (P2.6 rider) and the driving cues (P2.4 rider); that infantry do not show their faction at zoom 0.5 is accepted.
- **Judged as before:** a labelled A/B page of about five steps, opening on sand at zoom 0.5 with the lifted owner colours, the HUD v5 layer switchable.
- **The work runs on subagents** with model and effort chosen per task by the coordinator (user, 2026-11-17).
- After the design's builder check (user, 2026-11-17; four answers, as recommended): **one shared HUD file,** moved out of the HUD v5 page so the map page loads the same drawing, proven by re-making the 26 HUD pictures and `layout.json` without a difference; **the HUD v5 backdrops are re-made from the map art source after the picks,** and its pictures re-shot once; **round 6 runs before the P2.3a design,** which reads the map edge and the mark sizes from it; **for F21 the page picks a favourite and the art lab confirms it,** so F21 stays open after round 6.
- On the points the agent was least sure of (user, 2026-11-17; eight answers, seven as recommended): **the shape export is proven in the game's own bake by a headless round trip,** no game code changed, so the picked geometry is the first map art run in Godot; **paused construction and vehicle wrecks are drawn once and confirmed,** not put to an A/B, which leaves four A/B steps; **Neon is fixed, not dropped,** asked again because it is carried through every art package; **the round runs by day in one session,** against the recommended night run for the consolidation; **the art bible states rules in words and links to every number;** **it opens with round 6's gate reference picture,** the GPT north star moves to "Where it started"; **pictures are lossless WebP,** for an estimated 20 to 30 MB of repository growth (agent estimate from today's file sizes); **the glyph-size views are dropped from the page.**

**Round 6, consolidation and the open looks** (user, 2026-11-17; seven steps on the labelled page in `docs/images/map-art/source/`, opening on sand at zoom 0.5; five picks as recommended, paused confirmed, wrecks redrawn on request). Values, sizes and the tests each pick touches: [map art shapes](map-art-shapes.md); pictures: [map art](../images/map-art/notes.md). Nothing here starts a package or changes game code:
- **Dark surfaces A, framed openings and an earth pad:** each door keeps its dark slab inside a light steel frame (`#8098a5`; the China factory and Headquarters a top bar only), and the supply pile pad is the ground darkened 45 %. Picked against steel shutters and a slate pad. Building sides stay as round 5 picked them.
- **Map edge B:** a 24 px slate edge at zoom 1 on a near-black canvas `#08090A`, picked against a 12 px edge on the HUD's `well` colour.
- **No power A (F21):** a steady white bolt over each dark powered defence only, Zero Hour's rule in Wargrid's mark style; picked against small bolts on every slowed building as well. The art lab confirms it in the game, so F21 stays open.
- **Owner palette A:** `628ffa d6120c 4ad49b f8e425 0e92a7 7242fe ec8600 f79cef` (blue, red, green, gold, teal, purple, orange, pink; teal moves to slot 5 and orange to slot 7), replacing round 5's lifted set; picked against the same set with magenta as the eighth. One colour per player on every ground.
- **Cargo white `#ffffff`,** replacing round 3's pale steel, picked against ivory `#ffffe1`.
- **Paused construction, confirmed:** the four corner posts alone, round 3's rule as written, drawn for a USA factory beside an active site.
- **Vehicle wrecks, redrawn on request** after "change" with a reference picture (outside the repository): full hull volume, charcoal greys with face contrast instead of black, loose debris, a different break per wreck, no effects; accepted for now, then the FRC turret-off wreck had to show its fallen turret at every heading, accepted after the fix.

Decisions during the run (user, 2026-11-17):
- **Neon dropped,** reversing the scope answer "Neon is fixed, not dropped": the default palette passes colour vision on every owner pair, Neon fails three. Removing its menu toggle and code is a P2.4 rider; F12 closes as "Neon removed".
- The first-shoot proof baseline for three pictures whose committed captions were the fallback face is Arial (`&font=arial`, 0 px); the kept pictures stay Public Sans.
- The one failing round trip pose of today's game shapes (`frc_builder|0|2|24|24`, the Laborer at detail 2) is listed as failing and fixed by P2.4's eight-heading audit; the picked supply truck's pose was nudged in the candidate data.
- From the first page audit: owner colour in fog on sand is accepted; the side band against the HUD slab leaves the audit (a round 5 grid artefact no decision used); owner tops on the dark ground and cargo on sand (2.44) became pick steps.
- **The owner bar "top 3:1 against the ground" is replaced** after a research agent and the player-experience reviewer both advised it: side band against the ground at least 3:1, owner pairs at least 20 apart under the three simulations, and a colour-vision distance between owner tops and each ground; the coordinator set that floor at round 5's values for the round. The research found the old bar unreachable (only a near-black ground meets it) and not required by the guidelines it read for a game world (XAG 102 asks 3:1 for large elements but accepts that a game world will not always meet it); numbers in the [reference](map-art-shapes.md). With it: an opt-in friend/foe colour mode with colour-blind presets as a P2.4 rider; owner colours under fog for colour-blind players as an art lab item. Ground colours were allowed to change; a dark ground lifted to `#837d6d` failed six owner distances, so the dark ground stays `#7B7566`.
- The owner colours may be overhauled for the best combination, which turned the dark-ground step into the full palette step above.
- The HUD v5 proof after the re-shoot: every `layout.json` rectangle identical, the tokens differ only in `you` and `enemy` (palette A, lifted), and the top strip only inside the production bars. Palette A goes into the HUD v5 source.
- The shade of the 2.4:1 window bars against the canvas `#08090A` is picked by the P2.3a design; its token A/B also checks the owner colours against the cyan of the set that wins.

**Questionnaire after round 6** (user, 2026-11-17; three rounds):
- **P2.3a:** map edge B and canvas `#08090A` (fogged dark ground against the canvas 2.33, noted).
- **P2.4:** palette A, the Neon removal and the friend/foe mode; the China tank's two barrels further apart (the user, checking the final pictures: too close together; a small A/B when P2.4 is planned); tracks on tanks and wheels on wheeled vehicles in the same A/B (track band and wheel blocks at zoom 1, road and round wheels at zoom 2); pink sits 7.1 from the HUD cyan under simulated deuteranopia, accepted and checked in P2.4 with the colour-blind presets; the label "gold" stays (Zero Hour's `ColorGold`).
- **P2.5:** cargo white, the earth pile pad, and hiding the fixed footprint fill `#9f8045` the game paints under every supply source (`game/scripts/presentation/world_view.gd:473`), which showed as a gold rim on the dark ground.
- **P2.6:** building doors A; the paused construction look; the no-power look once the art lab confirms it.
- **Wrecks are their own small item after P2.4.** Their lifetime stays 20 s for tanks and 8 s for light vehicles, the inverse of Zero Hour's hulks ([verification](map-art-round-6-verification.md#b-vehicle-wrecks-hulks)), with the rule that a salvage crate draws above or beside a wreck: a crate drops at the wreck's cell and outlives it.

Agent assessment from round 6:
- The picked geometry is the first map art run in Godot: a headless round trip bakes the export with the game's `ShapeBake` and matches the page's triangles on 2208 poses, with the one listed failure. Colours, the edge, the bolt and the marks are page data; pixels, motion, the rendered benchmark and a Steam Deck were not run.
- Paused as posts alone costs a read: a site paused at 90 % looks just started, and an opponent no longer sees its progress, which Zero Hour shows ([verification](map-art-round-6-verification.md#c-construction-paused-part-way)).
- At zoom 0.5 a wreck reads as destroyed through the missing owner colour, the charcoal and the barrel off the axis; the debris is 1 to 2 px. The wreck top is 20.5 from palette A's teal (12.3 from round 5's teal, the set the audit line used).
- Cargo white is the map marks' white; shape tells them apart. The pile pad gives the salvage crate's drum its colour too, which nobody was asked about.
- Most mark line widths and sizes in the pictures are carried from the HUD v5 backdrops, not decided; the dashed target line's width and dash are an agent proposal, and the pictures draw health bars in the game's colours without the decided owner frame; the green-yellow-red fill and the owner frame are decided (HUD round, user, 2026-11-09), only which units show a bar goes to the P2.3a A/B (coordinator calls; the [reference](map-art-shapes.md) labels each size).
- A filled square on the "." key cap tripped the HUD page's 12 px text rule and was reverted; whether a bare "." reads is a P2.3a check.

## Movement design (P2.1 rider; user, 2026-11-14)

Questionnaire for the core movement (P5) and core avoidance (P6) design.

- **Core mesh width:** P5 uses one mesh at vehicle width (2 fine cells, one building cell), so tanks never clip corners; infantry lose gaps narrower than a tank until the size classes arrive in advanced movement.
- **Parked units and the search: two layers** (user, 2026-11-14, after a source reading of OpenRA, Warzone 2100, Recoil, 0 A.D., Permafrost and Zero Hour): the navmesh holds buildings only and never changes for units. Parked units are reference-counted per cell in the fine grid, and parked enemies and busy friends there are walls. When a mover's next straight stretch is blocked, a short search on that fine grid in a small window finds a detour (OpenRA's local search, 0 A.D.'s short-range pathfinder). This is how the 2026-11-13 "parked units block their cell for search" is met on a navmesh. Every navmesh or hierarchical engine read keeps its long-range layer blind to units (OpenRA `HierarchicalPathFinder.cs:82-89` @ `b4d95a5671`; 0 A.D. `template_unit.xml:50-51` @ `136720dada`; Recoil `GroundBlockingObjectMap.cpp:60-64` @ `a0240a9b5c`); only the grid engines Zero Hour and Permafrost put parked units into the main structure. Rejected: carving the mesh, and a per-rectangle cost for parked friends.
- **Step aside goes to P6** (user, 2026-11-14): in P5 movers only detour around parked units; asking or pushing a parked friend aside comes with P6's soft movers.
- **Toggle key: offline only** (user, 2026-11-14): the movement toggle key works in matches against the bot; online matches keep the old movement until the new one becomes the default. The switch is a local command in the offline command log (never sent to the relay), so a replay repeats every switch (agent, after the builder check).
- **Front-first goal layout in P5** (user, 2026-11-14): group goals are laid out so front units take the far slots, as Zero Hour (`AIGroup.cpp:480-514` @ `0a05454`) and as `s1` in the round 4 feel session; inside the toggle.
- **P5 performance gate: today's budgets** (user, 2026-11-14): with the toggle on, every benchmark row stays inside its current budget, plus one new row for a 300-unit order; a miss is recorded and stops for the user. P6 keeps its own +0.5 ms cap on top.
- **Mesh rebuild in P5: full rebuild** (user, 2026-11-14): a building placed or destroyed, or a supply pile removed, rebuilds the whole mesh (about 17 ms on the development Mac, about 90 ms projected for the browser: re-widen 7.7 ms plus build 9.1 ms, pathing timing spike part 4). One hiccup per change with the toggle on; P5's focus card says so. The local update (touched tiles plus reconnect, about 3 ms or less, upper bound) with a local-against-full equality test over random placements is the first advanced movement package and lands before the toggle becomes the default.
- **Infantry pass through infantry in P6** (user, 2026-11-14): the Zero Hour rule stays (`AIPathfind.h:51`); vehicles push and are pushed; soft spreading among infantry is an advanced item, measured against the cap first (hordes300 is all infantry).
- **Pushing only own and allied units** (user, 2026-11-14): enemies are solid to each other, a mover slides around an enemy and never shoves it (Recoil's default, `GroundMoveType.cpp:2923-2927` @ `a0240a9b5c`).
- **One toggle key, three states** (user, 2026-11-14): old movement, new movement, new movement plus avoidance, shown on the F3 overlay; offline only.
- **Last resort: about 5 s, friends only** (user, 2026-11-14, after a source reading of the same six engines: only Zero Hour and Warzone 2100 ghost on purpose, 0 A.D., Recoil and Permafrost give up or settle, OpenRA waits forever): after about 5 s with no progress towards the goal, own and allied units pass through each other until clear; enemies never ghost. A new route at 2 s blocked (Zero Hour, `AIStates.cpp:1821-1827` @ `0a05454`). Settles round 4 open question 1 (5 s against 1 s) and the "about 5 s" answer of 2026-11-09 for soft movers.
- **Near the goal: squeeze-in only** (user, 2026-11-14): the decided squeeze-in within one cell stays; no Permafrost-style settle; "near enough" remains only the decided fallback for a cap miss.
- **Advanced packages cut** (user, 2026-11-14), each 2 to 3 days, staying in Later 2 and 4 and ordered after P6's playtest: movement (Later 2) 1 local mesh update with the local-against-full equality test, 2 three size classes, 3 shared searches and trunks or flow fields for big orders (only if P5 measures jams or cost; dropped otherwise), 4 formations and keep formation (after order controls), 5 the movement toggle becomes the default, online included, one trace re-pin, then the golden scenarios with browser digests; avoidance (Later 4) 1 pressure tuning and arrival spreading, 2 crusher rules with the mixed-owner scenario, 3 soft spreading among infantry measured against the cap plus the round 2 open questions, 4 the avoidance toggle becomes the default, one trace re-pin. Names are proposals (agent) under the wording rule.
- **P5 unsticks parked-friend blocks with the 5 s pass-through** (user, 2026-11-14, after the builder check found that a parked friend in a one-vehicle corridor would block a P5 mover forever): the decided last resort (about 5 s without progress, own and allied only) lands in P5 for parked friends; P6 extends it to moving friends and adds step aside before it.
- **P5 gate for rows already over budget: no worse than old** (user, 2026-11-14): rows inside their budget stay inside it; rows already exceeded (combat open, dense, hordes300; F13) must not get worse than the old movement on the same tree (median of 3), the gap reported; budgets never loosened.
- **P5 size: the plan decides** (user, 2026-11-14): if the P5 plan sizes it over 3 days, it splits into P5a (mesh, search, lab, plain moves) and P5b (supply, docks, combat and construction on the new grid).
- **Vehicles and infantry push each other in P6** (agent's call, confirmed by the user 2026-11-14).
- **Design approved** (user, 2026-11-14): [core movement and core avoidance design](../superpowers/specs/2026-11-14-movement-core-design.md).

## Visual and UX proposal review (user, 2026-11-15)

Questionnaire on an agent investigation of the look and UX (`wargrid-visual-ux-improvement.md`, private). Most of it restated decisions above; only the new points were asked. The investigation stays private; these answers are its only repository record.

- **HUD colours: A/B in the P2.3a design** (user, 2026-11-15): the HUD v4 mock-up tokens (`FLAT` in the round 3b page: bg `#121c24`, panel `#1b2731`, button `#223241`, line `#2e3f4b`, text `#eef3f5`, muted `#93a5b0`, selected `#60e5ed`) against the investigation's near-identical set (bg `#111c24`, slab `#172731`, control `#223640`, text `#f1f5f7` / `#b7c4cc`, muted `#96a5ae`, divider `#40535d`, selected `#67deeb`), compared in Godot with Public Sans before dock colours are fixed.
- **Dividers are decoration** (user, 2026-11-15): group lines need no contrast minimum (the mock-up line is 1.4:1, the proposed divider 1.9:1 on its slab); groups are told apart by spacing. Text keeps 4.5:1, focus and selected outlines 3:1.
- **Power reads used / available** (user, 2026-11-15): "Power 8/10", forecast "8/10 → 11/10 · Low power"; today's HUD prints supply / demand, so the order flips in P2.3a with a test.
- **No selection overflow code** (user, 2026-11-15): each faction has about 6 unit kinds and the two-column rows hold about 8; P2.3a's headless layout test asserts that the largest roster's selection fits, so a larger roster fails it instead of clipping.
- **HUD cyan stays, Neon teal moves** (user, 2026-11-15): Neon's `#00d8e8` is 1.1 to 1.2:1 against either HUD cyan; fixed in P2.4's palette commit with the rest of F12.
- **Cell card opens after 250 ms** (user, 2026-11-15): P2.3b's cost, shortfall and forecast card opens after 250 ms hover, switches at once between cells and closes on click; the playtest card asks whether it feels slow.
- **Combat effect tuning later** (user, 2026-11-15): shorter muzzle and hit effects, rifle against shell differences and recoil wait for an optional combat polish package after measured headroom; none in P2.4 to P2.6.
- **No recognition study** (user, 2026-11-15): art packages use their playtest card questions and the user's own blind look at a screenshot sheet; the proposed multi-participant protocol is dropped.
- **Interaction experiments parked** (user, 2026-11-15): consequence preview, grouped alerts, selection lens, production workload and order intent are recorded as later ideas in [UX experiments](../questions/later-ux-experiments.md); a command wheel and formation-shaped drag are rejected for the current roadmap.

## Visual and UX proposal, second pass (user, 2026-11-15)

Questionnaire on a second agent investigation of the look and UX (`wargrid-visual-ux-improvement-r2.md`, private), 27 questions in seven rounds. The investigation stays private; these answers are its only repository record. Nothing here starts a package; where each answer lands is in the [package notes](../packages.md#package-notes).

Health bars and selection:

- **Proposed: healthy units show no health bar, selected or not** (user, 2026-11-15): only damaged units show one; still no setting. Decided in an art lab A/B first (follow-up round below), so the "selected or damaged" rule in [HUD](#hud-m76) stands until then. Zero Hour goes the other way (selected or hovered, never a damaged unselected unit; `GeneralsMD/Code/GameEngine/Source/GameClient/Drawable.cpp:3783-3784`, `~/projects/GeneralsGameCode` @ `afc2a103f`). Beyond All Reason hides bars at 99 % health and above (`~/projects/Beyond-All-Reason`, `luaui/Widgets/gui_healthbars_gl4.lua:235`, revision `a31aa1c194`). The selection panel keeps showing health.
- **The unit under the mouse still shows its bar** (user, 2026-11-15), healthy or not.
- **Bar size at the farthest zoom: art lab toggle first** (user, 2026-11-15): 24x3 against 16x2 px on a damaged army.
- **Box selection that skips workers: decided later** (user, 2026-11-15): asked again once the drag shows what it will select; recorded in [UX experiments](../questions/later-ux-experiments.md).

Marks on the map (white with a dark under-stroke, told apart by shape; the selection mark was already white):

- **Attack target: a white X** (user, 2026-11-15), in place of the red box (`#ff3b30` is 1.13:1 on sand, and red is an owner colour).
- **Placement cells: valid a white outline, blocked an outline with an X** (user, 2026-11-15), in place of the green and red fills.
- **Move confirmation: a ring closing onto the point in 0.4 s** (user, 2026-11-15), in place of the ring growing for 1.3 s.
- **Range ring while placing or hovering a defence: yes, if the range can be read without a simulation change** (user, 2026-11-15); the data check comes first. This reopens the item left out of HUD round 2.

The world:

- **The map gets an edge** (user, 2026-11-15): slate side faces along the camera-facing map edges and the dark canvas colour beyond, so the map reads as a slab; no lit line on its top edge.
- **Contact mark under infantry: looked at again after P2.4** (user, 2026-11-15): an art lab comparison at the farthest zoom once the darker sides are in the game; the round 5 pick stands until then.
- **Pale roof edges on buildings: art lab toggle with P2.6** (user, 2026-11-15): buildings only, never units.
- **Dark ground on Ashfall: art lab toggle** (user, 2026-11-15): a look to judge, not a change.

Into and out of a match:

- **Intro band at every match start** (user, 2026-11-15): about 1.5 s under the top strip with the map name and each player's colour swatch, emblem and name; keys and clicks pass through to the game and dismiss it; skipped on a rematch. Drawing only, no delayed start.
- **Result panel** (user, 2026-11-15): outcome, match length, units built, units lost, buildings lost, Play again and Change setup (back to the Play page with the picks kept). The counts are tallied by the drawing side, no simulation change.
- **M9 lobby: a Play-page candidate on the A/B pages** (user, 2026-11-15), beside the lobby mock-up's layout: player rows in two teams on the launcher's Play page.
- **Own web loading page** (user, 2026-11-15): canvas colour, logo and a plain progress bar in place of the engine's default loader.

Playing at your own speed (bot matches only):

- **Think pause** (user, 2026-11-15): a key stops the simulation while camera, selection and orders stay live; orders run on resume. Approved after a cost check from the code: the pause gate (`game/scripts/match/match_screen.gd:180` at `8ee007a`) and order submission (`game/scripts/match/offline_driver.gd:40-50` at `8ee007a`) exist, no simulation change; the effort is an audit of the same-tick test cases, because every order given during a pause lands on one tick. Not prototyped.
- **Pause key: P** (user, 2026-11-15); Space stays the jump to the last alert.
- **Slower speeds: 0.5x, 0.75x and 1x** (user, 2026-11-15), in one package with the think pause (name proposed by the agent: Play at your own speed).
- **One tip on the result panel** (user, 2026-11-15): one line from what the player did not use in that match; never during play; tried as an experiment first.

Interface size, pointers, groups:

- **Larger interface option: 100 %, 115 %, 130 %** (user, 2026-11-15): a multiplier on the window scaling, never smaller. The HUD still scales with the window and there is still no pixel-size mode.
- **Pointers: attack-move first, the rest later** (user, 2026-11-15): P2.3b shows its own pointer while attack-move is armed; the full set (move, attack, gather, rally, blocked) is its own later package and needs a read-only "what would this click do" function first.
- **A factory can feed a control group** (user, 2026-11-15): a "Feeds group" control on the selected factory's panel; its units join the group when they leave the factory. Drawing-side state only; with order controls.

What comes first:

- **Capture script first** (user, 2026-11-15): one command renders each launcher page and a fixed match scene to image files, no visible window, no sound, so every later look change has a before and an after.
- **Steam Deck controls spike after P2.3b** (user, 2026-11-15), moved up from after P3: findings and a proposal, no implementation.

Follow-up round on the second pass (user, 2026-11-15; a fresh review of the investigation and of the answers above, 16 questions in four rounds, recommendations unless noted):

- **Health bars: art lab A/B before P2.3a builds the rule** (user, 2026-11-15, against the recommendation to keep the new rule as answered): three rules on the same damaged 120-unit army: selected or hovered (Zero Hour), selected, damaged or hovered (today), damaged or hovered (the answer above).
- **P2.3a's gate adds a damaged-army row** (user, 2026-11-15) beside the 120-unit selection, so the gate does not get cheaper when healthy units lose their bars while a fight costs the same.
- **Riders go into the package rows** (user, 2026-11-15), as the first review's did, not only into a package note.
- **Range ring while placing a defence, in P2.3b; the ring on hovering a defence follows later** (user, 2026-11-15): weapon ranges are static definitions data (`game/scripts/simulation/definitions/shared.gd`) that the match code already preloads (`game/scripts/match/orders.gd:5` at `8ee007a`), so the "no simulation change" condition above holds.
- **Launcher keyboard and target fixes in P2.2** (user, 2026-11-15): Enter submits the join code, each page's primary button has default focus so Enter starts a bot match, a keyboard focus outline that differs from hover, click targets of at least 32 px, the Tag at 12 px instead of 10 px, Quit in the sidebar on desktop.
- **While connecting: elapsed time and Cancel, in P2.2** (user, 2026-11-15): Cancel returns to the page with the picks kept and leaves no half-open relay session; the desktop invite field is labelled as a match code unless a web address is configured.
- **One theme for launcher and match with one type scale, in P2.3a** (user, 2026-11-15): one theme file, 12 px floor everywhere (the HUD's 11 px caption becomes 12 px), one value size picked in the P2.3a A/B.
- **Key chips print the keyboard layout's own label, in P2.3b** (user, 2026-11-15): keys stay bound by physical position; QWERTY letters where the platform cannot answer; the web behaviour joins the web hotkey check.
- **Unit shadows drawn 2:1, with P2.4** (user, 2026-11-15): like every other ground shape; size, darkness and High-only unchanged.
- **Completion settle and a producing roof inset: art lab toggle with P2.6** (user, 2026-11-15): buildings only, judged by looking like the roof edges.
- **No red applies to the match only** (user, 2026-11-15): the launcher's red-brown error chip stays.
- **Larger interface: a factor is offered only where the HUD fits** (user, 2026-11-15): at 130 % a 1280x720 window leaves about 985x554 layout pixels; layout tests decide per window size.
- **0.75x stays, looked at first** (user, 2026-11-15): it steps on 3 of 4 frames, so the package checks the cadence on High and on Low (no interpolation) before promising it.
- **Capture script: probe a hidden path first, then ask** (user, 2026-11-15): headless uses a dummy renderer and an off-screen `--position` was clamped back on screen ([perf chart spike](perf-chart-spike.md)); if no path stays hidden, stop and ask before any visible window. The same tool serves How Wargrid got its look.

Remaining points of the second pass (user, 2026-11-15; 20 questions in five rounds, recommendations throughout):

- **Five screenshot marks as the review checklist** for every art and HUD package (user, 2026-11-15), as a gate in the [art bible](../art-direction/ART_DIRECTION.md#11-acceptance-gates); the investigation's "three planes" idea is not adopted as a rule.
- **Amber means "act here"** (user, 2026-11-15): never decoration, at most one amber button per screen, in the launcher and in the match.
- **Two live alert causes: left to the alerts package** (user, 2026-11-15); "newest plus a count, never stacked" is input to it, not a decision.
- **No spoken line without visible text, and a refused order sounds different from an accepted one** (user, 2026-11-15): rules for the alerts package.
- **Four motion durations** (user, 2026-11-15): 90, 150, 250 and 400 ms as shared constants, progress always linear, nothing loops unless work is ongoing; added with the first animation, not before.
- **Reduce motion setting with the intro band** (user, 2026-11-15): all durations to zero, progress bars stay.
- **Turret angles blended in P4, eased zoom steps in P3** (user, 2026-11-15): 150 ms toward the cursor with the detail swap at the midpoint; eased steps, not free zoom.
- **One look from menu to match: a new package, not ordered, after P2.3b** (user, 2026-11-15; name proposed by the agent): the fancy launcher values through the shared theme, a darker base under the one primary button, the map preview and the intro band.
- **One map drawing, launcher first** (user, 2026-11-15): a reusable control draws the map's ground as the launcher's map preview, later the minimap's base layer; fog, pings, the view rectangle and click-to-jump stay the minimap's work.
- **The intro band is skipped on rematch and on the offline Restart** (user, 2026-11-15).
- **Orders given during a think pause show their confirmation on wall time** (user, 2026-11-15); combat effects stay frozen.
- **Click selection priority in P2.3a** (user, 2026-11-15): units, then buildings, then supply piles, then ground, written down and tested.
- **P2.3b's design holds a grid table across factions** (user, 2026-11-15): the same slot means the same kind of thing for all three where the rosters allow.
- **Theme rules with P2.3a** (user, 2026-11-15): spacing 4, 8, 12, 16, 24, 36, snapped where a file is touched; square corners in the match, at most 2 px in the launcher; no drop shadows on panels.
- **P3 camera limits: about a quarter screen of dark canvas past the map edge** (user, 2026-11-15).
- **Own outline at far zoom, known threat areas, a match timeline and a Spread order are parked** (user, 2026-11-15) in [UX experiments](../questions/later-ux-experiments.md) with their prerequisites.
- **Repeat production is a design question for the M9 balance revisit** (user, 2026-11-15), not an interface proposal: it is a new simulation command and changes Zero Hour's economy rhythm.
- **M9 lobby: the host may change the map with friends in the room, and every ready mark resets** (user, 2026-11-15), as Zero Hour (`GeneralsMD/Code/GameEngine/Source/GameClient/GUI/GUICallbacks/Menus/WOLMapSelectMenu.cpp:453`, `~/projects/GeneralsGameCode` @ `afc2a103f`).
- **3v3 friend or foe is a requirement of the M9 lobby and minimap designs** (user, 2026-11-15): how marks, the minimap and the intro band show teams is drawn there before six owner colours meet on one screen.
- **The joiner seeing the host's map and faction before the start is an M9 lobby question** (user, 2026-11-15): the relay may not carry it before the start.
- **Key rebinding: a later package of its own; the full pointer set starts with its read-only "what would this click do" function and a check of a 64 px cursor in browsers and on the Deck trackpad** (user, 2026-11-15).

Last points of the second pass (user, 2026-11-15; 11 questions in three rounds, recommendations throughout):

- **Hover shows four white corner ticks of the selection diamond, in P2.3a** (user, 2026-11-15); the same ticks preview what a drag box will select, which the parked box filter waits for.
- **Rally point as a short pole with a square flag, with a line from its factory while the factory is selected, and a dashed white line for battery and defence targets, in P2.3a** (user, 2026-11-15): the last red leaves the map.
- **An idle builder or collector gets two short white bars on the ground after 8 s, with order controls** (user, 2026-11-15), beside the idle builder button. For the factory that feeds a group, entities carry no producing-factory id (the entity record, `game/scripts/simulation/simulation.gd:101` at `8ee007a`, has none; `game/scripts/simulation/definitions/definitions.gd:90` at `8ee007a` holds the building kind only), so the drawing side infers it from a queue item finishing as a new unit appears beside that factory.
- **Marks on a unit draw above the pieces, marks on a place under them** (user, 2026-11-15); place marks move under only when one looks wrong on top, measured; P2.3b's range ring is the first candidate.
- **Tooltip rules from P2.3b's cell card on** (user, 2026-11-15): open after 250 ms, switch at once between neighbours, close on click or when the pointer leaves, never cover their control, never hold what the player needs to act; content is name, one line, numbers.
- **"Something finished" events are input to the alerts package** (user, 2026-11-15): building complete, unit ready and friend joined get a short sound and the piece's own settle, no chip; chips stay for things to act on now.
- **Weapon families: input to the optional combat polish package** (user, 2026-11-15): told apart by geometry and timing, not hue (owner colours take the hues): a ballistic streak already at the target (cannon thicker, the rotary gun as three streaks), a rocket that travels with a fading trail, a flame fan that persists while firing, a beam if lasers ever exist; warm white cores and orange explosive results only.
- **No spectator or replay interface work until observers exist** (user, 2026-11-15).
- **Enter on the result panel is Play again, in P2.2** (user, 2026-11-15).

## General's powers light (user, 2026-11-15)

Zero Hour's promotion screens per faction (`data\ini\commandset.ini:1251-1327`, sciences in `data\ini\science.ini`) sorted by what each pick needs. Recommendations throughout.

- **A light package after ground batch A** (user, 2026-11-15; name proposed by the agent): player rank from kills, points and the promotion picks; by then every rank-1 pick exists.
- **Its picks** (user, 2026-11-15): Emergency Repair for all three factions; China's Artillery Barrage, Cash Hack and Frenzy; the FRC's Rebel Ambush (4 rebels, `data\ini\objectcreationlist.ini:4594`) and Cash Bounty; the rank-1 unlocks (Paladin, Nuke Cannon, Scud Launcher, Marauder, gated by rank again, ending the departure in the blueprint's batch A) and the veteran-start trainings.
- **Later, with what they need:** powers delivered by aircraft (Paradrop, A-10 strike, Daisy Cutter, MOAB, Leaflet Drop, Spectre, Carpet Bomb, EMP Pulse, Anthrax Bomb), the aircraft picks (Stealth Fighter, Spy Drone), and the batch B ones (Pathfinder, GPS Scrambler, Cluster Mines, Hijacker, Sneak Attack).
- **USA gets only Emergency Repair at rank 3 in the light package** (user, 2026-11-15): accepted for offline and bot play; noted for the multiplayer balance revisit with M9.
- **Bots buy and use the light powers in the same package** (user, 2026-11-15): a fixed pick order and simple rules (area powers at the largest enemy group), each with a spec-worded test.

## Pre-research follow-ups: converter drops, Defcon6, web timing (user, 2026-11-15)

Questionnaire on the Flatter worst ticks night's pre-research (22 questions, merged into 15 decisions, recommendations throughout; reports private, `~/projects/wargrid-overnight-work/flatter-worst-ticks/backups/pre-research/`).

- **Converter reports what it drops** (user, 2026-11-15): a fourth stdout table "skipped objects: template, count", sorted by count; roads collapse into one `road pieces N` line and non-start waypoints into `waypoints N`; bridge-flagged objects (flag 0x30) are marked `bridge`. A dropped bridge is a warning line, not a failure. Map JSON stays byte-identical; one test. The skip list per converted map goes into `docs/reference/more-maps.md`, one line per map.
- **Oil derricks first, then the decorations** (user, 2026-11-15, with the inbox item of the same day): the first tech building to add (capture, income); the other capturable buildings are not important. The importer also brings in decorations such as trees, with an art pass for them and a re-import of the maps. Listed in [packages](../packages.md), no design yet.
- **Civilian buildings and walls as pathing obstacles: listed, after P5 and P6** (user, 2026-11-15), since they touch pathing.
- **Defcon6 accepted as it is** (user, 2026-11-15): "buildable cells within 12" (625 is the size of the 25 x 25 window) stays a report-only hint, no gate; seats 5 and 6 at 620 and 617 are fine because every building slot is placed. Source cells are not subtracted. Defcon6's docks, about 7 cells from the starts, stay as in Zero Hour. Measuring supply distance to the source centre instead of its corner: later, as its own small change. Defcon6 is converted after the M9 start-spot rule.
- **Web WebSocket timing: one Mac check** (user, 2026-11-15): two Firefox windows side by side, local relay, timestamp prints (about 15 min, a visible window), with delay thresholds of send p95 5 ms (or clusters near 40 or 200 ms) and receive p95 50 ms; the web clock is ms resolution; the Deck over LAN only if the Mac shows something; Chromium is not measured. It joins the window batch after the worker thread A/B and the old-tag screenshots. One citation line (`emws_peer.cpp:126`) joins the Relay guards plan's Task 4 when that plan is rebased on P2.2.
  Run 2026-11-15 evening (Firefox, two windows, scratch tree `5847e15` with timestamp prints): the launcher accepts only `wss://` relay links (`join_link.gd` `relay`), so both windows used the live relay instead of the local one and the per-leg split (send to relay, relay to receive) was not measured. End to end, one window's send to the other's receive through the live relay: 12,523 pairs, p50 18 ms, p95 35 ms, p99 46 ms, one outlier of 314 ms; no clusters near 40 or 200 ms. **Closed: no send delay found** (user, 2026-11-15); the per-leg split stays unmeasured.

## Worker thread A/B and the sim boundary (user, 2026-11-15)

After the worker thread spike: the attended Mac Firefox A/B gave PARK (team gain 1.56 ms against threaded inline, late 2.68 ms, skirmish3v3 none); the Steam Deck Firefox rows (2 runs per arm, report-only) show team missed frames 49 % inline against 0 % in worker mode, with the worker job at 26.8 ms p95 of a 33.3 ms tick; Safari 27.2 booted the real threaded match scene (6 runs, digests equal); a native Deck profile of the team window puts the step's p95 in bot decision ticks and combat planning, with snapshot plus digest every 30th tick at 7.7 ms native. Evidence outside the repository (`~/projects/wargrid-overnight-work/worker-threads/`); an independent review and two design agents advised (reports in the same folder).

- **Not parked: the sim boundary comes next in the night lane** (user, 2026-11-15): the inline `SimPump` seam as night packages right after P2.2, before the P2.3a plan, instead of Later 3, so later packages build on the published view. The worker thread is wanted in production (user, 2026-11-15); it follows behind an off-by-default flag once the Deck decides.
- **Published result: a slot pool plus an event queue** (user, 2026-11-15): state in reused, tick-stamped slots (four with a previous and a current slot for interpolation; P4 decides between four slots and copying the interpolated fields), events and command results in a queue the main thread drains, since per-tick events cannot be latest-wins.
- **First seam task: reads on request** (user, 2026-11-15, corrected the same day): the per-input `snapshot()` reads in `orders.gd` and the one per offline command; the earlier "snapshot and digest only when read" rested on the spike's own cadence, not `main`'s. The rest of the boundary design and its answers: [Sim boundary design](../superpowers/specs/2026-11-15-sim-boundary-design.md).
- **The go rule decides on the Steam Deck** (user, 2026-11-15): Deck Firefox with at least 3 runs per arm as the decision row; `backlog_max` at most 2 (the queue cap); `tick_rate` at least 29.7; the tick-rate floor gets a tolerance and a test (today 29.9999 against 30.0001 fails).
- **Hosting headers are not a risk** (user, 2026-11-15): both web apps are our own; still open before the thread goes on: a mixed online match in worker mode and a fault probe in a release web build.
- **Parked with the worker thread: a background job with a fixed join tick** (user, 2026-11-16, backlog review; idea from the 2026-11-14 OpenTTD research, private): every machine starts a long computation (path burst, bot planning) at tick T on a worker on a copy of its input and joins it at a fixed T+k (OpenTTD link graph, `src/linkgraph/linkgraphschedule.cpp:33-81` @ `de9df409a7`); costs a threaded export, the job in the snapshot, and a slow device stalls everyone at the join. Revive only if the worker thread comes back.

## Cheaper step (user, 2026-11-15)

After the Deck profile of the team window (native, 3 runs: step p50 6.7 ms, p95 12.5 ms with bots; movement about 37 % and combat planning about 36 % of the step) and a research pass (Grok, `~/projects/wargrid-overnight-work/step-cost/research.md`, estimates not measurements):

- **A night package "Cheaper step" after the Sim boundary, before P5** (user, 2026-11-15; name proposed by the agent): four experiments, each measured on the Steam Deck (three runs, digests equal) and kept only on a measured gain: combat planning skips units whose cell, orders and targets did not change (estimate 0.5 to 1.2 ms native); an incremental target grid (lever F, 0.3 to 0.45 ms); active id lists for movers, collectors, salvagers and units due to fire (0.5 to 0.9 ms); bot decisions without the per-unit copy (1 to 3 ms off decision ticks).
- **Fork-join (lever I) becomes a native-only option** (user, 2026-11-15): GDScript group tasks are expected to gain nothing (Godot issue #117640, the `WorkerThreadPool` small-task warning); a GDScript group task over movement stays only as a kill-test after packed movement columns exist.

## Quick rematch slice 1 questionnaires (user, 2026-11-15)

Confirmed calls in the [design](../superpowers/specs/2026-11-15-p2.2-quick-rematch-design.md); the [plan](../superpowers/plans/2026-11-15-p2.2-quick-rematch-slice-1.md) carries the details.

- The relay reuses the room for a rematch: two client messages, `over` and `again`, and a relay `again` with `seat`; the wire change was approved as such, protocol number stays 2 (user, 2026-11-15).
- One `WARGRID_LOBBY_MS` (15 min) covers the lobby expiry, the start window before a seat's first tick and the park limit (user, 2026-11-15).
- Hello deadline 5 s; the 10 s silence rule stays for running matches (user, 2026-11-15).
- Esc cancels only while connecting; the Waiting page keeps its Cancel button (user, 2026-11-15).
- Slice 1 has no stats on the result panel and no protocol pings; the panel shows the outcome, Play again and Change setup (user, 2026-11-15).
- Shipped wording that the user may change at the playtest (agent): "The room closed", "Connecting… N s", "closes in M:SS".

## Result panel A/B (user, 2026-11-15)

After the P2.2 playtest; four variants from an art and UX review (private, `~/projects/wargrid-overnight-work/p2.2-rematch/result-panel-variants.md`) compared on a browser A/B page.

- **P2.2 ships variant A** (user, 2026-11-15): the card fixed, opaque `#2a2a2a` with a 1 px `#808080` border, 24 px padding, 30 px ExtraBold outcome, 144x36 buttons 12 px apart and centred, black 60 % dim; a waiting Play again turns grey (`#666a6c`) instead of a dead amber.
- **The status row is always reserved**, offline too, so the card keeps one height in every state (user, 2026-11-15).
- **Labels stay "Play again" and "Back to menu"** (user, 2026-11-15); "Back to menu" replaced "Change setup", which was confusing; "Rematch" and "Leave" were compared and not taken.
- **Target look for slice 2 and P2.3a: variant B, the match slab** (square, HUD v4 tokens, a 4 px edge in the winner's colour, stats as 2x2 rows, black 40 % dim), **with the buttons centred** instead of bottom right (user, 2026-11-15); built with the stats in slice 2 on P2.3a's shared theme variations, not as overrides in the panel.

## Relay guards questionnaire (user, 2026-11-15)

The plan was rebased onto `main` `ee2f353` after P2.2 (private, `~/projects/wargrid-overnight-work/flatter-worst-ticks/backups/relay-guards-plan/plan-rebased.md`, 19 collisions handled); 29 questions, all answered as recommended except Q10.

- **Lead bound:** maximum delay 4 as its own constant (Q1); refused with the new reason `too far ahead` (Q2); the existing conformance case `start_window_ends` gets seat 2 sending ticks 4 to 8 then pings (Q28).
- **Hash comparison:** only the hash honest clients send per tick is recorded, cleared at every leave and rematch (Q3); `DESYNC` logged at the first mismatch per room, plus fields in `MATCH END` (Q4); the hash field is added to the three Go tests that build tick messages positionally (Q29).
- **`MATCH END`:** room-wide maxima `seatN_max_frame` and `seatN_peak_bps` next to today's counts (Q5), peak per fixed one-second window (Q6).
- **Limits:** per-IP rules off without a configured header (Q7); `Fly-Client-IP` on fly (Q8); IPv6 keyed by /64 (Q9); **16 sockets per address** (Q10, against the recommended 8, for shared addresses); joins burst 10 then 1 per second per address (Q11); global join bucket a fixed production value, burst 20 and refill 20 per second, with the conformance suite pacing its hellos or using a test-only override so suite growth never moves the production limit (Q12, revised after an independent review the same day); an empty unknown-match bucket closes without a reply (Q13); a 4096-entry table that reclaims idle entries, else `relay busy` (Q14); refused after the upgrade with a reason (Q15); a request without the header skips per-IP rules (Q26); the header reaches `fly.toml` with the approved deploy that checks a forged header is overwritten (Q27, Q22).
- **Players and client:** reasons shown as `Relay: <reason>` and explained in the player docs (Q16); an order that would push a frame past 64 KiB is refused with a HUD note and the reject sound (Q17); the headless client keeps the plain 5 s silence rule (Q30).
- **Batch size guard** (user, 2026-11-15, after the review): with `WARGRID_BATCH_MS` on, the relay joins the other seats' frames into one message (`sender.go`), and five full 64 KiB frames in a 3v3 exceed the client's 128 KiB receive buffer (`relay_transport.gd` `BUFFER_BYTES`); Relay guards adds a guard (cap the batch below the client buffer, or flush early) with a test.
- **Review notes:** Q10's 16 also covers M9 seat resume and a LAN party; Q26 and Q22 follow it (the forged-header check needs 17 sockets).
- **Proxy and CI:** faults hold, slice, reset and blackhole only (Q19); `go vet`, `go test -race` and golangci-lint for the proxy (Q20); the extra netplay scenarios join CI if the job stays under 20 minutes, else `spike` on Linux only (Q21); no `NETCLIENT WAITS` line, one proxy process per seat (Q23, Q25); a fresh proposed night-settings copy for the run (Q24).
- **Readiness round (user, 2026-11-16):** plan rebased onto `main` `52017fd` (private, `~/projects/wargrid-overnight-work/relay-guards/plan/`) and reviewed again; three new questions, all answered as recommended: the batch size guard flushes early before a joined message would pass 65,536 bytes, the relay's frame cap (Q31); the conformance suite paces its dials 50 ms apart so it stays under the fixed global burst, no test-only relay setting (Q32); a refused flood of orders keeps the shared prefix, "Rejected: Too many orders at once; wait a moment" (Q33). Discussion round the same day: a seat the relay throws out in a 1v1 gives the other player the opponent-left Victory, and P7's result panel says why; the batch size guard stays in Relay guards although the client still cannot split joined frames; the package moves to between P12 and P2.3a while its plan is fresh; the acknowledgement voice before a refusal becomes F29, a rider on P2.3a.

## Player-experience review (user, 2026-11-16)

First full review by the [player-experience reviewer](../../.claude/agents/player-experience-reviewer.md) (docs, UI code, mock-ups, a render of `main` 36aa180):

- **Command card:** StarCraft II style (fixed command cells, buildings behind one build key in a sub-grid), because the 3-row grid put the 5th build cell on A, Attack Move ([blueprint Controls](../blueprint.md#controls-small-task-after-converted-maps-user-2026-11-08-not-designed), P2.3b in [packages](../packages.md)).
- **Order:** P2.2 slice 2 stays before P2.3a, although the shipped HUD is still a debug readout (raw ids, `Tick`, `#id`); P2.3a follows it.
- **Pan while placing:** rider in P3.
- **Opponent left mid-match:** [F27](../STATUS.md#findings-list), fixed in P2.2 slice 2.
- **Missing prerequisite by name:** rider on P2.3b's card (pulls that slice of the Order controls rider earlier).
- **P3 before the art packages?** Decided by a timed Ashfall playtest ("watch your army fight, then queue a unit at base"); if it hurts, P3 and control groups move right after P2.3b.

## Online teams refinement (user, 2026-11-16)

Questionnaire that split M9 into packages; record and gates in the [online teams design](../superpowers/specs/2026-11-16-online-teams-design.md), placement in [packages](../packages.md). The bot restructuring notes from 2026-11-15 (private) were treated as proposals; only the answers below are decisions.

- **Goal:** friends play together online soon; polish and hardening follow in later packages.
- **First release:** friends against bots, at least you and one friend: 2v2, two friends against two bots, with today's bot; online team play does not wait for the M8 bot, fog, the ground batches, movement or art. Offline team matches (you and an allied bot against two bots) ship in the same package.
- **Setup:** the host picks the map and each bot's faction before Create match, the match starts when everyone has joined (no ready step until the ready room); only maps with at least as many starts as seats (Dry Wells hidden for 2v2); teammates start on neighbouring spots ([lobby questions](../questions/next-m9-lobby.md) Q1 b); a plain version-mismatch message, its wording and look picked on a short A/B.
- **Bots online:** the host's game runs the bots and sends their orders inside its own frames (OpenRA's model, `OpenRA.Game/Player.cs:216-224` @ `b4d95a5671`); when the host leaves, the lowest remaining seat takes them over (with drop recovery). Idea for a later, much stronger bot (user, 2026-11-16, not decided): a hidden server seat that runs the AI, evaluated at M8 planning.
- **Leaving and drops:** a teammate who quits or drops for good ends the match with a clear result panel in the first release; later their units, buildings and money go to a teammate, also when a dropped player's 60 s grace runs out ([dropped players](../questions/next-m9-drops.md) Q2 a, Q4 c, Q5 a). A defeated teammate keeps watching and may leave without ending the match. A dropped player: the game freezes with "Waiting for <player>" and a countdown, as Zero Hour and lockstep games do (Q1 a), and resumes when they return; short drops and relay restarts recover in one package before 3v3 (relay restarts superseded the same day, see "Relay availability questionnaire" below); peer quality notice with it. A brief hiccup in the first release behaves as 1v1 today.
- **Order:** 2v2 co-op after P2.3a (the agent recommended right after P2.2); a night that lets a match continue after a leave comes first; then drop recovery and Three friends after P2.3b, before core movement; teammate takeover right after 3v3; the ready room after P6 (agent placement, approved with the arrangement), humans on both sides with it. Before 3v3: Relay guards, Adaptive input delay (its experiment run; adoption still only on a measured gain), fewer relay frames with machine sizing, relay restart recovery (superseded the same day, see "Relay availability questionnaire" below). Not needed for 3v3: match history, accounts, chat, public match list.
- **Gates:** the first release passes with native Mac and Firefox in a real friend session (Safari and Chrome report-only); the 3v3 gate needs Mac rows, Steam Deck report-only.
- **Lobby backend:** option B stays the direction; the ready-room package compares it with the relay-only option A.
- **Bots:** the bot attack test compares stock, gate and commit (0 A.D. Petra's commit-and-escalate) and ships a rule only if it wins both columns: every seat damages an enemy building where stock fails, and rows that end today still end; the leave night comes before it. No separate bot read function now: the fog package filters `bot_state()`. The other spikes from the 2026-11-15 notes are recorded under M8 as proposals.
- **Loose ends (same day):** if the timed Ashfall playtest moves P3 and control groups right after P2.3b, they go before P8; the timed hidden-tab check (F11) runs in P7's friend session; P7's result panel names who left, teammate or opponent; whether a browser or Deck player may host three bots is measured and decided at P9; when bot levels exist, an allied bot uses the same level and style as the enemy bots (one setting for all bots).
- **After the reviews (same day):** in P7 the host leaving, defeated or not, ends the match with the reason shown; after a teammate quits, Play again is hidden and Back to menu stays; the Play page's 1v1 and 2v2 choice, and whether 1v1 against a friend stays, is an A/B in P7's design; Cheaper step moves before P9, so two nights (Lighter relay frames, Cheaper step) sit between P8 and P9, an exception to the one-night rule; P8 shows three waiting texts (others, the dropped player, a relay restart; two since the relay restart text went, see "Relay availability questionnaire" below), appears only after a short stall and has a Leave match button that says what leaving does; in P9 the waiting view lists missing friends, the host can turn an empty friend slot into a bot, and a joined friend can leave; renamed: P8 Reconnect after a drop, P9 You and two friends vs three bots, P11 Friends against friends.

## Quick rematch slice 2 questionnaire (user, 2026-11-16)

Spec: [P2.2 slice 2 design](../superpowers/specs/2026-11-16-p2.2-slice-2-design.md); plan: [slice 2 plan](../superpowers/plans/2026-11-16-p2.2-slice-2.md); evidence: [verification, slice 2](p2.2-verification.md#slice-2).

- **Counters in the simulation, outside the snapshot and the hash** (user, 2026-11-16): the numbers on the result panel come from per-player counters the simulation keeps (`match_stats()`), never hashed, so no trace re-pins. This replaces the 2026-11-15 answer that the drawing side tallies them with no simulation change.
- **One row per player** (user, 2026-11-16), with units built, units lost and buildings lost; the local row is marked "(you)".
- **Units built** (user, 2026-11-16): a unit produced from a building's production queue; start units, rebuild-hole workers and free units from a finished building do not count.
- **Buildings lost** (user, 2026-11-16): finished buildings only; an unfinished site and a rebuild hole do not count.
- **Match length** (user, 2026-11-16): game time (ticks divided by the tick rate), shown as m:ss.
- **Opponent left mid-match** (user, 2026-11-16): the player who stays sees Victory, the stats up to the leave and the status "Your opponent left", with Back to menu and no Play again.
- **Online leave text** (user, 2026-11-16): "Leave the match? Your opponent wins and the room closes."
- **Quit** (user, 2026-11-16): a sidebar button on desktop builds, without a confirmation.
- **Focus outline by A/B** (user, 2026-11-16, stop gate A): variant A with the reviewer's gap tweak: a 2 px #e6e6e6 border, 4 px expansion (a 2 px gap of page colour), corner radius 9. Hover stays a background tint.
- **Hidden capture probe failed** (user, 2026-11-16): the offscreen capture window was visible for about 0.7 s (macOS ignores `--position`); the user accepted one flash for the A/B captures. The capture run caused about three flashes in all (the probe, a minimised start whose PNGs came out blank, and the final run).
- **Release** (user, 2026-11-16): to production after the test-app playtest.
- **Playtest card** (user, 2026-11-16): one focus card, "Result panel"; the launcher riders are an unscored checklist.

Agent's calls, not asked:

- While "Waiting for your friend…" Back to menu does not take focus, so a second Enter cannot leave the room.
- A quantity-2 order counts 2 units built; a rebuild-hole worker is never built but counts as lost when it dies; units buried with the last tunnel hub or their container count as lost.
- The status line keeps "Player N disconnected" beside the opponent-left panel.
- `left-mid` uses seat 2's clean close at tick 600 as the leave (the headless client has no `leave` message) and joins CI's exported netplay loop.
- Match length uses `Engine.physics_ticks_per_second`; the row label is "P<n> <faction name>".
- Keyboard pickers send focus to Start or Join after each selection; the playtest checks that this is acceptable.
- The match-slab look of the 2026-11-15 result-panel A/B (square card, winner-colour edge, dimmed world) waits for P2.3a's shared theme variations.

## OpenRCT2 review (user, 2026-11-16)

Source: OpenRCT2 review (private). Items that went into package rows and findings are noted there; these wait.

- **One validation result with an error code, shared by preview and execute** (user, 2026-11-16), later, beside the deferred "can I, and why not" simulation query (Round 2): today `sound_director.gd` matches the string "Insufficient credits", and `construction.gd` and `simulation.gd` produce it.
- **Deterministic per-seat command cap per tick** (user, 2026-11-16), later, M9 hardening: `lockstep.gd` applies every command; low value for friends-only, and it needs a protocol decision on what to reject.
- **Debug commands gated by a flag in the hashed start settings** (user, 2026-11-16), later, on demand: only when a playtest card needs big armies (the 210-unit row, P6).

## Zero-K review (user, 2026-11-16)

Source: Zero-K review (private). Items that went into package rows, the online teams spec and the session notes (private) are noted there; these wait.

- **Keyed modifier table for derived stats** (user, 2026-11-16), later, design input to ground batch A1 (veterancy and hazard fields): build it when the second multiplier source arrives, not before. The review's bot handicap idea is dropped: bots play fair and levels cut competence only.
- **Retreat stance that keeps the order queue** (user, 2026-11-16), later, M8 bots input beside the blueprint's retreat with hysteresis: a stance flag plus the saved order, so a retreating unit resumes its queue.
- **Per-match definition overlay** (user, 2026-11-16), later, M9 multiplayer balance revisit: it needs handshake and digest changes, so not before P7 to P9.

## OpenRA review (user, 2026-11-16)

Source: OpenRA review (private). Items that went into package rows, findings and the fog section above are noted there; these wait.

- **Hotkey contexts for the key-rebinding package** (user, 2026-11-16), later: A and S have two meanings (attack-move and stop against the P2.3b grid), a real overlap; the package defines contexts. See the key-rebinding item in the [second pass](#visual-and-ux-proposal-second-pass-user-2026-11-15).
- **Prerequisite list with `provides`** (user, 2026-11-16), later, design input to ground batch A1 (building prerequisites): `construction.gd:75` at `bb311c5` holds one prerequisite per building. Travelling shots (artillery flight time and minimum range) are already in A1.
- **Balance sheet generated from the registry** (user, 2026-11-16), later: before the M9 balance revisit.

## Relay availability questionnaire (user, 2026-11-16)

Eight rounds on the several-machine sketch in [relay scaling](relay-scaling.md#availability-to-start-a-game-user-2026-11-16); answered as recommended, with research asked for on the worker names and on monitoring. Nothing here is placed or built. It replaces the relay restart part of "Online teams refinement" above.

- **Goal:** availability means first that a server is always there to start a game. Matches are short and players can start again, so a match surviving a relay crash is secondary: worth building if it is feasible.
- **Relay restart recovery:** not in P8. P8 builds seat resume with a message shaped so recovery can be added later without another protocol version; recovery is its own later package if still wanted.
- **P9 still follows P8:** seat resume alone is reason enough before 3v3, where one dropped connection otherwise ends the match for six seats.
- **Reload or crash of a client:** counts as leaving for now; P8 covers network drops, where the game is still in memory. Coming back after a reload is a later package.
- **Cost:** paying a small amount is fine when the pricing is fair and the cost can be controlled; a free tier is not a requirement.
- **Second worker:** a second fly app in `fra`, with its own hostname. It covers a crash, a deploy and a full machine, not a fly or `fra` outage.
- **Always on:** both workers run all the time instead of suspending when idle; revisit if night 10 leads to a larger machine.
- **Outage of the platform or region:** accepted; the worker names are repointed by hand to a worker deployed elsewhere, from a short runbook.
- **Monitoring:** the workers check each other with a real game connection every few minutes and send a push through a configured webhook after repeated failures; no outside probe.
- **Drain trigger:** a signal to the relay process; the worker reports its remaining rooms on `/health`.
- **Relay deploys:** an own workflow started by hand, one worker after the other; game releases no longer deploy the relay.
- **Deploys:** the worker being deployed drains: it refuses new games, lets running matches finish for at most 60 minutes, then restarts.
- **Placement:** a new game goes to a worker picked at random; the client tries the other one when the first does not answer or is full.
- **Database:** the database, with Neon Postgres as the candidate asked about, holds durable data only (match history and statistics, playtest and desync uploads, later friends lists), never the live match. Creating, joining and playing never wait on the database; a lost row is acceptable. The choice of store stays the M9 hosting comparison.
- **Lobby (P11 input):** two lobby instances on the same pattern as the relay workers, so the store must allow two writers.
- **Placement in the plan:** recorded as a proposed package, unplaced until a backlog review.
- **Worker names:** built into the game as DNS names on the project's domain, one per worker, the first label matching the code's first character; the build knows the scheme and which slots to try. Moving a worker is a DNS change, adding one a new build. No list is fetched.
- **Override:** the prerelease relay field and the `relay` link parameter replace the whole list: exactly that relay, no fail-over.
- **Full worker:** each worker has its own limit and refuses a new game above it with `relay busy`, the reason the client treats as "try the other". The limit counts players, not rooms; the number comes from night 10's measurement (3v3 rooms times 6).
- **Lobbies on a draining worker:** they may still fill and start; the worker refuses only new games.
- **Play again on a draining worker:** off. The result panel hides the button and says in one line that the server restarts soon and the host can create a new game; a press that still arrives is refused.
- **Lobby seats:** an open lobby reserves all its seats against the player limit, so a game that was accepted can always fill.
- **Protocol change:** accepted that players on the old build cannot start a new game between the first worker's upgrade and the end of the second worker's drain, until they update. Order: first worker, then the new build, then the second worker; no worker speaks two versions.
- **Leave prompt:** in P8 the browser build asks before a reload or a close while an online match runs.
- **Player texts:** the five wordings proposed by the player-experience review are the starting wording for the package's design, not decided.
- **Push service and fly wording:** the service behind the webhook is chosen in the package's design; the fly facts stay labelled as not checked word for word until then.
- **Drain limit reached:** the remaining matches end without an earlier warning, with the reason on the result panel; no new relay message type (the existing `error` message carries the reason).

## Hypersomnia review (user, 2026-11-16)

Source: Hypersomnia review (private). Items that went into package rows, findings, the blueprint and the determinism rules are noted there; these wait.

- **Bot reaction delay as a level lever** (user, 2026-11-16), later, M8.1 bot levels input: the delay between seeing a threat and reacting cuts competence, as the other level levers do; it only means something once fog exists, because today's bot reads the whole state.
- **Keyed randomness dropped** (user, 2026-11-16): the draw stays one global stream. Revisit only if a "Cheaper step" experiment fails its digests because of draw order. The keyed generator on the [Cheaper step](../packages.md) row (2026-11-27) is an input to that package only, no general reopening (user, 2026-12-10).

## P12 Notes that never block questionnaire (user, 2026-11-17)

Inputs: the P12 research note (private), [F22](../STATUS.md#findings-list). Zero Hour has no playtest form, so each answer is a Wargrid tooling call.

- **No buttons** (user, 2026-11-17): only the action buttons go (Next match, End session, Save session, Discard, Close, Try again, Show in folder). The 1-5 score toggles stay, and so do the marker dialog's Save and Cancel.
- **Reached during a match** (user, 2026-11-17): the form merges into the checklist panel, one panel on the ` key, holding the checklist, the questions and this match's markers.
- **Never pauses** (user, 2026-11-17): an open form neither pauses offline play nor blocks orders; only the marker dialog keeps its offline pause.
- **Filled in** (user, 2026-11-17): text, a score, a manual tick or a marker. Automatic trigger ticks alone file nothing.
- **Sitting end** (user, 2026-11-17): a sitting ends when its file is written on quit (desktop) or downloaded (web); a new build id also starts a new sitting. Resume after a crash through `current.json` stays.
- **Web download** (user, 2026-11-17): on every return to the launcher when something new was filled in; a closed tab's notes stay in `user://` and download at the next start. Needs a browser check.
- **Desktop exits** (user, 2026-11-17): pause Quit, launcher Quit and closing the window all write the file.
- **Mid-match record** (user, 2026-11-17): written on each marker and at match end, with no timer and no state digest mid-match; the record carries an additive unfinished field, so the format stays 1.
- **Interrupted match** (user, 2026-11-17): a match cut short by a crash or a closed tab stays in its sitting, flagged unfinished, with no new UI.
- **Discard dropped** (user, 2026-11-17): no discard action is left; an unwanted file is deleted by hand.
- **Build path** (user, 2026-11-17): the checklist panel grows into the form, and the match in progress lives in the session as an unfinished match.
- **Field saves** (user, 2026-11-17): text fields save on Enter or when focus leaves the field, not on every keystroke.
- **Match end** (user, 2026-11-17): the panel opens by itself without taking focus, so the result panel keeps Enter.
- **Card picker** (user, 2026-11-17): the launcher's focus-card picker no longer locks while a sitting is open. Picking another card files the open sitting if anything was filled in, then starts a new one, the same way a new build does.
- **Saved hint** (user, 2026-11-17): passive text only. The panel footer shows "Saved" with the time of the last write. The launcher line under "Session open" shows the last filed path as selectable text on desktop, or "Notes downloaded: <name>" on web.
- **Earlier markers** (user, 2026-11-17): after Play again, the previous match's markers stay listed as "Last match", with comment fields, until the new match gets its first marker.

## P3 timed playtest (user, 2026-11-17)

The timed Ashfall playtest from the [player-experience review](#player-experience-review-user-2026-11-16), played by the user on desktop `main` `a7ba7ac`: from a fight in the enemy base, the trip back to the own base takes 3-4 s with the arrow keys, so 6-8 s away from the fight per round trip.

- **It hurts:** P3 moves right after P2.3b, before P8 and the art packages.
- **Scope:** minimap, H to the Command Center, control groups and Space to the last alert; edge scrolling and right-drag pan go to the Later item Pan with the mouse. The minimap beats edge scrolling and drag pan for long trips (user's view).
- **First minimap:** click or drag moves the camera, flash on attack, blank at low power; right-click orders on the minimap are not in it.
- **Merge:** P3 takes all of the Later item Minimap and attack alerts.
- **Name:** "See the whole map".

## P2.3a groundwork questionnaire (user, 2026-11-17)

Answers to a read-only gap map of today's HUD against HUD v5 (working notes `p2-3a-groundwork.md`, private), with research and player-experience reviews where the user asked. The nine map-mark, edge and canvas questions wait for map art round 6 (answered from round 6 on 2026-11-17: [map art shapes](map-art-shapes.md#p23a-see-your-selection-map-edge-canvas-and-marks)). Inputs for the P2.3a design, not a design.

- **Interim:** today's button column becomes one bottom-right slab until P2.3b; no queue row in P2.3a.
- **Window shapes:** the view is capped at 2.4:1 (2560x1080 and 3440x1440 fill the screen) and 16:10 (Steam Deck, MacBooks in fullscreen), the same online and offline; black bars beyond, a different shade from the canvas. Today's aspect is `keep`, so nobody loses width. Research found no RTS with a documented fairness cap (Zero Hour fork PR #1711 calls extra view an advantage). Rendered gate row at 2560x1080; headless layout tests at 1280x720, 1280x800 and 3440x1440.
- **A/B before the plan, one batched window session in the in-game lab (no offscreen probe first, user 2026-11-17):** the two colour token sets, the health-bar rule, value size 13 against 14 px, and the drag box: white outline with faint fill, green outline without fill, owner colour with low fill.
- **Plumbing:** tabular numbers through a `FontVariation` with `tnum`; `game/ui/launcher_theme.tres` grows into the one theme (superseded by "Theme split for now", user 2026-11-26: the launcher theme applies to the launcher only, the match keeps its own); the `view_player` rider happens in P2.3a.
- **Places:** online notices top centre; the F3 overlay, the playtest checklist and the note form drop down under the Playtest chip.
- **Panels:** enemy and allied buildings and units show name and health with their owner colour on the edge; enemy sites show no build percent (replaced 2026-11-19: they show it, [advisor review](#advisor-review-of-the-p23a-answers-user-2026-11-19)); one unit shows name and health only; health rounds up; kind rows in roster order; your stalled site reads a muted `PAUSED · NO BUILDER` in place of `UNDER CONSTRUCTION`.
- **Supply pile panel:** only `CREDITS LEFT` (boxes times 75; `Empty` at zero); docked and waiting counts dropped; "in line" stays on the collector's panel. Zero Hour's hover shows the dollar value left (GeneralsGameCode `InGameUI.cpp:2719-2727` @ afc2a103f). Piles are click-only.
- **Selection:** kind rows: click narrows to the kind, shift-click removes it (replaces "shift-click adds"; StarCraft II and Age of Empires IV remove with shift on the panel); no mixed unit and building selection in P2.3a, revisited with P3's control groups.
- **Refusals:** one line, a new refusal replaces it and restarts the 3 s; refusals a player cannot cause read "Order not possible" (raw text to the playtest log); one wording table for match and launcher; F30's quiet beep fixed with F29; placement refusals only after the click.
- **Dropped:** "You are blue (P1)" (an own-colour swatch replaces it, 2026-11-19, [advisor review](#advisor-review-of-the-p23a-answers-user-2026-11-19)) and the tick counter (F3 keeps it). Credits written `4,800`; the resume hint stays in the interim key-hint line.
- **Later riders:** for see your economy, collectors against an ideal count on the depot and a nearly-empty pile alert; for P3, a map mark on your own stalled sites.

## Bot vision (user, 2026-11-17)

What the bots are for. The open questions it raises are in [next-bots-fair-human.md](../questions/next-bots-fair-human.md). Levels, order of work and the top-level bar were settled on 2026-11-18 ([bot difficulty design](#bot-difficulty-design-user-2026-11-18)).

- **Purpose:** excellent bots for when friends are not available. Fair but challenging, not overwhelming.
- **Human feel:** bots feel like human players, with the same information, resources and game mechanics. No cheating. Whether "same mechanics" also rules out bot-only automatic unit behaviour was settled on 2026-11-18: it does (Q7 b, Q8 b).
- **Levels:** the highest level challenges a really competent human player; lower levels scale down the way some humans simply play worse. This differs from "the hardest should beat the user and friends regularly" (2026-11-05); the 2026-11-18 design replaced that bar. The user and friends expect to start on a medium level and work up; since 2026-11-18 that is Regular.
- **Order of work:** quick, effective wins soon; advanced work later. How soon was Q5: one small bot package once two or more changes pass their test, before M8 (user, 2026-11-18, [bot plan round](#bot-plan-round-user-2026-11-18)).
- **Later content (said separately the same day):** Supply Drop Zone, Hackers, the Black Market and oil derricks come later, and the bots must later make proper use of them, of general's powers and of the missing ground and air units.
- **Goal (user, 2026-11-28):** bots play like humans and do not cheat wherever possible; 100 % may not be reachable. The goal is great bots, better than other RTS games. Scope and levels: [M8 in the blueprint](../blueprint.md#m8--bots-worth-playing).

## Bot difficulty design (user, 2026-11-18)

A difficulty design from the user, settled in one questionnaire. It replaces "about five levels", "strong bot first, ladder after" and the top-level bar of 2026-11-05, and answers [next-bots-fair-human.md](../questions/next-bots-fair-human.md) Q1, Q3, Q4, Q7 and Q8 (Q2 and Q6 are overtaken). The fairness rules of 2026-11-05 stand.

- **Six levels, default Regular**, each with one line saying who it is for:

  | Level | For | What it does |
  |---|---|---|
  | Cadet | complete beginners | basic economy, little aggression, forgives the player's mistakes |
  | Recruit | casual players | working economy and combat, simple plans |
  | Regular | average RTS players | competent production, expansion and attacks |
  | Veteran | experienced players | stronger openings, scouting, timing attacks, unit control |
  | Elite | highly competitive players | efficient economy, coordinated tactics, adapts to what it scouts |
  | Nemesis | experts | the strongest fair bot we can build; professional strength is a direction, claimed only with evidence |

- **One bot, skill profiles:** one shared bot with a skill profile per level, not six bots. Levels differ in strategy, economy, tactics, use of scouted information, doing several things at once, and execution (reaction time and orders per minute within human limits). Higher levels decide better; they do not just order faster.
- **Weaker levels:** a lower level is weaker only by missing competences a weaker player lacks (scouts less, expands late, focuses fire worse, reacts slower), never by deliberately wrong choices, idle workers or slowness for its own sake.
- **Same rules for every level, Nemesis included:** same resources, costs, income and production rules as a human; fog of war and scouting respected once fog exists; no knowledge of hidden enemy positions or plans; no inhuman reaction or unit control; only ordinary game commands. Bot units follow the same automatic unit rules as human-owned units everywhere; where units should behave differently, it is a stance a human can also set, or an ordinary order (Q7 b, Q8 b).
- **Order of work:** one shared bot, built to Regular first as the baseline; then Recruit, Veteran and Elite; then Cadet; Nemesis improves continuously. Replaces "strong bot first, levels cut once from it".
- **Bot against bot:** benchmarks across maps, factions, styles and both seats check that each level beats the one below and catch regressions. A level ships only if it beats the one below by more than chance alone produces (the noise floor); otherwise it is reworked, or the ladder ships fewer levels until it does.
- **Human checks:** a one-tap rating after every logged match (too easy, close, too hard); about ten logged matches at Regular and at the top level first (Q4 b); win rates per level only once enough matches exist. The user's group is the first human data point and is recorded as such, not as a level's audience; testers of other skill levels follow when they exist.
- **What is not claimed:** bot-against-bot results alone do not show human-level skill. Elite and Nemesis are never weakened because the user and friends cannot beat them.
- **First human data (Q1 a):** the user and one friend each play two short logged matches against today's bot with the playtest helper, with the one tap after each.
- **Regular's bar (Q3 b):** about even against an average player of the user's group in their first matches, most matches close.
- **Later, not in the first plan:** opponent modelling and adaptation beyond reacting to what was scouted (Elite and Nemesis, long term).

## Bot plan round (user, 2026-11-18)

Answers to the open questions of [next-bots-fair-human.md](../questions/next-bots-fair-human.md) (Q5, Q9 to Q15) and to four plan details, asked in three selector rounds while the incremental plan for the six levels was written ([plan](../superpowers/plans/2026-11-18-bot-difficulty-levels.md)). Every answer took the recommendation.

- **Ship before M8 (Q5 b):** a bot improvement that passes its report card test ships before M8, as one small bot package once two or more have passed, so the recorded match traces move once per package. Replaces "all bot changes wait for M8, except a launch rule that passes the Bot attack test" (user, 2026-11-16).
- **Openings (Q9 b):** at every level the bot picks one of two or three openings per faction each match, from the match seed, and its first attack time varies.
- **"Feels human" (Q10 c):** both automatic checks on the bot's recorded orders (variety between matches, pace, delay before it acts, no fixed beat) and one question after each logged match (did it feel like playing a person: yes, partly, no; what gave it away).
- **Ally defends your base (Q11 b):** from P7 on, an allied bot's army at home comes when your base is attacked. An exception to "P7 ships today's bot" (user, 2026-11-16).
- **What the ally tells you (Q12 c):** in P7, a map mark and one line of text when the allied bot's army sets out, and a call when its base is under attack.
- **Ally comes along (Q13 d):** with the later bot team-play package, the allied bot sets out with you, toward the enemy you attack.
- **Asking the ally (Q14 b):** with the later bot team-play package, the map ping you would give a friend: the bot sends its next army there for a limited time and answers "coming" or "not ready".
- **End-game income (Q15 a):** the 2026-11-09 answer stands: Supply Drop Zone, Internet Center and the Hacker's money ability land in ground batch A; the blueprint's "placement not decided" is corrected.
- **Ladder bar:** a level clearly beats the one below when, over the ladder matrix (three maps, all faction pairs, both slots, five or more random start values per row), it wins at least 60 % of the decided matches, the low end of the 95 % interval of that share is above 50 %, and it is ahead in each slot on its own.
- **Level control:** appears in the launcher as soon as Regular and one more level pass the ladder; it lists only levels that passed, default Regular.
- **Bot report card:** placed as a night package in the free gap between P2.3b and P8 (the one Adaptive input delay does not take).
- **Bot attack test:** moved from between P9 and P10 to the free gap between P13 and P14, so a winning launch rule can ship before P9's 3v3 gate on Ashfall; its rule is unchanged (a rule ships only if it wins both columns).
- **Nemesis in the launcher:** until logged human matches give evidence (L3), the launcher shows a line that promises no skill tier, such as "The strongest fair bot we can build", instead of "For experts".
- **Regular's human bar (Q3 b):** met when, of about ten logged matches, six or more are rated "Close match" and neither side wins more than seven.
- **Levels before fog:** levels may ship before fog as profiles of today's bot (fair by symmetry: no side has fog yet); every level is re-measured on the ladder once fog and the bot's observation filter land. Fog still comes before the M8 bot.
- **Rate the bot:** the one-tap rating after bot matches is a backup task of night 8 Play on after a leave, so it exists before P7 changes the bot.
- **P7's unit-rule evidence:** the 2026-11-17 probe's result (no measurable strength difference) is enough for P7; the Bot report card re-checks it in its first report.
- **Research inputs kept:** Uriarte and Ontañón's fight test as B5's first evidence; a middle-skill player in the L3 human checks on purpose; the unread items (Pietikäinen's critique of AlphaStar's limits, GDC talk videos) are read when B7 is planned.
- **Left for M8 planning (unchanged):** the Zero Hour bot data re-read and the fate of origin's `spike-bots` and `spike-native-sim`.

## Sim boundary critique review (user, 2026-11-18)

A private design critique of the sim boundary and worker thread (2026-11-17, against `425aa44`), checked at `d108b90` after the SB4 merge: SB4 fixed its B1 core and B2; most other findings still hold, mostly in SB5 and SB6, which are not built.

- **Pump hardening before SB5a:** a new small night package, all testable inline: offline keeps its queue and preview request on a refused post (folds in F32's `post` part), a null `run_job` result publishes nothing and fails the pump, one "end the match" call that stops the pump on every exit path (leave, quit, window close) before it records, `record()` returns the command log so `recorder()` goes and `playtest_header()` stops building the log, a wider static check, nested cache freeze with the warm-up derived from the freeze list. SB5a shrinks back to the queue.
- **SB5 split:** SB5a is the thread, native and headless behind an environment switch; SB5b is the threaded Web preset, COOP/COEP headers, the preset-and-headers pairing check and the pause-menu toggle, on the test app only until a GO. Replaces answer 12's "both land in SB5".
- **PARK or DROP at SB6:** production stays on the no-threads build; the flag code stays and the suite runs under the flag in CI.
- **Owner-thread check:** the pump checks in every build that `run_job` runs on its owner thread (`push_error`, fail the pump). This is not the debug hash check answer 8 declined.
- **Desktop after a GO:** the worker is on by default on desktop builds too, the same as web (against the recommendation to keep desktop inline unless measured; the Mac verdict was PARK and worker mode shows each tick a frame later).
- **Answer 11 closed:** published views are never refilled; the pump publishes a fresh `Slot` per job and never writes one after publishing (about 0.8 µs each), and the "main may hold CURRENT and PREVIOUS only" rule goes, so P4 may keep a ring of poses. Reuse would save about 1 % of the unit rows and brings torn reads on a kept column.
- **Overtaken orders:** an order that was valid at the click and became impossible in flight is not reported as the player's mistake: silent for a target or unit that died, a neutral line for an emptied pile or a finished production entry; mistakes keep the beep. Applied in `match_screen._take_answers`, as a column in P2.3a's wording table.
- **SB6 timing:** the Deck decision goes early as a measurement; a GO is re-measured at the P6 and fog gates and at P9, and the switch stays until then.
- **Go rule rewritten before the SB5a plan, in one place (the spec's SB6 row):** refused posts and the longest run of refusals replace the backlog guard (which cannot exceed the queue cap); pace is judged on the worst two-second window as well as the average; report-only rows for tick arrival spread and answer latency; a no-harm row on a fast machine.
- **SB6 bench:** scripted input, the quality the automatic pick chooses and Low, offline rows without the 30-tick digest, the online cadence as its own row, a no-threads inline arm and an inline arm with the physics-step cap; one attended look at offline placement with the worker on.
- **Peer after a local fault online:** the other player gets "Your opponent left" and no result is recorded; the reconnect package (P8) counts it as leaving at once.
- **Adaptive input delay floor:** night 9 keeps the delay above the two to three ticks a worker client can have undrained.
- **Pump hardening also takes:** the SB4 leftovers (`Lockstep.finish_tick` refuses to send after the lockstep ended or for a tick that is not the last sent plus one; a reference test of a scene driver against a plain `advance(sim)` peer with hashes through the match end; `FakeTransport` applies the relay's frame-order rule; the preview request on one job per step call, not every catch-up job; STATUS F35, the sequence stamp only on request), the inline-testable SB5 riders from the SB4 review (`take` checks `tick == _next_tick`, a test for a receive that ends the lockstep while a job is undrained, the static-check gaps widened to any member access on a pump outside the two drivers with per-file counts), and one profiled team-load row through `SimPump.post` and `drain` beside the direct row.
- **SB5a keeps** the pairing guard and the catch-up cap riders. The two 25-units-per-cell tooling constants are a small tooling fix when `tools/zh_map/` or `tools/check_reference.py` is touched next.
- **Placed elsewhere:** STATUS F23 widened, F33 and F34 added (riders on P2.3b and P4); a scene-client netplay scenario as a night 8 rider; reading cross-script statics into locals as a Cheaper step rider (night 13).
- **Attended Deck session without threads, before the SB5a plan:** the inline arm at the automatically picked quality, at Low, and with `Engine.max_physics_steps_per_frame` at 1 or 2.
- **SB5b gate:** before production switches to the threaded build, open the threaded test app from a link in each chat app friends use, and one listen check.
- **SB5a inherits list** recorded in the spec now, one line per item with its source.
- **Fresh Slot per job** (answer 11) lands in Pump hardening; **room before `take`** (a refused post ends an online match, so with SB5a's queue cap the driver checks for room first and clears the pending-build flag when a pump stops or fails) is on SB5a's inherits list.

## P2.3a A/B lab picks (user, 2026-11-18)

Four questions from the [A/B lab spec](../superpowers/specs/2026-11-18-p2-3a-ab-lab-design.md), judged from pictures and clips rendered at 1280x800 in the round 6 look, plus a browser build of the lab, on an office screen and a phone.

1. **Colour tokens: set A** (the HUD v5 tokens, unchanged; [Colour tokens](hud-v5-layout.md#colour-tokens)).
2. **Health-bar rule: A, "damaged or hovered".** A unit shows its bar when damaged or under the mouse; selected healthy units show none. This replaces today's "selected, damaged or hovered" (`WorldView.shows_health`) in P2.3a. Zero Hour's rule is "selected or hovered".
3. **Number size: B, Numbers 13/700** (v5, unchanged; [Type scale](hud-v5-layout.md#type-scale)). Preferred on an office screen, but the owner was unsure. It gets one look on the Steam Deck's 1x screen in the P2.3a playtest and switches to 14/700 if numbers read poorly there.
4. **Drag box: A, white 1.5 px line, no fill**, over the white-mark under-stroke rgba(14,18,22,0.78) drawn 2 px wider, with the live corner-tick preview on own units the release would pick. Today's green box goes.

Finding, not a decision (agent, 2026-11-18): in the lab, a framed health bar (1 px owner frame, black track, 24x3 fill) only keeps frame, track and fill apart at zoom 0.5 when drawn in screen space, snapped to whole pixels, at its zoom 1 size. The P2.3a design must decide the bar's size per zoom.

The owner colours against `sel` `#60e5ed` are computed in [Owner colours against `sel`](hud-v5-layout.md#owner-colours-against-sel).
- **Confirmed in motion** (user, 2026-11-18): in the browser build of the lab, started on the picks, the owner checked health bars A in the live fight, hover and drag box A with its corner-tick preview, and kept all four picks.

## P2.3a design round (user, 2026-11-19)

Questionnaire rounds while the P2.3a design was written, each with the Zero Hour default and a recommendation; inputs from a read-only survey at `main` `62e6b3c`.

- **Split into three packages:** P2.3a1 See your selection (theme, stretch cap and anchoring, top strip, chips, interim slab, the whole selection panel, click priority, `view_player`, the HUD gate rows), P2.3a2 (refusal line and wording table, F29, F30, the Esc menu) and P2.3a3 (white marks, hover ticks, drag box, rally and target line, map edge and canvas, health bars, the damaged-army row). P2.5 can start after P2.3a1. Reason: the full row is about 16 tasks, more than one 15 to 20 minute playtest covers, and separate rendered rows tell `expand` from the new marks.
- **Documents:** one design spec for the whole row; the implementation plan for P2.3a1 only; P2.3a2 and P2.3a3 get their plans when they start.
- **Palette A on the bodies in P2.3a1:** palette A's owner colours move into `palette.gd`, so the panel edge and the bars match the units they describe; Neon removal and the shapes stay in P2.4. Costs one re-pin of the world-batch colour goldens and SH15.
- **HUD rebuilds on change:** the strip and panel rebuild only when their inputs change (selection, health sums, credits, power), with a headless test that counts rebuilds; the Deck pair measurement (HUD off against on, low-end report §8.7, private) waits for the next Deck session.
- **Window bars black:** the bars beyond the 2.4:1 and 16:10 caps stay Godot's fixed black `#000000` (the renderer paints them; no own bars), against the canvas `#08090A`; the 2026-11-17 "a different shade from the canvas" is met only nominally (contrast 1.05:1), which the owner accepted.
- **Hover any owner:** own, allied and enemy units, buildings and piles hover through the same pick as the click, so hover and click always name the same object (Zero Hour: any owner's object under the mouse shows its bar).
- **Front-most wins** (replaced below by own units first): where units overlap, a left click picks the front-most drawn one whatever its owner (Zero Hour's ray pick); replaces today's own-first rule.
- **The HUD blocks the map:** a click on a panel, the top strip or a chip never selects or orders on the map, and a drag box skips units whose anchor lies under a panel (Zero Hour does the same).
- **Power line on producers only:** only power plants show a `POWER +n` line; buildings that use power show name and health (as drawn in HUD v5; Zero Hour shows none).
- **Enemy sites by name** (replaced below: sites show their percent): a selected enemy or allied construction site shows its plain name and health, no label and no percent (Zero Hour's under-construction view is for own sites only).
- **Collector status label** (idle count moved to the header below): one selected collector shows a muted caps label on its name row for every phase (`TO PILE`, `WAITING AT PILE · 2ND`, `LOADING`, `TO DEPOT`, `WAITING AT DEPOT · 1ST`, `UNLOADING`, `IDLE`), not only the place in line; the panel stays 62 px; a collector kind row in a multi-selection adds its idle count (`Supply Truck · 1 idle`). Replaces "(2nd in line)" on the collector panel. Zero Hour shows no text (the truck's cargo shows full or empty); cargo on the map comes with P2.5. Mock-up drawn 2026-11-19 in the HUD v5 stylesheet.
- **Open until the advisors report** (closed below: kind row): whether one kind with many units shows a kind row or the one-unit layout with a count.
- **Power plant forecast** (replaced below by the full pair): while a power plant is armed, the strip reads `POWER 8 / 10 → 8 / 15` (the available side grows), the same form as a building that uses power (`8 → 11 / 10`).
- **Short credits forecast** (replaced below by `700 short`): an armed building you cannot afford reads `CREDITS 500 → −700` with the after-value in amber (cannot afford is on amber's list).
- **Kind row hover:** a hovered kind row steps its fill up one shade (`panel2`), no outline; cyan stays for selected.
- **Offline freeze notice:** a failed offline pump shows "Match stopped: game error. Please report it." at the top-centre notice spot (the online wording); the raw reason goes to the log.
- **Type scale 12, 13, 14, 16, 24, 30:** the launcher snaps to it (15 up and 17 down to 16, 23 to 24, 30 stays), slightly larger for the Deck's small screen; launcher layout tests at 1280x720 must still fit.
- **HUD benchmark rows in the CSV only:** the new rendered HUD rows go into `perf-history.csv` and the ledger's history; the README chart and status table stay as they are.
- **No right-click remove-one on selection rows (non-goal):** shift-click removes the kind; per-unit removal (Zero-K's right-click, proposed by the 2026-11-16 Zero-K review) is revisited with control groups.
- **Owner name in the panel waits for P7:** P7 brings more than one opponent and adds a muted owner label then; 1v1 needs none.
- **An accepted order clears the refusal line:** when the next order's answer is accepted the stale reason goes; otherwise the 3 s timer ends it (Zero Hour's messages only time out).
- **Not enough credits on the line:** "Not enough credits" shows on the amber line with the voice, no beep (Zero Hour: the voice plus a silent text message).
- **One line and one beep per frame:** many refusals in one frame (for example the order cap) show the last reason once with one beep.
- **Neutral overtaken line:** an overtaken order's line uses the refusal slab and place with muted text, no amber square and no sound.
- **Missing prerequisite names the building** (wording replaced below: `Needs Power Plant`): "Needs a Power Plant", from the definitions, the same words P2.3b's cell card uses.
- **F30 level by ear:** the refusal beep (measured about 10 dB under the music and 16 dB under the voices, −40 LUFS after the bus) gets its new level on a labelled listening page in Firefox, +6, +10 and +14 dB against music and voices, +10 as the starting point.
- **Wrong code during a flood, launcher wording:** a Join closed after hello and before welcome reads "No answer for that code. Check the code, or try again in a minute."; no relay change.
- **F29's online lag as a card question:** the decision stands (offline the voice comes in the same frame, online at least about 133 ms after the click; Zero Hour plays it at the click); the P2.3a2 card asks whether online orders felt slow to answer.
- **Esc menu in two columns:** Resume, Back to main menu and Quit on top; below, Audio on the left and Graphics and Playtest on the right, as the launcher's Settings body, from one builder shared with the launcher; fits 1280x720.
- **No Fullscreen in the Esc menu:** the Display section stays in the launcher (Zero Hour changes no display settings during a game).
- **Inspected objects get the white mark:** a selected enemy or ally shows the same white diamond or footprint as your own selection; the panel edge says whose; the red boxes go.
- **One attack X** (replaced below by a reticle): one white X on the target whether the unit fires or approaches.
- **Health bar size per zoom, floor rule** (reopened below: decided in P2.3a3 by capture): the bar is drawn in screen space on whole device pixels with pixel step `max(1, floor(zoom × window scale))`; at 720p and 800p this is the lab look (28x7 at zoom 0.5 and 1, 56x14 at zoom 2), at 1080p it gives steps 1, 1, 3 (Zero Hour: fixed 3 px height, width follows the zoom).
- **Move ring 18 to 4 px on wall time:** the confirmation ring closes from radius 18 to 4 (half as high) linearly over 0.4 s of real time, so it stays smooth and plays during a pause.
- **Drag preview on today's all-units rule:** the corner-tick preview ships on today's rule (every own unit in the box, never buildings, as Zero Hour); tiers or binary is decided after a playtest with the preview visible; card question: did builders or collectors end up in a fight by accident.
- **Open until the advisors report** (closed below: constant screen width): mark line widths when zoomed out (fixed screen width or scaling with the zoom).
- **Carried mark sizes decided as drawn:** selection line 1.25, hover ticks 0.32 of an edge at 1.5, attack X arm 6 line 2 lifted 8, rally pole 24 with a 10x9 flag, line from the door 1.25 and foot ring 4x2, dashed target line 1.25 with 6/4 dashes (map art round 6 values); the P2.3a3 offscreen captures get a reviewer check against the mock-ups and the owner looks once in the playtest.
- **One under-stroke rule:** every mark's under-stroke is 2 px wider than its white line, buildings too (1.5 over 3.5, not the drawn 4.5).
- **Refused placement, X on every cell; ghost in P2.3b:** the simulation answers once per footprint, so a refused footprint outlines every cell with the X; the 55 % ghost comes with P2.3b's placement work.
- **Resume outline as white ticks** (replaced below by a dashed footprint): a building you can resume shows white corner ticks on its footprint instead of the green outline; crate squares wait for P2.5; debug destination crosses stay.

### Advisor review of the P2.3a answers (user, 2026-11-19)

Two advisors (the player-experience reviewer and a researcher over the engines in `~/projects` and primary web sources, each on Opus, reports private) checked every P2.3a answer above and in the earlier P2.3a sections. Changes the owner took:

- **Own units first on overlap** (replaces "Front-most wins" above): the full click rule is tier first (unit, building, pile, ground), then own before others, then front-most; hover uses the same rule. Reason: Zero Hour's front-most ray pick runs with left-click orders (GeneralsGameCode `GlobalData.cpp:1057` @ afc2a103f), so under Wargrid's left-select a front-most enemy would replace the selection in melees; OpenRA keeps own before enemy within a tier (`OpenRA.Game/SelectableExts.cs:36-46` @ b4d95a5671).
- **Enemy and allied sites show their build percent** (replaces "Enemy sites by name" above and the 2026-11-17 answer "enemy sites show no build percent"): a selected site of any owner shows `UNDER CONSTRUCTION` and the percent; `PAUSED · NO BUILDER` only on your own. Reason: Zero Hour draws the percent above every visible site of any owner (`Drawable.cpp:2751,3651-3679` @ 0a05454), and once P2.5 takes the map text away the panel is the only place left.
- **Resume cue as a dashed white footprint** (replaces "Resume outline as white ticks" above): the 6/4 dashed style around the footprint, because hover already draws white corner ticks.
- **Shift-click toggles on the map:** shift-click on a selected unit removes it, on an unselected one adds it; shift-drag still adds; so shift reads as toggle on the map and on the panel.
- **One kind shows a kind row** (closes the open item): `12 selected · 1 kind` and one row; the identity block always means one object, rows always mean groups (Zero-K and 0 A.D. use the single layout only for exactly one unit). Correction: Zero Hour shows the first unit's portrait for every multi-selection; its same-kind check is dead code (`ControlBarMultiSelect.cpp:274-293` @ 0a05454, read only).
- **Mark lines keep a constant screen width** (closes the open item): lines and under-strokes keep their zoom-1 widths (1.25 over 3.25, buildings 1.5 over 3.5) at every zoom, times the window scale; shapes, lengths and positions still scale with the world; dashes keep 6/4 screen px (OpenRA and Recoil draw marks at fixed pixel widths; WCAG 2.2 Understanding 1.4.11 warns that thin lines antialias faint).
- **Power forecast as a full pair** (replaces the two forms above): `POWER 8 / 10 → 11 / 10 LOW POWER` for a building that uses power and `POWER 8 / 10 → 8 / 15` for a power plant.
- **Idle collectors in the header** (replaces the row suffix above): `9 selected · 2 kinds · 1 idle`, shown only when a selected collector is idle; `Supply Helicopter · 1 idle` measured 157 px against about 146 px of row room.
- **Attack target as a reticle** (replaces the white X of 2026-11-15 and "One attack X" above): a small white ring with four inward ticks over the under-stroke, one state, so X keeps one meaning (blocked); its sizes are an agent proposal checked in the P2.3a3 captures.
- **Health bar step decided in P2.3a3 by capture** (reopens the floor rule above): P2.3a3 starts with an offscreen pair at 1920x1080, zoom 1, on a damaged army, floor against the lab's round rule; the owner picks from the pictures. The two differ only at 1080p, zoom 1.
- **Short credits read `700 short`** (replaces `500 → −700` above): `CREDITS 500 → 700 short` with `700 short` in amber, the cell card's phrase.
- **`Needs Power Plant` without an article** (replaces "Needs a Power Plant" above), on the refusal line and on P2.3b's cell card.
- **Own-colour swatch in the top strip:** an 8 px square in your slot colour at the strip's left until the intro band ships (the intro band has no slot yet, so a new player otherwise learns their colour only by selecting something). Amends the 2026-11-17 "Dropped: You are blue (P1)".
- **Kind rows show the hand cursor:** the `panel2` hover fill stays and the pointing-hand cursor shows over rows, because the fill step is only 1.09:1.
- **Uppercase 12 px labels checked on the Deck:** looked at in the same Deck session as the 13/14 px numbers (8.7 px cap height at scale 1 against Valve's 9 px guideline, whose em-or-glyph meaning is not stated); raised to 13 px only if they read poorly.
- **Freeze notice gives the way out:** "Match stopped: game error. Please report it. Esc: leave the match."
- **Later settings item:** a health-bar "Always" option (OpenRA, Age of Empires IV and StarCraft II offer one); not in P2.3a.
- **Drag tier rule drafted in the spec:** written now so the playtest answer can be applied at once; P2.3a ships today's all-units rule.
- **Record corrections (agent, 2026-11-19, from the advisor review):** 17 to 16 px is a step down for the launcher's primary button, not up; the HUD v4 note that the 12 px floor meets XAG used font size, but XAG 101 measures body height (Public Sans 12 px is 16.5 px body at 1080p, 13 px is 17.8 px; the 115 % interface option gives 18.9 px); the green-yellow-red health fill is the one named exception to "no red on the map"; the move ring starts on the order's acceptance (F29); the F29 card question is worded neutrally ("Online, orders answered: at once / slight delay / too slow"); a refused footprint crossing out every cell is placement debt for P2.3b; blocked costs stay normal text and only the hovered shortfall turns amber (P2.3b cell card).
- **Idle means doing nothing at all:** a collector reads `IDLE` and counts in `· n idle` only when it is not gathering, not moving, not building and not inside a transport; a collector on another task shows that task (`MOVING`, or `BUILDING` for a Laborer), told from the published view without a simulation change. Reason: any other task sets the simulation's collector phase to `idle` (`Simulation._detach_task`), so a building Laborer or a truck on a move order would otherwise read idle (builder check, 2026-11-19).

### Spec review follow-ups (user, 2026-11-19)

Questions from the builder check and the three spec reviews (player-experience, a fresh Opus correctness reviewer, Codex gpt-6.2-astra high; reports private).

- **The refusal line comes in P2.3a1, its words in P2.3a2:** P2.3a1 builds the amber line at its final place with the timer, replace and clear rules, showing today's simulation text, so the P2.3a1 release never beeps without a reason; P2.3a2 adds the wording table, F29, F30 and the launcher words.
- **No place number in the collector's waiting label** (replaces `· 2ND` and `· 1ST` above): `WAITING AT PILE` and `WAITING AT <drop-off>`, because the simulation orders the line by arrival tick, which the view does not publish (today's map label counts lower ids and can be wrong too).
- **Drop-off by its own name:** the collector label names the drop-off building from the definitions (`TO SUPPLY CACHE`, `WAITING AT SUPPLY DEPOT`), not "depot" for every faction.
- **Armed button look while placing:** the armed interim slab button shows the cyan armed look (`panel2` with a 2 px `sel` inset), the look P2.3b's card cell will use, because today's "Place: <name>" text goes with the label (Zero Hour keeps the armed button highlighted).
- **`· 1 idle collector` in the header** (amends the header form above; plural `collectors`), so the count does not read as idle units in general.
- **Piles hover with corner ticks** on their footprint, so hover always shows what a click picks.
- **Kind rows hold under the pointer:** while the pointer is over the panel, the row layout holds (a dead kind's row stays, greyed, count 0) and reflows when the pointer leaves, so a click never lands on a shifted row.
- **The launcher stays uncapped** (confirms the 2026-11-14 decision after two advisors, player-experience and research, both recommended it): the launcher fills any window with `expand`; the 2.4:1 and 16:10 caps apply only in the match and the benchmark. Reason: the caps bound the online vision edge and the draw cost, which a menu does not have, and Godot's black bars would stand out on the launcher's grey while staying near-invisible against the match canvas. Guard: the cap handler never runs while the launcher is open, and returning to the menu resets the size to 1280x720 as well as the aspect.
- **HUD built as a new node with a narrow input** (approach picked by the owner from three, 2026-11-19): a Control node with one update call, signals out and no side effects, text-pinned tests moved to node ids first; against panels beside the old label and promoting the lab panel as is.
- **Palette A green against `ally` moves to P3's minimap** (moves the open item placed on P2.3a on 2026-11-17): the `ally` token appears only in the Full set (ping arrow, minimap dots), so no P2.3a screen shows the pair; decided where it first appears, with the numbers carried (ΔE 15.0, 7.8 under simulated deuteranopia, bar 20).
- **Kind-row hint line:** one muted line among the interim slab's key hints ("Rows: click narrows, Shift-click removes"), going with them in P2.3b.
- **Day-lane order P2.3a1, P2.3a2, P2.3a3, then P7:** back to back, so the mixed old and new look lasts days, not weeks; P7 moves back about two packages; night 8 Play on after a leave takes the first free night gap after P2.3a1 (it does not need the HUD).
- **Esc chip shown only when Esc opens the menu:** it hides while Esc would first back out of a placement, a selection or an inspection; hidden often, never wrong.
- **One owner look at the P2.3a1 state pictures** before the HUD tasks start, after the player-experience reviewer's check.
- **A missing or clamped 2560x1080 run leaves the P2.3a1 gate pending** for the owner (another host, an offscreen run labelled as such, or accept without it); no silent fallback.
- **Package names:** P2.3a2 "Know why an order failed" and P2.3a3 "Read the battlefield"; P2.3a1 keeps "See your selection".
- **Interim build menu in fewer columns:** the slab keeps the command card's future 432 px width, so the build menu takes as many columns as fit the longest labels (likely two) and grows taller until P2.3b.
- **Development notes' Start here** gets its missing entries (P2.2, P12, Sim boundary, the A/B lab, P2.3a) in P2.3a1's docs step.
- **Offline freeze signal:** whether the driver may take one more pump access than the boundary check pins goes to a research round (the engines in `~/projects` and the sim boundary critique, private) before the plan.
- **Spec approved** (user, 2026-11-19): [P2.3a design](../superpowers/specs/2026-11-19-p2-3a-see-your-selection-design.md), with the freeze signal's mechanism left to that research round.
- **Offline freeze signal through a pump `failure()` call, offline pin 9 to 10** (after research over the code and the sim boundary critique, the engines in `~/projects` and SB5, judged by Fable 5.2; reports private): the pump keeps the first failure reason (job kind and last published tick; the real cause is Godot's own script error line on stderr, which GDScript cannot catch) and returns it from one main-thread call, `""` while healthy or stopped; the offline driver logs it once with `printerr` and shows the freeze notice in the same frame; the pinned count in `tools/test_sim_boundary.py` changes in the same commit with its reason. SB5a reuses the same call for its own detectors, because there a refused post can mean a full queue. The leave path's null read on a failed pump (`record()`, `flush()`) is fixed in the same task.
- **The match record names the failure:** the playtest match record's `end` field reads "sim pump failed: <reason>", so a friend's report keeps it when stderr is lost.
- **The freeze notice stays in P2.3a1** although release builds may raise no script error, so in friends' builds it may first fire once SB5a's detectors (stall, dead thread, owner-thread check) exist; P2.3a1 delivers the tested channel.

### P2.3a1 plan questions (user, 2026-11-19)

Asked with the [P2.3a1 plan](../superpowers/plans/2026-11-19-p2-3a1-see-your-selection.md) after its three reviews; the owner took the recommendation each time.

- **Launcher theme snapped whole:** Task 3 snaps all of `launcher_theme.tres` (radii 5 to 2, the focus ring, paddings onto 4, 8, 12, 16, 24, 36); `launcher.gd`, `launcher.tscn` and `result_panel.gd` snap only where edited.
- **Match surfaces keep 12 px:** the pause menu, the playtest checklist and note form, the F3 overlay, the focus card and the slab buttons until the slab task keep 12 px and today's control styles, with square corners, through small type variations.
- **Playtest helper beside the slab at 1280x720:** the checklist's height is capped to the space above the interim slab (it scrolls), and the note form opens left of the checklist when there is no room below, so the helper never covers a button.
- **No power group without power:** a faction with no kind that uses or makes power (FRC today) shows no POWER group in the top strip, armed or not, read from the definitions. Zero Hour keeps GLA's empty power bar (`data\ini\controlbarscheme.ini:205-206`, GLA8x6, retail INI through `tools/zh_ini.py`); a `0 / 0` reads like a bug.
- **HUD draw-call ceiling:** 1.5 times the higher scratch maximum of the two window sizes, rounded up to a multiple of 10, set once and never raised.
- **Lab palette toggle removed:** once palette A is the game's owner palette, the selection lab's A/off toggle and its test parts go; both branches would draw the same colours.
- **Double beep deferred:** one beep per frame across issue-time and due-time refusals is P2.3a2's, with F29; P2.3a1 leaves sound code untouched and records the rule as partly met.
- **Rows hold at one unit:** when a hovered group drops to one unit, the kind rows stay until the pointer leaves; at zero selected the panel hides.

### P2.3a1 gate A (user, 2026-11-19)

Asked at stop gate A over the [P2.3a1 state pictures](../images/hud-v5/notes.md#p23a1-states-2026-11-19).

- **Kind-row hover:** the hovered row takes `panel2` plus a 1 px `muted` inset (5.15:1 against `btn`), the armed look's inset without cyan; `panel2` alone measured 1.09:1, too faint where Shift-click removes a whole kind.
- **No thousands separators:** strip, panels, pile and health print plain digits (`CREDITS 4800 → 3600`, `CREDITS LEFT 10650`, `5000 / 5000`); the interim slab buttons keep today's `$1200`; P2.3b cells show a bare `1200`. Replaces the plan's comma rule, which came from the mock-up's en-US formatting, not a decision. Zero Hour groups nothing either (`generals.csf` `GUI:ControlBarMoneyDisplay` `$ %d`, `TOOLTIP:Cost` `Cost: %d`; used at GeneralsGameCode `GeneralsMD/Code/GameEngine/Source/GameClient/InGameUI.cpp:2047` and `ControlBarPopupDescription.cpp:415` @ `afc2a103f`). The P2.3a1 playtest card asks whether 5-digit credits read at a glance.
- **Offline freeze as a card:** the one-line freeze notice looked like a leftover debug message (owner's mock: warning mark and title, body, divider, footer, two buttons). It becomes a variant of the Victory/Defeat result card (dimmed map, centred card), with `Copy report` (error text, game version, map and tick to the clipboard) and `Back to menu`; the playtest record is still filed on leave. Square corners, per the match rule. Offline freeze only in P2.3a1; the online endings (desync, game error, opponent left, relay lost) move to the card in P2.3a2 with the wording table. Replaces the top-centre freeze line of the spec and plan Task 8.
- **F3 beside the playtest helper:** when F3 does not fit between the open helper surfaces and the slab top minus 8, it opens left of the checklist (or under the note form when the form already sits there), the same rule as the note form; with the checklist closed F3 stays under the Playtest chip (top 88, or 48 with the helper off). Task 7's placement contract and SL2 name it.
- **Paused site bar:** an own paused site (`PAUSED · NO BUILDER`) draws its progress bar in `muted` instead of the owner colour, so a stalled site does not read as an active one; amber stays ruled out there.
- **No key-hint block; keys on the buttons:** the slab's static key hints go now, not in P2.3b. Attack move and Stop get interim slab buttons, `Attack move (A)` and `Stop (S)`, while own units are selected, and Unload gets `Unload (F)` while an own loaded container is selected; they call today's input paths (no new command). P2.3b's grid replaces them. Mouse rules go to the Esc-menu Controls list (decided above, HUD v4). 1-9 and E stay bound until P2.3b; the build and Produce buttons already print them. No surveyed game keeps a permanent key-hint line on the match HUD (Zero Hour, OpenRA, BAR, Zero-K and 0 A.D. in source; SC2, WC3, AoE on the web, partly unverified); the key sits on the control or its tooltip.
- **Unload on F now:** `U` becomes `F`, the final P2.3b key, so nobody learns `U` twice; the shipped focus card line `Unload with U` changes with it.
- **Resume hint stays contextual:** `Right-click: resume` still shows only while a paused site is hovered with a builder selected.
- **No F1 overlay:** the shortcut list stays the Esc menu's Controls list (HUD v4); no second list opened by F1.
- **Layout labels from P2.3a1:** the interim buttons (`Attack move`, `Stop`, `Unload`, `Produce`) print the bound physical key in the player's keyboard layout (AZERTY shows `Q` for the physical `A` key), QWERTY where the platform cannot answer; P2.3b's key chips reuse the same helper. Brings the key-chip rule of 2026-11-15 forward for these buttons.
- **Key display rules (P2.3b and later; the interim buttons follow the first and third now):** every available command shows its key chip, disabled ones too, so no hover is needed to learn a key; tooltips give the binding, what the action does and its modifiers; the displayed key always comes from the live binding, never a hand-written label, which the key-rebinding package depends on.
- **Kind-row rule in the panel footer:** the rule shows as the selection panel's last muted line while kind rows show (+22 px; 158 high with six kinds), not in the slab, not as a tooltip ([picture](../images/hud-v5/p2-3a1-rows-footer.webp)). Words: `Click a kind: select only that kind · Shift-click: deselect it` (312 px of 376 at 12/400; "kind" is the header's word, a grid row holds two kinds; "deselect" cannot read as selling or unloading). Hidden at one kind, where a click changes nothing.
- **Order row only with an armed unit:** `Attack move (A)` and `Stop (S)` show only while the selection holds at least one own unit with a weapon; builders or collectors alone get none, as Zero Hour's dozer command sets carry no Attack Move or Stop (`data\ini\commandset.ini:33`, `:72`; combat units have them, `:485`; retail INI through `tools/zh_ini.py`). Corrected (user, 2026-11-22, P2.3b mixed selections): the dozer sets have no Stop, but the Supply Truck set does (`commandset.ini:618-619`), so a collector-only selection keeps Stop (the only way to halt a truck heading into fire), Attack Move stays armed-only, and a lone builder gets neither. In a mixed selection both show; Attack Move should go only to the armed units, so workers keep their jobs (decided, built in P2.3b: the attack-move click orders only the selection's own armed units, the rest keep their jobs; [verification](p2.3b-verification.md#am-attack-move-to-armed-units-user-2026-11-22)).
- **Armed attack-move shows the system crosshair:** while attack-move is armed the pointer becomes the operating system's crosshair cursor, beside the button's armed look; no hint line. The pointer-set package (2026-11-15) replaces it with Wargrid's own cursor. Zero Hour shows an attack-move cursor and no hint text.
- **Unload (F) hidden while empty:** a Tunnel Hub shows it only while units are inside (exact); a Scout Car or Armed Pickup only while some own unit is inside any container (the view has no container id), so a dead button remains only in the rare mixed case; no simulation change. Picked on the gate page over greyed and always-shown.
- **Playtest card numbers question:** `Five-digit credits like 10650 read at a glance`; the free text covers health and power.

- **Round 2 on the gate page (fly, 2026-11-19); gate A passed:**
  - **Queue capped:** the owner's list, adapted. Header `QUEUE` (the first row is already in production) with `N waiting` at the right; no `1.` numbers (they sit under the `1:` build keys); the entry in production with its percent and a 2 px own-colour line on a dark track, then 3 next; from 6 entries a full-width `Show N more queued` row with a drawn chevron (Public Sans has none), `Show fewer` when open; the list collapses again on a selection change or at 5 or fewer. Up to 5 entries all show. A click anywhere on a row cancels it, the × is its sign (Zero Hour cancels on the queue button, `ControlBarCommandProcessing.cpp:456-463` @ `afc2a103f`).
  - **Forecast card:** the owner's `AFTER PURCHASE` card sits under the strip while a building is armed; the strip keeps the real numbers, no arrow, `−700` replaces `700 short` (U+2212 is in Public Sans; the arrow glyph is not).
  - **Warning colour `warn` = `#f47b6c`:** a stronger coral-red picked over the mock's `#dc948b`, which turns nearly grey under protanopia (18.2 from the label grey, under the bar of 20; `#f47b6c` stays 29.1 away). Warnings stop being amber: low power, the shortfall, the refusal line, the P2.3b cell card's reason line and the freeze card's warning mark all take `warn`; "no saturated red text" replaces "no red warning text". Amber keeps alerts, and the rule text now also names primary buttons, which are already amber (`game/ui/launcher_theme.tres:71-76`, `:357`). Zero Hour's power bar turns red too ("Red if consumption exceeds production", `GeneralsMD/Code/GameEngine/Include/Common/GlobalData.h:477` @ `afc2a103f`).

- **Director round after gate A (owner's picks, 2026-11-19; report by the game director at the owner's request):**
  - **No build click that can only fail:** the interim slab's build buttons show only while nothing or an own builder is selected (an army selection shows the order row alone), and a price the player cannot afford prints in `warn`, updated live as credits change. Task 9. A build click with nothing selected picking the nearest idle builder goes to Order controls, not P2.3a1. Interim since P2.3b (user, 2026-11-21, 3-6): the interim slab's build buttons are gone; nothing selected shows no card, each match starts with the start builder selected and `Q` with nothing selected says `Select a Bulldozer`.
  - **Low power names its effect:** its only effect is that powered defences stop firing (`game/scripts/simulation/combat.gd`, dark defences); the strip and the forecast card read `LOW POWER · DEFENCES OFF`, and a selected or inspected powered building whose owner is short shows `OFFLINE · LOW POWER` in `warn` caps on its name row (an enemy's only if the view already carries its power; no new view fields). Tasks 6 and 10; answers F21's "nothing said why".
  - **Riders recorded, none started:** map pings (decided 2026-11-09) on P7, a counter line per unit kind checked against the damage numbers on P2.3b, and a first-match hints package after P2.3b (packages.md).

### Decision app (user, 2026-11-19)

- **One permanent decision page:** the A/B pages (HUD v5 `round1.html`, map art `round6.html`, the P2.3a1 gate page) become one reusable app in `tools/decision_page/`: steps as small data files, one stage with the old controls (flip A/B/C/D or side by side, game-world backdrops, window size, ground, zoom, HUD on and off, a phone button bar), clicks recorded through the guarded pick endpoint.
- **Hosted on fly with a small volume,** so clicks survive restarts and redeploys.
- **Prototype first:** a worktree branch ports the P2.3a1 gate rounds into the step format; the owner looks, then a short spec before it becomes the standard.
- **Game scenes with movement for art rounds:** future art rounds should show real game scenes, tanks driving included: a lab step that embeds the in-game A/B lab's web build and sets its variant from the page, and short muted looping clips recorded from the game as the light option. The spec designs the page-to-game link. The owner liked the round 2 gate page (2026-11-19).
- **Built as War Room (user, 2026-11-19/20):** `warroom/` at the repository root, in Go with htmx (from npm) and a small page script; `net/http` ServeMux, not chi; plain CSS, not Tailwind or daisyUI; the Svelte tune island kept for now (the owner checks its size); rounds as YAML; browser tests with playwright-go in Firefox; Dependabot; full parity with the prototype including the fly files; commit per task. Supersedes `tools/decision_page/`.
- **Access:** read-only links without a token show no answers; tokens never expire (rotating the secret revokes them); only the owner writes for now. The deploy replaces the prototype on the fly test app, with a new `WARROOM_SECRET` of at least 32 bytes set first, and needs approval.
- **Options and keys:** a step offers A to H; digits 5 to 8 pick E to H. Non-blind steps open on A or the existing pick, and authors vary the recommended letter. Blind steps are not shuffled (deferred); the loader warns the author, never the page, when every blind step puts the candidate at one letter.
- **Claude's pick and the side view (owner look, 2026-11-20):** a light tag (`--well` on `--text`) in the question line and in side-view tile headers, plus a "Claude's pick" tab on the Pick button while Claude's option shows; no badge on pictures. Side view: a click anywhere on a tile selects it (a picture click on the selected tile opens Large; Play or a clip's start selects its tile), one shared `Pick <letter> · <name>` with the neutral button centred under the grid, the selected letter in `--sel`, 16 px between picture, Pick row and Large row. Neutral hint "Records no winner. Say why in the note." under the neutral button (desktop, choice and tune steps); the demo's neutral label reads "Can't tell them apart".
- **Phone:** Side and the neutral button first in the Controls sheet (formerly "View"); read-only notice "View only: you can look around, nothing you do is recorded". Tune: knob `--text`, track `--muted`, 8 px rows, focus ring inside the track.
- **Later:** only a richer final page (decided, agent calls and deviations lists, a gallery at the chosen settings). Dropped: two-axis answers, audio extras, in-page checks, per-tile 100 %, a picks preview, a light theme.
- **Lab step after this batch:** flip only, keys read by War Room, clips on the phone with "start anyway", the single-threaded preset; War Room reverse-proxies `/lab/` to the game's web test app (`WARROOM_GAME_URL`) and shows the lab in a slot outside the swapped page.
- **Advisory rounds (user, 2026-11-20):** each package's last session writes one War Room round (`advisory: true`) of at most about six UI calls it defaulted that are seen a lot or hard to change later, Claude's pick being the default; it never blocks a merge. The owner answers any time; a contradiction becomes a look follow-up on the next player package touching that screen (or the next one if small), listed at kickoff. A round where the look itself is the question blocks and runs before the build (fun-first exception). War Room goes to the fly test app so rounds are answerable on the phone (the deploy needs approval).
- **Step layout "three panels" (user, 2026-11-20/21):** the step page was too cluttered, with too much text. It becomes three separated panels (layout 2b of the layout mock-ups). Left: named step tabs, the question, one line of context, an always-visible "Look at" callout, and Details fold-outs (`why`, Claude's reason, the round intro, and "About <letter>" with the selected option's `sees`, `changes` and folds), all closed. Centre: the stage alone in a fixed-height zone (window height minus the fixed bars; on the phone a fixed 4:3 box). The picture is centred on black, so Pick, the controls and the option text never move between steps or options. Under the stage: a muted status line of the current view values, Side by side (W), Large (L) and a View menu holding every stage control (keys keep working). Under that: one "More of <option>" strip with the selected option's extras. Right: the Options list, with Today (`ref`) as a muted row on key 0 (T stays the tier control; Pick is off while Today shows) that can pair with any option in Side by side, A to H each with a keycap, a name, and `notes` as an always-visible line. Directly under the list: Pick, which names only the letter and wears the "Claude's pick" tab while Claude's option shows, its only mark besides the closed "Claude's reason" fold (user, 2026-11-21), plus neutral, the note, and Back/Skip. Phone: question, stage, options, and a sticky Pick bar that opens the note. Authoring rule: the question takes one line, `notes` about 90 characters, and "Look at" one line. The loader warns the author when a text runs over and never cuts it. A missing local-only extra is hidden. Steps open at Fit; there is no automatic zoom. Every step kind and page keeps those three columns: left the question and folds, centre what you judge, right your answer at Pick's height plus the note and nav (owner look, user, 2026-11-21).

### Low-end research decisions (user, 2026-11-19)

From the low-end performance budget report (unattended run, 2026-11-19, private), section 12; each took the recommendation.

- **D14, SB5a plan now:** the attended Steam Deck session no longer comes before the SB5a plan; its three settings were measured unattended (none helped). The attended look (visible judder, input feel, Game Mode, the 60 Hz panel, audio under load) moves to before SB6.
- **D19, no extra hardware for now:** no laptop or LCD Deck; their numbers stay labelled unmeasured in the ledger, D2 and D15 stay on the OLED and the estimates.
- **D2, target unchanged:** Deck Firefox, 10/20/5 ms, F 5.5.
- **D6, honest no-threads sentence:** the ledger states the measured no-threads outcome at about 250 units on the Deck in Firefox (30 ticks per second, about 58 frames per second, per-frame CPU p95 31 ms, a quarter of frames over 25 ms; smooth with the worker) at the next docs pass.
- **D1, D3-D5, D7-D13, D15-D18 deferred:** each is asked at the moment its row names (README change, SB6 plan, P3, P5, P6, night 13).

### Low-end report loose ends (user, 2026-11-20)

Owner questionnaire on the same report; each took the recommendation unless noted.

- **D1, owner variant, through `tools/perf_chart.py`:** a row gets a pass/fail colour only where a known route to green exists; every other row shows trend only. Trend rows: no colour, no percent; one fixed scenario per row (or one line per scenario); change against the median of the last 3 same-method runs; inside the `NOISE_PCT` spread shown as same; size and raw Mac ms (for example "8 % faster since <date>, p95 2.94 ms"). Trend rows are the three red rows plus `open`/`dense` (stress) and the Mac goal rows, labelled headroom: 3v3 team-match upkeep from `team_match:profile`, and 3v3 simulation p95, sim-only and bots + sim, from the profile pass through a new `perf_record.py` parser. Pass/fail lives on the Deck real-scene row (D3's measures), "not measured yet" until the worker ships; that row needs D3 and D4, asked at the SB6 plan as the placement bullet below says (user, 2026-11-21, settling the conflict at the night 14 prep). Every limit stays in the [ledger](performance.md) and in the chart's verdicts; not a loosening, since regressions stay guarded by the pair gate's drift alarm. Known gap: nothing on the README can fail before SB6. Superseded for the Deck row by "D3 and D4 set (user, 2026-11-22)" below.
- **D5 (a):** bots count inside the sim line; the bots + sim row is judged against 1.82 ms.
- **Package:** D1 is built as its own small package with an owner check at the end, gap 12 (profiler overhead on the hand-off rows and in Wasm) included: night 14 Honest speed report in the night lane, not the day lane, since README rows block no player package (owner pick of the agent's recommendation, 2026-11-20).
- **D14 in `docs/packages.md`:** no pre-SB5a Deck session; the attended look comes before SB6, whose rows run over SSH.
- **Deferred decisions placed** on their package rows: D3, D4, D12, D15-D18 at the SB6 plan, D13 at the SB6 GO; D7 at P3; D8, D9 at night 13; D10 (with D5) before the P5 plan; D11 at P6.
- **P2.3a2 gate rider:** HUD rebuilds on change, plus the match-bench pair `load=team&hud=off` against `load=team` (report section 8.7).

### Night 14 prep (user, 2026-11-21)

Owner questionnaire at the night 14 Honest speed report prep; each took the recommendation.

- **D3 and D4 at the SB6 plan:** night 14 builds the Deck real-scene pass/fail row as "not measured yet", with no thresholds. Superseded by the next bullet.
- **D3 and D4 set (user, 2026-11-22), ahead of the SB6 plan:** D3: one real-scene goal row, the match bench page in Firefox on the Steam Deck at team load, measured on the Deck. D4 (b), fixed numbers whatever the panel rate: per-frame CPU p95 at most 16.7 ms and p99 at most 33.3 ms, at least 57 frames per second, at most one long frame per second (a start interval over 33.3 ms). First run on `main` `d5a60035` (2026-11-22, three pages, medians): 58.15 frames per second and 0.62 long frames per second pass, CPU p95 30.88 ms and p99 35.34 ms fail, so the two README Deck rows are over their limits; the worker thread is the planned route, not measured on `main` ([ledger](performance.md)). Set without the 60 Hz page that D17 asks for before D4: the OLED panel offers one 90 Hz mode and Firefox's frame-rate setting had no effect (low-end follow-up, 2026-11-20), so D17 stays open and moves to the SB6 GO, where a 60 Hz result can change a verdict (user, 2026-11-22). D4 (c), the same rule at the panel rate, stays report-only.
- **README speed block follow-ups (user, 2026-11-22):** the tracked table shows the latest value, a sparkline of recent runs and an icon cell in place of the text cell, which reverses D1's "no colour" for trend rows (they still show no limit and no percent of one); a change inside the noise band reads same with its size; the 3v3 rows are labelled "(real 3v3)" in place of "(headroom)"; the intro keeps saying these areas are over their limit; the sparkline header reads "Recent runs →"; the red triangles stay for both directions. The advisory War Room round `n14-speed-report` is retired: four of its six steps were overtaken by these changes and by the Deck rows, and the other two are answered here.
- **Gap 12 both halves:** the Mac half first, the Deck Web Bench x3 (Wasm) as night 14's last task; an unreachable Deck parks only that half.
- **Busy host:** benchmark steps wait for load under 2.5 and no other session's Godot; other tasks go first; at 05:00 they run anyway, tagged "host under load", with an evening rerun owed.
- **Night 8 gate benchmark 9c:** its labelled benchmark rows may be committed locally on `play-on-after-a-leave`; no push.
- **Owner check:** an advisory War Room round with the old against the new README speed block.
- **Plan questions** ([plan](../superpowers/plans/2026-11-21-honest-speed-report.md)): the README rows that pass today keep their colour; `movement_dense` is the one "armies on the move" row; combat stress `open` and `dense` get a row each; `combat_hordes300:profile` is the one "huge crowds" row; today's `NOISE_PCT` spreads stay (stress rows read "same" under about 41 %, narrower spreads are a later calibration item); with fewer than 3 earlier runs a row compares with the median of those there are; the gate adds silent-failure-hunter and pr-test-analyzer; gap 12 adds a profiler-on arm with the same timing code on the Mac and the Deck, 3 runs each.
- **Backups, in order:** a fresh review of `167f45ea` with a drafted diff for the stale P7 and online-teams lines; the P15 player-experience and Opus reviews; the suite check-count wobble (two runs with `WARGRID_CASE_STATS=1`).

### P2.3a1 before gate B (user, 2026-11-20)

The game director advised on both calls (agent advice, not a decision).

- **Loaded truck at a full drop-off ring:** a known limit for P2.3a1; the `WAITING AT PILE` row stays as is. The real fix goes to "see your economy": a loaded truck that cannot claim a dock drives to the drop-off and waits near it, as Zero Hour lines its trucks up, instead of stopping where it stands (a simulation change with a trace re-pin; the probe in the P2.3a1 verification record becomes its guard test), with the `ViewRows` cargo bit folded in so the label reads `WAITING AT <DROP-OFF>`.
- **Menu chip's empty tail:** judged by eye in gate B's window. The director's centring fix is not taken in advance: it would move the word on every select, the motion gate fix 1 removed; a ghost chip outline is the other option.

### P2.3a1 gate B screenshot round (user, 2026-11-20)

The player-experience reviewer and the game director compared the offscreen captures (agent advice, not decisions).

- **Right-hand labels off the name line** (prices, `42 %`, the queue `×` riding at the top of their buttons): fixed before the window batch, with the 8 px price inset, a white centred `×`, the queue rows' hover inset and the chips-form fixture moved to the Power Plant; a headless test pins each label's centre to its button's.
- **Slab moving under the pointer** (director: queueing moves `Produce` up, and the new queue row lands where it was): test first (two presses on `Produce` at one point must queue two); if red, the queue moves above the buttons so the buttons never move under the pointer.
- **Menu and PLAYTEST chips under the freeze card:** stay bright on purpose (Esc and the helper still work while frozen); recorded as built.
- **Resume line on a paused site** (director): not now; ask on the gate C card whether a newcomer knew how to restart a paused site.
- **Queue above the buttons, follow-ups** (correctness and player-experience reviewers on the fix): `Show N more` folds, staying directly above the four oldest rows in both states while the newer rows open above it, so no control moves under the pointer; `Unload (F)` gets its own row above `Attack move` and `Stop`, which stay put; a 12 px gap separates the queue from the buttons. A finished unit still shifts the visible queue rows down one slot (a cancel can hit the next newer entry): known limit, the hold-rows fix goes to P2.3a2.

### P2.3a1 gate B window feedback (user, 2026-11-20)

- **Forecast in the strip:** while a purchase is hovered or a building is being placed, the top strip itself shows the after-purchase values (a `PREVIEW` label, an accent border, the after values, `DEFENCES OFF` when power goes short) with a muted delta such as `−2000` beside the credits, instead of the forecast card under the strip. Lands in P2.3a1, before gate C.
- **`Produce <unit> (E)` dropped:** the button duplicated `1:` and E only ever produced the first unit; the button and the E binding go now (1-9 and the build buttons cover every unit; P2.3b makes E a grid key). Replaces "1-9 and E stay bound until P2.3b" for E.
- **Queue toggle under the rows:** one unbroken list, top down: header, rows, `Show N more` just above the buttons; opening adds the newer rows on top, so the toggle and the shown rows hold still. Replaces the fold of the screenshot round; the unit in production is no longer the row next to the buttons.
- **Message homes split by kind** (player-experience reviewer and game director asked, agent advice): answers to a click (refusals, P2.3a2's neutral line) bottom centre, 3 s, one at a time; match and network notices top centre while true; world alerts in the top-left feed at (8, 48) with their feature; endings on the result card. Not one shared top-centre area: a shared list lets refusal spam push out alerts (Zero Hour's six-line top-left log mixes them and keeps lines 75 s, GeneralsGameCode `afc2a103f` `InGameUI.h:670`, retail `ingameui.ini:14`). A "Messages" table in `hud-v5-layout.md` records it in P2.3a1's docs; the forecast leaving (8, 48) removes the alert-feed clash.
- **Refusal line spot before the dock exists:** an A/B in the window before gate C: the decided `H - 204`, grounded 8 above the screen bottom between the panel and the slab, and top centre under the notice; the owner triggers about five refusals at each and picks.
- **Captions for announcer lines** (base under attack, building lost, construction complete, unit ready speak with no text today, against "No spoken line without visible text", user 2026-11-15): a P3 rider, in the top-left alert feed.
- **Strip preview follow-ups** (player-experience reviewer on the built preview): when the purchase is short, the strip keeps today's balance and shows the cost in `warn` (`500 −1200`), not two negatives; the preview also shows while a build or unit button is hovered, not only while a building is armed; the strip's fixed width is per faction (FRC, with no power group, gets its own narrower width), so it still never jumps. The 2 px near-miss between the top-centre notice and the strip's right end is left for P2.3a2.
- **Refusal line spot, picked in the window A/B:** B, grounded: bottom edge 8 above the screen bottom, centred between the selection panel and the slab, lifting onto the dock once one exists; the temporary `--refusal-ab` aid goes. The owner leaned to the top centre; the player-experience reviewer and the game director advised against it (it clashes with the notice home and is farther from where map clicks happen), and the director picked B.

### P2.3a1 gate C reviews (user, 2026-11-20)

The Opus, Grok and player-experience gate reviewers and `/ponytail-review` read the whole branch (agent advice); Grok's two P1 claims did not hold (a headless probe shows `anchor_right` bars follow the value; the HUD ceiling was measured after the commit it read).

- **A fresh drag released over the selection panel** shows the new selection at once: the kind rows hold still only when the new selection is a subset of the old one. Fixed before the merge, test first.
- **Shift-click on another owner's unit, building or pile** drops the own selection and inspects it, as in Zero Hour (GeneralsGameCode `afc2a103f` `Core/GameEngine/Source/GameClient/MessageStream/SelectionXlat.cpp:830-834`, `:883-887`: one clicked enemy forces a new group, Shift or not). Kept.
- **Playtest card:** the player-experience reviewer's mix: keep `found_it`, `hud_clicks`, `buttons_fit`; add `preview_read` and `queue_cancel`; `numbers` moves to free text; try items for resuming a paused site and cancelling a queued unit; the text describes the strip preview and the grounded refusal line.
- **Polish before the merge:** the hovered build button gets the queue rows' 1 px muted inset; `PREVIEW` keeps one x across forms; no preview after an ending without a card; a free building shows no `−0`; stale layout-doc paragraphs about the forecast card and the barracks key in the development notes are corrected. Per-refresh layout work (Grok P2) and the larger ponytail cuts wait.
- **F17 placed** (P2.3a1 playtest marker: a worker behind a building is found only with a drag box): a rider on P2.3a3 Read the battlefield, picked in the art lab first (outline or silhouette against a fade).

## Fun-first reorder (user, 2026-11-20)

Brainstorming round on progress speed; design: [fun-first reorder](../superpowers/specs/2026-11-20-fun-first-reorder-design.md).

- **Goal:** a 2v2 with a friend against bots, with a real HUD and one or two new units.
- **Day lane:** P2.3a1 → P2.3b → P7 → P15 First new units → P2.3a2 → P2.3a3 → P3; P3 ahead of P15 offered and declined.
- **Lighter process** for P2.3b, P7 and P15 (route B of three).
- **Night lane** stays; SB5a, SB5b and SB6 are night lane only.
- **Roster rule dropped:** the 2026-11-11 four-units-per-faction rule; balance is judged in playtests.
- **Rule:** day packages change what a player sees or plays; technical work enters the day lane only when a measured problem blocks a player package.
- **Director round:** P7's bot work goes to the enemy bots (more units sooner, one shared wave clock and target, growing waves, base defences in the way) after the owner's read: "it plays ok, it just builds too few units too slowly and can be overwhelmed after a few minutes easily. It also doesn't deal well with base defenses in its way"; the allied-bot mode moves to the Later item Team up with a bot; control groups, H, Space and an allied-base alert ride on P2.3b, which defers its layout key labels and defence range ring; P15 is a heavy tank per faction (Overlord, Marauder, Paladin; Terrorist as stretch).

### P2.3a1 loose ends (user, 2026-11-20)

- **Game director proposals** (credits counting up with a deposit cue, an optional income-per-minute readout, an idle-collector chip, a refusal that points at its cause): all wanted, each drafted for the owner to see before it is built; the first three ride on "see your economy", the last on P2.3a2.
- **Review leftovers** go to the findings list (F37 to F39); the capture's one-off blank shots are F40.

## Tooling night (user, 2026-11-20)

Prepared as a night run ([plan](../superpowers/plans/2026-11-20-tooling-night.md)). Two research passes over OpenTTD, OpenRA, 0 A.D., OpenRCT2, Recoil, Zero Hour, Warzone 2100 and primary web sources (private reports) agreed: sparse rows compared one by one, stopping at the first mismatch, is the common design; no engine read uses a variable interval.

- **Scope:** F15 hash rows, measured case times, the definitions lint, and the check-count drift with the STATUS F19 cleanup. F19 items already fixed on `main` are struck from the row; m7 is dropped (no bug today); m4 stays a note; the extra-cell re-measure stays open for later.
- **F15 design:** offline matches record the live tick hash (`_tick_hash`, the hash ring's value) every 30 ticks, not the snapshot digest (estimated 0.26-0.40 ms once per 30 ticks at the assumed low-end slowdown, against about 4 ms for snapshot plus digest). This adds a public `tick_hash()` to the simulation interface and an optional key in the session file; sessions without it keep today's `end_digest` check. Approved as the contract change for this run.
- **Online rows:** not stored; online matches keep their desync reports.
- **Rerun bisect** (replay the recorded commit against the current tree to the first differing field, Zero Hour's `-DebugCRCFromFrame` workflow): later, noted in STATUS.
- **Budget:** if the recording exceeds a budget, the task parks for the owner (stop condition); no coarser interval is ruled at night.
- **Gate:** full gate at the end of the run, no merge.

## Director's newcomer proposals (user, 2026-11-20)

One selector round on the game director's four proposals for a newcomer's first five minutes (agent advice, 2026-11-19, private); each took the recommendation.

- **Edge scrolling:** a P2.3b rider, edge scrolling only (window and browser, focus only, step capped per frame), because today the camera moves only with the arrow keys and no hint names them, so a mouse-only player cannot reach the enemy base. Replaces the edge-scrolling half of "moved to the Later item Pan with the mouse" (2026-11-17); right-drag pan stays there.
- **Cadet early:** the bot plan builds Cadet right after the S4 skill-profile seam instead of after Elite; the default stays Regular until an RTS-naive player has played (the 2026-11-18 default rule stands, its order does not).
- **Next-step line during the first match:** not now; a "not ordered yet" item in `docs/packages.md`. The 2026-11-15 rule (one tip on the result panel, never during play) stands.
- **First-match focus card:** a P2.3b rider adds it to `focus.json`; it is played when an RTS-naive friend is available, not as a before row for edge scrolling.

## P2.3b War Room round (user, 2026-11-21)

War Room round `p2-3b-dock` (`warroom/rounds/p2-3b-dock/`), drawn as `p23b-*` states of the HUD v5 states page; it ran before P2.3b's build tasks, since the look was the question (owner rows 3-2, 3-3, 3-6, 3-12 of the private fun-first owner questions). Player-experience review and a correctness pass before the owner saw it; a research pass and a second player-experience pass on the empty card after his pick.

- **Queue place (3-3):** in the factory's selection panel, as the packages list decided on 2026-11-16, not the as-built rows above the cells. The producing cell carries the 4 px `you` bar (3-11: the queue sits away from the cells). Superseded: progress shows only on the NOW tile, cells keep their `×N` (user, 2026-11-23).
- **Queue tiles:** not v5's nine key-letter slots, which do not say what is produced. One row of up to four tiles, each the card's item cell narrowed to 91 x 60: the full name (wrapping to two lines, never cut), the key chip of the cell that made it (the Full tier adds a 22 px glyph in front, as on the cells), `NOW` and a 4 px `you` bar on the tile in production, no position digits (digits are control groups). Waiting entries of one kind next to each other share a tile with the cell's `×N` badge; a fourth spot `+N more` counts the hidden entries. A click cancels one entry; hover turns the chip into `×` with the decided `Cancel · refunds 800`; the tiles hold still while the pointer is in the row. Panel 152 high in Core; an empty queue shows a muted `Nothing in production`.
- **Nothing selected (3-6):** no card, as in Zero Hour and the HUD v5 layout; this ends the interim build buttons with nothing selected kept at gate A (2026-11-19). Every builder RTS checked shows an empty or hidden command area there and answers it with an idle-worker control (agent research, 2026-11-21). Two additions, no screen space: each match starts with the player's own builder selected, and `Q` with nothing selected puts `Select a builder` on the refusal line. The idle-builder chip stays in the Full tier unless playtests show newcomers stuck at the start (time from start to the first building, on the first-match focus card).
- **Counter line (3-12):** on the cell card only, line 2, as Zero Hour's build tooltips; no line in the one-unit or inspected-enemy panels.
- **Cost you cannot afford (3-2, advisory):** `warn` plus a non-colour mark about money, not the warning triangle: a solid 15 px `warn` coin with `$` cut out in the cell's fill, 4 px after the cost (the owner found the 11 px outline coin's `$` too small to read). Cost numbers stay bare. Coin superseded (user, 2026-11-23, P16 match): removed everywhere after it overlapped the key chip; the cost and forecast keep `warn` and the cell card its `N credits short` line.
- **War Room:** the Pick button names only the letter (`Pick B`), so its width never changes. The step page gets fixed zones (a fixed-height stage with the picture centred, so the Pick row never moves) with the War Room layout package.

## Queue follow-up round (user, 2026-11-23)

War Room round `queue-follow-up` (`warroom/rounds/queue-follow-up/`, pictures and source in [images/queue-round](../images/queue-round/README.md)) for P16, drawn from the owner's draft v2 of the production panel; a player-experience pass and one fix round before the owner saw it. All nine answered with the recommended option, no notes.

- **Panel:** draft v2 confirmed: `NOW PRODUCING` (glyph, name, bar), `NEXT` with runs merged as `×N` and no position digits, `+N more` as a read-only `AFTER NEXT` list beside the panel (it also opens on a tap), `QUEUE n / 9` on the NOW PRODUCING line, one panel height (198 px) in every state. Replaces P2.3b's queue tiles.
- **Fit:** the `Right-click ground: rally point` line shows only while the producer is idle (and stays in the Controls list), so NEXT has its row and the health bar keeps 160 px.
- **Idle:** a dashed box over the NOW and NEXT rows: `Nothing in production`, under it `Click a unit on the right to build it`.
- **Progress:** seconds left beside the bar, rounded up (`5s`), no `%`. Zero Hour shows no number (GeneralsGameCode `afc2a103f`, `ControlBarCommand.cpp:790-795`); OpenRA, Warzone 2100 and 0 A.D. show time left.
- **Cancel:** per kind, right-click on the build cell cancels the last queued of that kind; the unit in production cancels with a left- or right-click on NOW PRODUCING (`×` and `Cancel · refunds 800` on hover). No click target on NEXT.
- **Teaching:** the cell card adds `Right-click: cancel the last (N queued)` while that kind is queued; the Controls list keeps its row and gains one for NOW.
- **Batch:** Shift-click or Shift+key queues five, Shift-right-click cancels five, capped by the queue of nine; no Ctrl modifier.
- **Glyphs:** unit glyphs in light grey, two tones (sides at 40 %); owner colour stays for state.
- **Arrival mark:** a ring leaves the footprint where `H` lands, grows to 1.7 times and fades in 0.6 s; amber at a `Space` attack spot.
- **After the round (user, 2026-11-23, player-experience and director passes):** P16 also builds the production strip (one chip per producer right of POWER: unit glyph, progress bar, hollow when idle, click selects, double click jumps), reopening the Core/Full split for this one item; P17 runs before P16 and takes the camera riders (`H` again returns, arrival ring); a left-click on NOW still cancels, and the trace counts accidental cancels (a cancel, then the same kind queued within 2 s) so a match can reopen it.
- **P2.3b defaults (advisory round `p2-3b-defaults`):** kept as shipped: the 0.15-0.45 s glide by distance, a finished entry held and muted under the pointer (carried to P16's NOW PRODUCING row), edge scroll up to 40 pt outside the window; the Controls right-click row's wording unchanged.

## Production strip round (user, 2026-11-23)

War Room round `production-strip` (`warroom/rounds/production-strip/`, pictures in `docs/images/strip-round/`) for P16's strip, blocking; a player-experience pass and one fix round before the owner saw it. Zero Hour has no production strip (GeneralsGameCode `afc2a103f`, `ControlBar.cpp:1218-1221`). Eight picks are the recommendation; NEXT is not.

- **Chip (C):** glyph stacked over its bar, 48 px wide. Owner note: try a vertical progress bar, which may save space; an experiment for after the match.
- **Group (A):** its own slab beside credits and power.
- **Idle (C):** a hollow bar (1 px outline track).
- **Order (B):** by kind (Headquarters, Supply Depot, Barracks, Vehicle Factory), then by age.
- **Overflow (B):** eight chips, then `+N` at the left end; the front of the order folds first, so factories stay beside Menu.
- **Anchor (C):** at the right end, 8 px left of Menu, so nothing right of power jumps (top strip round D); this moves the director round's "right after POWER".
- **NEXT (C):** a hover hint only (`To cancel a Medium Tank: right-click its cell`); a click on NEXT does nothing.
- **Rally (B):** the rally line in the empty NEXT row, on the idle footer's line.
- **Cancel (B):** the cell and the credits flash for 0.3 s.
- **Defaults stated in the round, kept:** the cancel sound is today's click only; Headquarters and Supply Depot chips show only while producing; an idle military producer keeps its last-made unit's glyph; slowed bars in `warn`, a full `warn` bar when the exit is blocked; the idle box stays dashed.
- **Idle chips hidden (user, 2026-11-24, after a match):** an idle producer shows no chip, also beside a busy one (seen with a first Barracks next to a working factory: "I'm not sure that's very useful"); supersedes Idle (C) and the "hollow only beside a busy one" refinement. Rides on P18.
- **Chip number (user, 2026-11-23, late, after the match):** the head kind's total in the queue, equal to that kind's cell `×N` on the build card. No "more kinds follow" marker (the 4 x 6 triangle is dropped; `strip-marker` round A, user, 2026-11-24); the hover card names the first two kinds with their totals and `+N more` units, then the head unit's time or why it waits (two-line card, user, 2026-11-24). Survey: [P16 verification](p16-verification.md).

## P2.3b top strip round (user, 2026-11-22)

War Room round `p2-3b-topstrip` (`warroom/rounds/p2-3b-topstrip/`), drawn as `ts-*` and `ts-card-*` states of the HUD v5 states page, for the P2.3b riders of 2026-11-22 (compact slabs instead of the full-width bar; a purchase you cannot afford forecasts below zero). Blocking, since the look was the question; player-experience pass before the owner's look. All three picks are the recommendations.

- **Shape (D):** two slabs top left at (8, 8), 8 px apart, each hugging its content at rest. While the pointer is on the build card or a building is armed, both hold the width of their widest forecast, so nothing on the strip moves until the pointer leaves the card or the building is placed or cancelled; the planned residents right of power (production strip, income readout, idle collectors chip) then never jump. FRC shows the credits slab alone. Zero Hour shows money as one unsigned number with no forecast (GeneralsGameCode `afc2a103f`, `GeneralsMD/Code/GameEngine/Source/GameClient/InGameUI.cpp:2041-2048`).
- **Below zero (B):** the forecast number in `warn` plus the solid `$` coin of the cells (P2.3b round, 2026-11-21), 4 px after it, so one mark means "short of credits" on strip and card. Power still forecasts when credits are short. Coin superseded (user, 2026-11-23, P16 match): removed everywhere after it overlapped the key chip; the cost and forecast keep `warn` and the cell card its `N credits short` line.
- **Label (A):** no `PREVIEW` label; the arrow and the 1 px `sel` frame on a slab whose number changes mark the forecast. Replaces the as-built label of P2.3a1.
- **Open for the build:** Godot measures the widest forecast form itself, as `hud.gd` does for today's strip; whether a hover forecast clears in the gaps between cells (`hud.gd:480-481`, inferred, not reproduced) matters less under D, which holds for the whole card.

## Fun-first prep (user, 2026-11-21)

Owner answers for night 8 Play on after a leave and the three fun-first packages (P2.3b, P7, P15). Before answering the 71 fun-first rows, three research passes ran first, over primary web sources, the reference engines and Zero Hour's code and data (user, 2026-11-21; private reports `research-web.md`, `research-projects.md`, `research-zh.md`); the rows are in the private `owner-questions-v2.md`, each with the Zero Hour default and a recommendation. Its 54 "accept as recommended" rows were accepted as recommended (user, 2026-11-21) and are listed below with the asked rows. Row 3-1 and the War Room pictures are in [P2.3b War Room round](#p23b-war-room-round-user-2026-11-21) and not repeated here.

### Night 8

Plan: branch `play-on-after-a-leave`, `docs/superpowers/plans/2026-11-21-play-on-after-a-leave.md` (not on `main` yet); questions and research in private night-8 notes (`questions.md`, `q2-alive-source.md`, `q10-q11-tests.md`). The run starts from its private handoff, never from these answers.

- **Base (Q1):** moot; Pump hardening is merged, so night 8 starts from `main` (user, 2026-11-21).
- **Alive source (Q2 a):** `Simulation.survivors()` is a loop over the match's players calling `_survives`, plus a P7-shaped row (2 seats and 2 bots, guest defeated, play on) (user, 2026-11-21, after `q2-alive-source.md`).
- **Leave before the start (Q3 a):** ends the match as today (user, 2026-11-21).
- **Leftovers (Q4 a):** a defeated leaver's units and defences stay and act on their own (user, 2026-11-21).
- **No `seat_left` command (Q5 a):** not before P10 (user, 2026-11-21).
- **Which leave is named (Q6 a):** the leave that ended the match; before any end, the lowest seat that left (user, 2026-11-21).
- **Second `left` for a seat (Q7 b):** ends the match as a protocol error (user, 2026-11-21).
- **Today's leave tests (Q8 a):** unchanged; new tests sit beside them (user, 2026-11-21).
- **Player-visible text (Q9 a):** none in night 8; P7 writes it (user, 2026-11-21).
- **Tests (Q10 b):** in-process tests plus three 3-client relay scenarios with a defeat hook (user, 2026-11-21, after `q10-q11-tests.md`).
- **Scene-path rider (Q11 b):** `--pump` on seat 1 in `trio-play-on`, with the credit clamp before a `--defeat` tick; `left-mid-pump` stays; a mutation where the driver always passes `null` must turn `trio-play-on` red (user, 2026-11-21, after `q10-q11-tests.md`).
- **CI (Q12 a):** the new netplay scenarios join the CI list (user, 2026-11-21).
- **Bot stand-ins (Q20 a):** one in-process lockstep case with 2 relay seats plus non-relay simulation players (stand-ins for P7's host-run bots), guest leaves defeated, play on (user, 2026-11-21).
- **Rate the bot dropped (Q13-Q18 moot):** no bot-rating evening (user, 2026-11-20, director round); supersedes the Rate the bot backup of night 8 in [Bot plan round](#bot-plan-round-user-2026-11-18).
- **Worktree setup (Q19 a):** the prep session creates the worktree and branch and writes a proposed night-settings copy with a copy line for the owner (user, 2026-11-19); it stands for the night 8 worktree (user, 2026-11-21).
- **Backup:** one, the F42 spike (evidence only: the gap between the paced and unpaced match benchmark on the Mac); no second backup (user, 2026-11-21).
- **Benchmarks beside another session:** another session's Godot does not stop the run; before each benchmark the run lists Godot and Zero Hour processes and the load; above load 2.5 it runs anyway, tags the row "host under load" and lists an evening rerun in the morning summary (user, 2026-11-21; overrides [night run](../night-run.md) start step 4, which stops a benchmark run, for night 8).

### P2.3b (decisions beyond the round)

Plan: branch `p2-3b-build-from-the-dock`, `docs/superpowers/plans/2026-11-21-p2-3b-build-from-the-dock.md` (not on `main` yet); private inputs `p23b-hud-decisions.md`, `zh-controls-defaults.md`, `p23b-final-review.md`.

- **Plan approved:** for one attended build session on branch `p2-3b-build-from-the-dock` in its own worktree; pre-authorized one local commit per green task and one push of the branch at the gate; never `main`, merge, tag or rebase (user, 2026-11-21).
- **Credits short (3-8):** a key press or click on a cell blocked by credits gives a short disabled click and a `150 credits short` line on every press, and the `insufficient_funds` voice through a new 900-tick (30 s) announcer cooldown (user, 2026-11-21); supersedes "no beep" in [P2.3a design round](#p23a-design-round-user-2026-11-19).
- **Edge scroll over the HUD (3-26):** the pointer over HUD panels counts at every edge, dock included; edge scroll at the Back chip's corner goes on the playtest card (user, 2026-11-21); keeps "Edge scrolling against the dock" in [HUD (M7.6)](#hud-m76).
- **Advisory batch (3-31):** accepted with corrected labels: full refunds, 0.667 s double tap, one group per object, allied line priority 6 and 30 s as Zero Hour; units-only groups and the `H` tie-break are Wargrid's own (user, 2026-11-21).
- **Refusal with nothing selected:** names the faction's builder (`Select a Bulldozer`, `Select a Laborer`, from the start unit); refines the round's `Select a builder` (user, 2026-11-21).
- **Two or more builders (3-7):** blocked `Q`, reason `Select one builder` (user, 2026-11-21).
- **Queue overflow and cancel:** `+N more` is a muted, borderless, tooltip-only tile listing the hidden entries; right-click on a production cell cancels the newest entry of that kind (OpenRA; not in Zero Hour) (user, 2026-11-21).
- **Two blockers:** a cell missing both prerequisite and credits shows the prerequisite look (muted cost, no coin, `Needs X`); the coin shows only when credits are the sole blocker (user, 2026-11-21). Coin superseded (user, 2026-11-23, P16 match): removed everywhere after it overlapped the key chip; the cost and forecast keep `warn` and the cell card its `N credits short` line.
- **Cell card counter line:** line 2 when ready, line 3 under a blocked reason; refines the round's line 2 (user, 2026-11-21).
- **Counter claims:** a claim prints only if the damage numbers hold and it is in the role's intended counter table; mismatches (rifle `Beats tanks`, tanks `Weak against infantry`) become one STATUS balance finding; no balance change in P2.3b (user, 2026-11-21).
- **Forecast line (3-4):** dropped from the cell card; the top strip previews the purchase on hover (user, 2026-11-21).
- **LOW POWER preview (3-5):** `LOW POWER · DEFENCES OFF` only when the purchase flips power low; already low, the numbers turn `warn` (user, 2026-11-21).
- **Refused placement (3-9):** an X on every footprint cell; per-cell reasons only if playtests ask (user, 2026-11-21).
- **Missing prerequisite (3-10):** hovering a blocked cell highlights the missing prerequisite (user, 2026-11-21).
- **FRC's empty slot (3-13):** FRC's build `Q` cell stays empty, so a key means one role in every faction (user, 2026-11-21).
- **As-recorded calls (3-14):** confirmed: no Stop on builders, lone-builder `A` inert, layout key labels, Back chip `V`, 1 px well outline (user, 2026-11-21).
- **Groups (3-15 to 3-19):** a double tap centres on the live members' centroid; `Shift+N` adds the selection to group N; no `Alt+N` view-only recall; `Shift+Ctrl+N` is the save fallback if browsers take `Ctrl+N`; digits are groups, no build alias (user, 2026-11-21).
- **Clearing a group:** `Ctrl+N` with nothing selected clears group N; with only a building selected it leaves the group unchanged (user, 2026-11-21).
- **Group saved (3-27):** bottom centre `Group 1 · 12 units` for 2 s (user, 2026-11-21).
- **`Space` (3-20 to 3-22):** jumps to own and allied base hits only; with both, the own event if younger than the voice cooldown, else the newest; with no recent attack, the last attack at any age (user, 2026-11-21).
- **Allied hit (3-23, 3-24):** its own new voice from `tools/audio/`; a one-line seed of the top-left feed at (8, 48) for 4 s, own and allied (user, 2026-11-21).
- **Edge scroll band (3-25):** 3 px, window and browser, focus only, no toggle (user, 2026-11-21).
- **After a placement (3-28):** the card shows the build sub-grid again (user, 2026-11-21).
- **Web pass (3-29):** in the owner batch; the fly deploy it needs is approved (user, 2026-11-21).
- **Builder lost (3-30, F23):** a builder dying while placing gives the refusal `Builder lost` (user, 2026-11-21).
- **Idle-builder trigger:** measured on the focus card from the first deselect (time to the next build, seconds with no card while affordable, an observer question) (user, 2026-11-21).
- **F38 rider:** the HUD refresh layout work (2560x1080 HUD frame p95 3.06-3.22 ms against the report-only 3.04 ms) rides on P2.3b, which rebuilds the card and queue rows (user, 2026-11-21).

- **As built (2026-11-23, record in the [P2.3b verification](p2.3b-verification.md)):** everything above is built (the web pass 3-29 and the playtest stay the owner's checks) except the queue tiles, the 152 px factory panel and the right-click cancel on a production cell, which wait on the owner's ruling about the SP1 layout heights, and the F38 rider with them ([T8 note](p2.3b-verification.md#t8-queue-tiles-t8b-f38-step-1-and-the-layout-test-built)). Built differently from the plan's wording, each reversible on the owner's word:
  - Edge scroll pans only on the visible picture rect; a pointer in a stretch-cap bar does not pan (the plan's "HUD panels count at every edge" holds inside the picture).
  - A group recall always disarms attack move and closes the sub-grid, even for a group with no live member (the selection then stays; Zero Hour would deselect); `Shift+Ctrl+N` is always on as a save, not only after a web check; `Alt+N` and digits during placement do nothing.
  - `H` and `Space` ignore Ctrl, Cmd and Alt (Cmd+H hides the app on macOS) and do nothing behind the open menu or a result; `H` skips construction sites and rebuild holes.
  - The alert text follows the newest own or allied hit by event tick (own words on a tie); its voice keeps its own cooldown. Superseded on 2026-12-05 by P3: a caption gives way only to an equal or higher `Announcer.PRIORITY`. `Allied base under attack.` is a new line nobody has listened to yet.
  - A shot event carries `target_building` (the building's row copied by the pump) so a building hit and gone between two shown views still voices, alerts and sets `Space`; a building killed in the step it was hit stays unresolved.
  - The Controls list shows beside the Esc menu's buttons whenever the menu is open, and lists `M` and `F3`.
  - Counter lines: a table by unit kind in `HudModel`, one rule checked by a test; the Rotary Gun Tank names its ramp (`Good against infantry at full spin · Weak against tanks`); rifle infantry have none. The mismatches are STATUS F44.
  - LOW POWER words hide during an already-low forecast; a blocked command cell (two builders) opens a cell card with its reason.
  - Placement pans with the camera, and the preview request is standing on every job, offline and online (F33); the online preview now runs up to twice per behind frame, unmeasured.
  - The first-match focus card's `p2.3b-slice` steps and questions do not mention groups, `H`, `Space`, the allied line, edge scroll or the Controls list; the owner's playtest exercises them only if the observer brings them up.

### P7 part 1

Plan: branch `p7-enemy-bots`, `docs/superpowers/plans/2026-11-21-p7-enemy-bots.md` (not on `main` yet); private inputs `zh-ai-defaults.md`, `p7-bot-baseline.md`, `research-bots.md`, `p7-part1-review.md`.

- **Plan approved:** for an attended session on branch `p7-enemy-bots` in its own worktree; pre-authorized one local commit per green task and one push of `p7-enemy-bots` at the gate, never `main` (user, 2026-11-21).
- **Human unit rules (7-1):** bot units on human unit rules inside the one re-pin; old records replay as `"ai"` (user, 2026-11-21).
- **Economy (7-2):** one more collector per supply centre is the lever (user, 2026-11-21).
- **First wave (7-3):** due at 150 s (user, 2026-11-21); 180 s after kill check B, below.
- **Wave gap (7-4):** Zero Hour Normal's timer, 90 s, then 60 s from wave 3, gated by the wave-size target and its 60 s wait cap; if the probe shows the timer releasing most waves, 150 s is tested too (user, 2026-11-21, after `research-bots.md`).
- **Waves in cost:** wave size and the defence check count unit cost, not unit count, with a per-faction mean unit cost of the bot build list (USA 531, China 512, FRC 387 on 2026-11-21; P15's heavies raise it) (user, 2026-11-21, after `research-bots.md`).
- **Capped waves (7-5, 7-6):** waves are capped, extras guard home and join the next wave; sizes per live bot 8, 12, 16, 20, then +4 up to 32, a deliberate step above Zero Hour (user, 2026-11-21).
- **Wave 0:** at most 16 units per team, no raise for defences, units taken highest cost first (user, 2026-11-21, part 1 review P1-1).
- **Short waves and late units (7-7, 7-8):** a wave leaves short after at most 60 s past due (Wargrid's own); units reaching the rally after a wave left wait for the next one, as Zero Hour (user, 2026-11-21).
- **Target (7-9):** the bot team hits the human attacked least recently (user, 2026-11-21).
- **Defences in the way (7-10):** near the objective or on the straight route, `DEF_UNITS` 4 and `DEF_REACH` 8, tuned at the probe task (user, 2026-11-21).
- **No standoff, no tech escalation (7-11)** (user, 2026-11-21).
- **Pass bar (7-12):** hard: both night-12 columns (every seat damages an enemy building where stock fails; rows that end today still end), the 7-13 floor, wave 0 at most 16 per team; reach and the minute-6 army are reported only (user, 2026-11-21); keeps the both-columns rule of [Online teams refinement](#online-teams-refinement-user-2026-11-16).
- **Idle-human floor (7-13):** an idle human falls to two bots no earlier than today's 4.3-6.4 min (user, 2026-11-21).
- **Offline 1v1 (7-14):** the 1v1 bot runs the same new rules (user, 2026-11-21).
- **Merge order (7-15, review P1-5):** part 1 re-pins and gates on `main`; after night 8 lands, `main` is merged in, no rebase; pins must come out equal and night 8's create-default guard test switches to `"human"`; the squash merge waits for night 8 (user, 2026-11-21).

Changes during the build, in order; evidence in [P7 part 1 verification](p7-verification.md), rule text in the [plan](../superpowers/plans/2026-11-21-p7-enemy-bots.md) and [guide chapter 9](../guide/09-ai.md).

- **After kill check B (user, 2026-11-21):** the first wave at 180 s, `FIRST_WAVE_TICK` 5,400, replaces 4,500 in 7-3 (the 7-13 floor stands); night-12 column 2 is judged per map group against stock seed noise (the new rules keep at least as many stock-ended matches ending as stock against itself on shifted seeds; widens 7-12). Before T1-7, a clean kill check of a "commit" wave rule (waves do not stop for every unit near their path, home defence on), then the owner decides whether it enters the design; the variant is commit unless hit: a launched wave keeps its objective and re-picks a unit only when one of its units lost hit points since its last decision (not a Zero Hour default; hunt teams keep one victim until it dies).
- **After kill check C (user, 2026-11-21):** commit unless hit is built as task T1-6b before T1-7; T1-8 may also tune `WAVE0_UNITS` (at most 16) until the Broken Crown 1v2 floor holds (the 7-13 bar stands); night-12 column 1 excludes seats that lose a decided match; column 2 passes when a map group's count is at least the lowest of stock's shifted-seed counts, Broken Crown 2v2 judged as one group (both widen 7-12).
- **After kill check D (user, 2026-11-21):** T1-6b builds "commit, answer locally, let go" in place of the probed variant: a launched wave keeps the team objective; a hit wave with no detour takes one to the best-scoring armed enemy unit or building within `DETOUR_REACH` 10 cells of its hit units' centre that it has not let go in the last `LET_GO_TICKS` 300; the whole wave attacks it until it dies, the wave has not been hit for `DETOUR_CALM` 90 ticks, or it is farther than `DETOUR_REACH` from every wave unit (this case stamps a let go); then back to the team objective; an enemy that does not hit the wave is ignored.
- **After T1-8's first matrix (user, 2026-11-21):** wave growth stays as built (from wave 3 the size target rarely binds; waves grow through wave 2 only, to revisit with late income, P15); the owner window check adds a kiting step, and if it gets free damage wave units return fire in weapon reach while marching; the Broken Crown 1v2 floor is the stock bots' own 1v2 minimum on the same 81 jobs, 7,413 (replaces the 1v1 minimum 7,887 for 1v2 in 7-13; 1v1 floors unchanged); defaults pass it, so no constant changes and no scoped rule enters.
- **Vehicles in every wave, BR7 (user, 2026-11-21):** after the owner window check ("the bot is only sending infantry waves, no vehicles"): from wave 1 a completed idle factory holds the bot's credits until it can buy its pick while the bot's vehicle value is below a per-faction target share of its army value; the barracks spends only what is left; after `HOLD_LAPSE` ticks the hold lapses. Wave 0 is unchanged. Not a Zero Hour default (Zero Hour builds wave templates; those are their own package after P15, "Bots field mixed waves", and P15 stays data-only, user, 2026-11-22).
- **BR7 values (user, 2026-11-22):** share 70 for all three factions and `HOLD_LAPSE` 1,800, plus a factory-rebuild hold: from wave 1, while the builder lives and a factory is the first missing building of the build order, the barracks does not spend either; both holds share one lapse; no second kill check.
- **BR7 lapse (user, 2026-11-22, after the owner's second match):** a hold lapses only after `HOLD_LAPSE` ticks in which the bot's credits did not rise, then the bot spends once and the hold starts again; no lasting lapse flag (Petra and PurpleWave hold until paid and give up only without income).
- **Wave cohesion, BR8 (user, 2026-11-22):** fast wave units must not run ahead of slow ones; by ordinary orders only, not a bot-only speed cap. First shape: units far ahead stop and wait for the wave (`REGROUP_SPREAD` 8 cells); the fallback agreed at its start was a group-speed order a human can also give. After the probe, the bar "bot-vs-bot rows that end on stock still end" exempts equal mirrors (reported, not failed).
- **BR8 as a group-speed order (user, 2026-11-22, after the owner's BR8 match):** stop and wait looked wrong in play, so BR8 becomes one optional `group_speed` flag on `move`, `attack` and `attack_move`: every unit of a wave marches at its slowest member's speed (Recoil's Ctrl-move; Zero Hour's teams march at the slowest member's speed); the bot sends waves, joiners and objective re-sends with it and detours without it; the human key binding comes later.
- **Mixed take (user, 2026-11-22, after the owner's BR8 match):** BR3's take changes from most expensive first to vehicles and infantry in turn, a vehicle first, each side most expensive first (ties lowest id), the other side alone once one runs out, until the share or the unit limit is reached; wave 0 had been all vehicles while the infantry stayed home.
- **Mirrors at the pins (user, 2026-11-22):** S1 is treated as an equal mirror from tick 9,000: it pins its outcome at the 18,000-tick cap (ongoing) and keeps its economy, production and combat checks up to the cap (since the gate fix round S1 ends at 9,765, winner 1); the 3v3 team match is pinned ongoing at its 45,000-tick cap as an equal team mirror (since gate fix round 2 it ends, on tick 40,182, winner 2), and the 2v2 trace decides whether team bots stall instead, which would need a tuning task before the gate (the trace shows no stall, [verification](p7-verification.md#t1-9-offline-2v2-trace)).
- **Bot lines in F3 (user, 2026-11-21):** bot lines in the F3 overlay, offline matches against bots only, never online; one line per bot, design approved 2026-11-22 ([design](../superpowers/specs/2026-11-22-p7-bot-debug-lines-design.md)).
- **BR4 share at the gate fix round (user, 2026-11-22):** the launching bot takes the larger of its even share and what its teammates' ready units cannot cover (wave 0's unit cap likewise), and each joiner the larger of its share of what is left and what the joiners after it cannot cover (decided for the owner at gate fix round 2, reversible), so the decision order no longer leaves a team wave short for any number of bots; the gate's bot bugs (BR7 holds only while the price is the reason, wheels in a group-speed bend, a stale joiner, the re-pick among live victims, the lapse after a buy, `released_by` from live seats) are fixed in the same round ([verification](p7-verification.md#gate-fix-round)).
- **After part 1's gate (user, 2026-11-22):** P2.3b (Build from the dock) comes next, before part 2.
- **Open:** 0 A.D.'s "don't shoot defences unless one is the objective" is not decided and not built.

### P7 part 2

Plan written 2026-11-24 ([plan](../superpowers/plans/2026-11-24-p7-2-team-online.md)) on `main` `7b69cb7a`, after night 8, part 1 and P2.3b merged; the design as fixed in the plan is the approved design and the plan is approved for the run once its readiness findings are applied (user, 2026-11-24).

- **Names (Q1):** `<name>` is the result-row name with a short faction tag (`P2 USA`; tags USA, China, FRC); start line "You and P1 USA vs 2 bots (China, FRC)" (decided for the owner, 2026-11-24).
- **1v1 leave line (Q2):** 7-20's line also replaces 1v1's "Your opponent left", under F27's Victory heading (decided for the owner, 2026-11-24).
- **Colours by player (Q3):** the host (player 1) is always blue and the guest (player 2) teal, in both windows; by colour, not by slot, since the Neon set swaps slots 5 and 7; replaces Q3's "by viewer" (user, 2026-11-24, after the 2v2 match).
- **Colour values (Q4):** base host `#628ffa`, guest `#0e92a7`, bots `#d6120c` and `#ec8600`; Neon host `#2f7bff`, guest `#00d8e8`, bots `#ff2f45` and `#ff7a00`; the ΔE76 test covers both sets, normal and deuteranopia (user, 2026-11-24; host and guest for Q4's you and teammate, user, 2026-11-24, after the 2v2 match).
- **Where (Q5):** only in matches with a human teammate; offline and 1v1 keep today's colours (user, 2026-11-24).
- **Ping key (Q6):** `G`, checked in browsers at the gate (decided for the owner, 2026-11-24).
- **Ping button (Q7):** shown only with a human teammate (decided for the owner, 2026-11-24).
- **2v2 records (Q8):** replayable; the header gains `teams` and `bots` (decided for the owner, 2026-11-24).
- **Rendered 2v2 row (Q9):** a scripted four-bot 2v2 on Ashfall, a gate task (decided for the owner, 2026-11-24).
- **Leave and quit questions:** each is one line in the confirm box, which widens to fit its text, never wrapped or split into two lines; the wording of every variant stays (user, 2026-11-24, after the 2v2 match, where "Leave the match? The match ends for / your friend too." wrapped in the 244 px box).
- **Defeated host's leave (Q10):** "You run the bots. Leaving ends the match for your friend.", with truthful 2v2 guest leave and quit questions (decided for the owner, 2026-11-24).
- **Host-left heading (Q11):** "Match ended", with 7-21's line under it (decided for the owner, 2026-11-24).
- **Refused send (Q12):** its own status `ended_send` with the relay-lost line; P8 words the reason (decided for the owner, 2026-11-24).
- **Mock-up review (Q13):** the player-experience reviewer on a static mock-up, plus an advisory War Room round that never blocks (user, 2026-11-24).
- **Approvals (Q14):** one local commit per green task on `p7-2-team-online`; one push of that branch at the gate, after the owner's match; never `main`, no merge, no deploy (user, 2026-11-24).

- **Play page (7-16):** two modes, `vs Bot · vs Friend`; under vs Friend an Opponents choice, "none" (1v1 against your friend) or "2 bots" (you and your friend against two bots), the two bot faction rows only for "2 bots"; no A/B (user, 2026-11-24, after the 2v2 match); replaces 7-16's three-entry row `vs Bot · vs Friend · With a friend vs 2 bots` (user, 2026-11-21), which replaced the Play page A/B of [Online teams refinement](#online-teams-refinement-user-2026-11-16) and of the [online teams design](../superpowers/specs/2026-11-16-online-teams-design.md).
- **Version mismatch (7-17):** a static mock-up checked by the player-experience reviewer, no A/B (user, 2026-11-21); replaces the version-message A/B of the online teams design.
- **Version line:** exactly "Your friend’s game is a different version from yours (v<version>).", the second sentence ("Whoever is behind updates or reloads, then the host creates a new match.") dropped; replaces the plan's 7-17 wording (user, 2026-11-24, War Room round `p7-2-team`).
- **Who left (7-20):** "<name> left the match" for every leave; the reasons (quit, connection lost, did not return in 60 s) come with P8 (user, 2026-11-21); defers the reasons of the online teams design's teammate-quit rule to P8; the panel still names who left.
- **Stall text (7-18):** "Waiting for your teammate…" (user, 2026-11-21).
- **Bot marker (7-19):** `P3 FRC (bot)` in lists (user, 2026-11-21).
- **Host left (7-21):** "The host left. The match is over." (user, 2026-11-21).
- **Bot slot faction (7-22):** the remembered pick, else the default (user, 2026-11-21).
- **Ping input (7-23):** a Ping button or a ping key, then a click; Alt+click as an extra; the key is picked at design and checked in browsers (user, 2026-11-21).
- **Ping sound (7-24):** a short tone through the announcer cooldown, below the base alarm (user, 2026-11-21).
- **Team colours (7-25):** by team in presentation: teammates two blues, bots orange and red; the colour difference is rechecked; `(bot)` stays the non-colour mark (user, 2026-11-21).
- **Waiting view (7-26):** lists every bot slot (user, 2026-11-21).
- **Hidden remembered map (7-27):** a muted line says so (user, 2026-11-21).
- **Invite link (7-28):** carries no settings (user, 2026-11-21).
- **Start countdown (7-29):** none; it stays P11 (user, 2026-11-21).
- **Quit panel (7-30):** heading "Match ended", no winner, after a teammate quits (user, 2026-11-21).
- **Own colour and start position:** choosing your own colour and start position goes into P11's lobby (user, 2026-11-24).
- **Ping tone (finish run):** the tone goes through the announcer's queue, priority 5 and a 150-tick cooldown, so a burst of pings sounds once and a base alarm outranks it (decided for the owner, 2026-11-24).
- **Armed click on a unit (finish run):** with the ping armed, a click on a unit pings that spot; only Alt+click skips an own unit, so Alt+double-click keeps its whole-map select (decided for the owner, 2026-11-24).
- **Defeated guest pings (finish run):** a defeated guest who watches may keep pinging (decided for the owner, 2026-11-24).
- **Ping look (user, 2026-11-25):** the flat ring looked jagged; the ping is now the owner's beacon sketch (dashed ground ellipse, light beam, outlined chevron, centre dot) with anti-aliased outlines, the ground ellipse at the old ring's size; the owner checked it on the test app in Safari and Firefox ("looks perfect").
- **Ping chip once the teammate left (finish run):** the Ping chip and `G` are hidden from then on (decided for the owner, 2026-11-24).
- **Audio asset list (finish run):** `tools/test_audio_assets.py` lists `sfx/ping.wav`, since that test pins each folder's contents (decided for the owner, 2026-11-24).

### P15

Plan not written; private input `p15-data.md`.

- **Prerequisites (15-1):** all three heavies from the existing factory, no new code (user, 2026-11-21).
- **Ids (15-2):** `usa_heavy_tank`, `china_heavy_tank`, `frc_heavy_tank`, `frc_suicide_infantry`, with the names in the packages list (user, 2026-11-21).
- **Bot lists (15-3):** heavies as a third `units_for` entry, one in three, tuned in playtests (user, 2026-11-21).
- **Paladin (15-4):** a Wargrid-own +10 % HP until its laser lands, tuned in playtests (user, 2026-11-21); the no-laser departure of the packages list stays. Kept at 550 after the laser landed, since Wargrid's laser leaves out Zero Hour's infantry zap; the bot-lab balance run with swapped seats in P15's hardening decides it (user, 2026-12-01). One Sapper leaves it at 50 HP, where one Terrorist kills a Paladin.
- **Overlord (15-5):** primary splash only, no secondary (user, 2026-11-21).
- **Terrorist blast (15-6):** the 500-damage 0.72 ring only (user, 2026-11-21).
- **Terrorist scope (15-7):** stays the stretch (user, 2026-11-21; as the packages list).
- **Terrorist chains (15-8):** a `not_similar` token in the Terrorist blast's `affects` plus one guarded line in `splash_victims` spares allied Terrorists only, enemy ones still die, as Zero Hour's NOT_SIMILAR; an armour row against the blast was rejected because it would have made batteries and rockets useless against Terrorists (user, 2026-11-21, after private `terrorist-armour.md` and the player-experience review).
- **Terrorist for bots (15-9):** not in the bots' barracks list, human only for now (user, 2026-11-21). Kept for P15 after the Sapper was built; bot use of the Sapper goes to P25 Bots that fight back (user, 2026-12-01).
- **Sapper trigger (user, 2026-12-01, after a director and a player-experience pass, private brief):** only its own attack sets the Sapper off; shooting it dead is always safe, and the counterplay is spotting it and shooting it first, so its own look and glyph must pass the advisory round. Zero Hour's other triggers (explosion, flame and laser deaths, keyed on a hidden per-weapon death type, `glainfantry.ini:1438-1440`) are left out; an A/B only if flame and artillery units make it worth testing. Being run over sets it off once tanks crush infantry (rider on Crowds that sort themselves (2)). Blasts the Sapper sets off without an order (idle, attack-move, and above all retaliation: idle Sappers within 4.8 cells of a shot ally run at the shooter up to 8 cells away) are watched in the owner's match first; a guard that holds an automatic charge while an own unit is in the ring is built only if the match shows unexpected own losses.
- **P15 Sapper round (`p15-sapper`, user, 2026-12-01):** C, the owner's sketch A3: a compact robot with a dark body, owner-colour shoulder plates, a cream visor band and a cream chest core with a steady light; no pack or antenna. Chosen over today's stand-in, the A2 robot and a human Sapper with a chest charge. The robot is new fiction for FRC; the Sapper still falls and fades like infantry. Its card glyph follows the body in an advisory round. Built and seen in the game: "I think the sapper looks good now" (user, 2026-12-01).
- **Whole-branch player-experience review (user, 2026-12-01):** the new units get a one-line "what it does" on the build card and in the faction guide, since the counter lines cannot say why to buy them (Heavy Tank: shoots down rockets fired near it; Twin-Gun: two shells a volley, slow and very tough; Sapper: blows up beside its target, hurts your own units nearby; the Scrap Tank keeps its salvage line), and the guide says the laser is not in the counter maths. The Light Tank gets two salvage tiers until ground batch A brings its rocket clip, reversing the three tiers of 2026-11-30, because its third crate filled a pip and played the tier-up for no gain; with its tiers full a crate pays credits.
- **Kind-row cap (15-10):** first in the package, roster order unchanged (user, 2026-11-21).
- **Card slot (15-11):** the heavy goes last on the factory card, keys stay put (user, 2026-11-21).
- **Display names (15-12):** `usa_heavy_tank` Heavy Tank, `china_heavy_tank` Twin-Gun Tank, `frc_heavy_tank` Scrap Tank, `frc_suicide_infantry` Sapper; named by weight, role or look like today's roster; Zero Hour's names (Paladin, Overlord, Marauder, Terrorist) stay source references only ([blueprint](../blueprint.md) §14) (user, 2026-11-22).
- **Heavy tank looks (15-13):** the three heavies get very different silhouettes per faction, as Zero Hour's do; the China heavy should be as iconic as Zero Hour's Overlord, in Wargrid's own geometric shapes, never a copy. Picked in a blocking War Room round before P15's first slice, since the look is the question; the round draws the FRC Scrap Tank in its three salvage tiers, which today show nowhere: both salvage guns share one fire sound (`sound_cues.gd`, `SHOT_BY_WEAPON`) (user, 2026-11-22; corrected 2026-11-29).
- **Heavy looks picked (15-13, user, 2026-11-29; War Room round closed):** china A Stepped citadel, size A Larger and taller (1.2 cells, 3.35 tall); usa B Wide turret on the deck (3.05); frc B Turret grows. The Scrap Tank gets three gun tiers in Zero Hour's style (faster reload per tier). Display names (15-12) kept.
- **China heavy size exception (user, 2026-11-29):** after a reference check (Wargrid's sim uses continuous positions and a per-kind radius, the one-cell limit exists only in `test_shape_audit.gd`; OpenRA and WZ2100 keep big units one cell, Zero Hour, Recoil and 0 A.D. use a per-unit radius, footprint or clearance class) the China heavy is an exception to the one-height rule and the shape audit: hull 0.6, turret 0.94 for this kind only, sim radius about 0.9 (data only, P15 stays free of sim code). One vehicle pathing width stays; a wider pathing class is decided once, before Emperor-sized units and P6.
- **Balance checks (15-14):** before the owner's match, two headless checks: the Scrap Tank at tier 0 and 2 against the China heavy and the kills it needs to reach tier 2 (Zero Hour's tier 2 gun does about twice the Overlord's damage per second on paper, on less than half its health, `weapon.ini:75-93`, `:235-256`); and the USA heavy against rocket infantry without its point-defence laser (`americavehicle.ini:1971-1976`), with a higher health bonus than 15-4's or the laser as its own small package if it clearly loses (user, 2026-11-22).
- **Balance checks done on paper (15-14, user, 2026-11-30):** cost-equal duels from Zero Hour values (private `research/p15-balance-checks-2026-11-30.md`; instant hits, no range or approach). The laserless Paladin at 550 HP loses to rocket infantry and the Battle Tank at equal cost (about 587 HP would level it): the point-defence laser becomes its own small package after P15, and P15's Paladin keeps 15-4's bonus. The Scrap Tank's tier 2 (about 141 DPS at Zero Hour values) is the risk; its tiers are asked on P15's one page with these numbers. A simulated check of the heavies (approach, range, fog; the bot lab with swapped seats) runs as a night item once the P15 slice exists.
- **One page answers (user, 2026-11-30; [one page](../superpowers/specs/2026-11-30-p15-first-new-units-one-page.md)):** the Scrap Tank's tier 2 is Zero Hour's two-shot clip at 750 ms (about 138 DPS) for the first slice, tuned after the owner's match and the bot lab, since tier 2 is rare in play and the duels started the Scrap at tier 2; the China heavy's hull reach is 0.75 as picked (the size exception's "hull 0.6" above is corrected to 0.75, turret 0.94); the heavies are ported as picked and stand beside today's line tanks until P2.4; the one page commits to the heavies (slice 1) and the Sapper (slice 2), further units are asked after the match.
- **Heavy gate, laser and glyph (user, 2026-11-30, after a director, player-experience and engine-gating pass):** 15-1 is reopened: a heavy building per faction, prerequisite the vehicle factory, produces the heavy (USA Armor Works, China Tank Arsenal, FRC Scrap Yard; about 2000 and 45 s as Zero Hour's Propaganda Center), data only; 15-11's factory card slot no longer applies. The Heavy Tank's point-defence laser is built in P15 as slice 2 (new simulation code) instead of its own package after P15; 15-4's +10 % stays. The heavies get a heavy glyph of their own now.
- **Salvage after match 1 (user, 2026-11-30, after a director and a player-experience pass):** a War Room round picks the crate look (clearly visible, in Wargrid's art direction, not the owner's example mock-up style; P2.5's crate pick of 2026-11-13 shown as option A) and the tier display for every weapon salvager; P15 also gets a salvage slice: idle or guarding salvagers with tier room fetch a crate within about 3 cells and return (any order cancels; bots get it through the same rule; Zero Hour's guard code has the state but never sets the crate), and a crate goes first to a weapon salvager below its top tier, then by lowest id.
- **P15 salvage round (`p15-salvage`, user, 2026-11-30):** the crate is B, an FRC heap on a mat (unequal grey boxes, one white, a drum and a tyre on a cream mat; one cell, hull-high), replacing P2.5's crate of 2026-11-13. The tier is B, three pips on the one-unit panel and on each kind row, chosen over the recommended words; the director and the player-experience reviewer did not discourage it and added, decided for the owner: the pip that just filled flashes on pickup; the salvagers' build card says crates upgrade the gun, then pay credits; with three pips filled the one-unit panel adds a muted `· crates give credits`; a kind row fills to its lowest tier and adds `+` when a unit in it is higher.
- **P15 laser round (`p15-laser`, user, 2026-12-01):** D, the owner's handoff: straight flat-ended cyan dashes of one width (about 2.5 px core, 10 px dash, 2.5 px gap at zoom 1) over a faint wider cyan underlay, no dark edge, the whole line at once for about 100 ms; at the intercept a borderless diamond flash with four small diamonds flying out, about 130 ms, in ice white (white centre, pale cyan rim), chosen over the handoff's cyan rim; no dark fragment; effects shrink with the map at far zoom; the rocket stays as it is. The laser sets aside the 2026-11-15 "warm white cores only" rule; its cyan sits next to Neon teal, which the owner saw in the round.
- **Armed Pickup rocket tier (user, 2026-11-30):** the top tier already fires `pickup_rocket` as Zero Hour's Technical (`TechnicalRPGWeapon`, 50 explosion, 1 s); in P15 its shots get the rocket streak and the Heavy Tank's laser shoots them down (Zero Hour's laser takes every small missile), keyed on a missile flag on the weapon rather than the damage type. A gun look per tier on the Armed Pickup and the Light Tank is a rider on P2.4. The Light Tank's crate tier 2 keeps the tier-1 gun as in Zero Hour (`glavehicle.ini:121-138`); its difference is the rocket clip of the purchased Scorpion Rocket upgrade (one rocket, two at crate tier 2, every 15 s), which comes with ground batch A's upgrades.
- **Salvage fetch rule (user, 2026-11-30, after a Zero Hour and other-RTS research pass, director and player-experience reviews):** humans and bots alike, an idle or guarding weapon salvager below its top tier, 2 s after its last order and its last combat target, fetches a crate its team sees within 3 cells of its home spot, when no enemy unit or defence its team sees is within 5 cells of the crate; one claimant per crate; it returns home; any order cancels; combat ends the trip where the unit stands; a crate it fails to reach is skipped for 20 s; no move marker, a ring in the claimant's colour on the crate. Manual pickup by touch stays for every salvager at any distance. A departure from Zero Hour, where only a computer player's killer was sent to its crate with no range limit, and retail never fired it (the crate id is cleared before its lookup, EA `AIUpdate.cpp:902-905`; fixed in the community fork behind `RETAIL_COMPATIBLE_CRC`, PR #3481). This corrects the earlier note that Zero Hour's guard code never sets the crate. Not taken: excluding selected units (selection is not simulation state, and crates drop while the army is still selected); bots only (breaks the same-rules aim).

## Hybrid economy frame (user, 2026-11-22)

Input: the owner's brief on a hybrid economy with strategic locations (private `research/hybrid-economy-brief-2026-11-22.md`), critiqued and answered in a 12-question round; facts and open questions in [late-game income](../questions/next-economy-late-income.md). This is the frame for a design proposal, not a package: nothing is built from this section alone.

- **Three layers:** finite supply piles with collectors stay the primary economy, as Zero Hour; capturable income points add a territorial economy; capped passive income (Supply Drop Zone, Hackers and Black Market in ground batch A) keeps players alive after the piles run out (user, 2026-11-22).
- **Principle, a floor and not parity:** a player who ignores points keeps a working economy and stays a useful teammate in 3v3, but an equal opponent who holds them is ahead. Essential units and technologies never require holding a point (user, 2026-11-22).
- **Baseline in two steps:** step 1 is Zero Hour's oil derrick as it is, fixed pay with nothing built on it (200 every 12 s, `civilianbuilding.ini:25108-25111`), measured in bot matches and a playtest; step 2, a post built and upgraded on the point (the Dawn of War reference), is designed with those numbers in hand (user, 2026-11-22).
- **Income target, measure first:** no number yet. The brief's +15 % for one point and +30 % for two are dropped as a target because they had no baseline; a Zero Hour derrick is about 35 % of one working depot's 2,880 per minute (inferred). Bot matches measure how far holding half the points swings a game, and the design then states the target as a share of total income (user, 2026-11-22).
- **Pay per extra point:** flat in step 1, as Zero Hour; falling returns (the Zero-K overdrive pattern) only if the measurement shows the leader running away (user, 2026-11-22).
- **Team pay:** a point pays only the player who holds it, as Zero Hour (user, 2026-11-22).
- **Capture rule:** any infantry, no upgrade, with a set capture time that pauses while an enemy unit stands nearby. A recorded departure from Zero Hour's 1,000 upgrade and 23 s channel (`upgrade.ini:163-166`, `specialpower.ini:491-493`), because points must be cheap to take and retake all match (user, 2026-11-22). Time and radius are open.
- **Passive cap rule:** a player's capped passive income in total stays clearly below one working depot, so points still matter late. The brief's four Supply Drop Zones pay 3,000 per minute together (inferred from 750 each), which is too many under this rule. Counts per faction are open (question file Q8 to Q11) and would revise the uncapped ground batch A answer (user, 2026-11-22).
- **Caches:** the first experiment once the baseline plays well: a neutral point builds up a capped bonus, paid to whoever captures it, a variation of the derrick's one-time 1,000 (`AutoDepositUpdate.cpp:120-141`) (user, 2026-11-22).
- **Networks parked:** trade routes, hubs and link raids are neither designed nor prototyped; revisit only after capture points have been playtested, since they need authored maps, a link display and bots that reason about a graph (user, 2026-11-22).
- **Research:** the four engines with local source (Zero Hour, Warzone 2100, Zero-K, OpenRA) plus one fetched primary source for Dawn of War's strategic points and listening posts; Company of Heroes is left out (user, 2026-11-22).
- **Placement:** a Later item of its own, Fight over income points, split from map life; the design proposal says what it needs (capture, fog or not, bots, maps) and the owner places it then (user, 2026-11-22).
- **Open for the design:** where points sit on each map (Ashfall has 8 derrick spots, the others were not found), a point whose building dies, a leaver's points, how bots take and contest points, the HUD's income display, the faction look, and every number above.

## Late-income wizard round (user, 2026-11-22)

The open questions of [late-game income](../questions/next-economy-late-income.md) after the [hybrid economy frame](#hybrid-economy-frame-user-2026-11-22). Q8 to Q11 revise the uncapped ground batch A answer.

- **Q3, where points come from:** Zero Hour's derrick spots plus points added in Wargrid's map data, so every map has a set number per player (user, 2026-11-22). The owner doubts that Zero Hour's derrick spots sit where Dawn of War's strategic points would; the design checks each map's spots against that and may move or add points.
- **Q8, which sources get a limit:** each kind on its own: Supply Drop Zone, Black Market, Internet Center and Hackers (user, 2026-11-22).
- **Q9, how many:** 2 Supply Drop Zones and 2 Black Markets per player; the Internet Center stays at 1 (user, 2026-11-22). The owner flagged the USA and FRC gap this leaves at Zero Hour rates (1,500 against 1,200 per minute, inferred); Q11 closes it.
- **Q10, Hackers:** earn only inside the Internet Center, whose slots drop from Zero Hour's 8 to 4, so the building is the Hacker cap (user, 2026-11-22). At Zero Hour rates that pays about 670 per minute, 1,330 at Heroic (inferred); the owner flagged the balance against USA and FRC, closed by Q11.
- **Q11, pay:** each faction's full capped set pays the same total; 1,200 per minute is provisional, and the figure is set by the bot-match measurement of the frame, below one working depot as the cap rule requires (user, 2026-11-22). Factions differ in how their passive income can be raided (planes, a capturable market, killable Hackers), not in how much. Zero Hour's per-building rates are replaced.
- **Q12, a destroyed building:** the Dawn of War way: the point itself is never destroyed, only captured. In step 1 the derrick can be captured but not destroyed; in step 2 the post shields its point, and destroying it loses its upgrades and their pay and opens the point to capture, while its holder may rebuild (user, 2026-11-22). Source: fan wikis only, no primary source found (private `research/dawn-of-war-points-2026-11-22.md`); a departure from Zero Hour, where a destroyed derrick is gone for good.
- **Q13, capture bonus:** 1,000 once per point per match, to the first owner only, as Zero Hour (`AutoDepositUpdate.cpp:120-141`) (user, 2026-11-22).
- **Q14, bots:** every level captures and upgrades nearby free points; from Regular up bots also attack enemy points (user, 2026-11-22).
- **Q15, look:** step 1 keeps one neutral derrick shown in its owner's colour; step 2's post gets one shape per faction with the same numbers (user, 2026-11-22).

## Income points proposal round (user, 2026-11-22)

Questions from writing the [income points proposal](../superpowers/specs/2026-11-22-income-points-design.md) and its builder and player-experience checks.

- **Point layout:** two points per seat, one home point near its own start and one contested point between opposing seats or in the centre; Zero Hour derrick spots kept where they fit, Ashfall's four pairs merged into single contested points (user, 2026-11-22).
- **Approach:** a point is a neutral, invulnerable derrick building with an owner, a capture timer and a payout; not a map zone, not part of batch B's Capture Building (user, 2026-11-22).
- **Floor before batch A:** step 1 waits for ground batch A's capped passive set, so a player who ignores points never runs out of income once the piles are empty; no pre-owned home point, no temporary trickle (user, 2026-11-22).
- **Switch:** "Income points" is a lobby match setting, on by default, synced with the match settings (user, 2026-11-22).
- **Capture times:** the proposal's 20 s capture and 7 s neutralise are a starting point, tuned by playtest; 30 s and 10 s is the second pair to try (user, 2026-11-22).

## Esc menu round (user, 2026-11-24)

War Room round `esc-menu` (`warroom/rounds/esc-menu/`, pictures in `docs/images/esc-round/`) for P18, blocking; a player-experience pass and one fix round before the owner saw it. Zero Hour's Esc menu has five buttons and no controls text (CnC_Generals_Zero_Hour `0a05454`, `QuitMenu.cpp:88-105`). Three picks are the recommendation; the menu is not.

- **Menu (A):** buttons only (Resume, Settings, Controls, Leave match, Quit on desktop); no mouse primer. The package's risk stays open: the first match must teach the mouse elsewhere (the first-match hints candidate in packages).
- **Controls (A):** one page, two columns, Mouse left; Camera, Commands, Groups and Other right.
- **Settings (A):** switches in one column under GRAPHICS, SOUND and GAME; Quality as a Low/High toggle.
- **Page (A):** a page replaces the menu, `‹ Back` and its title top left, `Esc: back` top right.
- **Defaults stated in the round, kept:** "Back to main menu" becomes "Leave match" and keeps its confirm box online (a bot match leaves at once); Quit in an online match asks first, in its own words ("Quit the game? Your opponent wins and the room closes.", buttons Quit and Cancel); Esc on a page returns to the menu, on the menu resumes; Mouse rows in button order with P17's `Right-drag`, `Middle-drag` and, on macOS, `Two-finger swipe` and `Pinch` rows; no rebinding.

## SB5 planning answers (user, 2026-11-24)

The owner questions from the SB5 planning run (research dossier, private) for the [SB5a plan](../superpowers/plans/2026-11-22-sim-boundary-sb5a.md) and the [SB5b plan](../superpowers/plans/2026-11-25-sim-boundary-sb5b.md).

- **Plans on `main` (Q5):** both plans landed on `main` before the SB5a night (`5a0aba1c`), so the run branch contains its plan.
- **Deck window (Q6):** starting the SB5a night approves Task 13's visible window on the Steam Deck over SSH (Deck windowed runs approved 2026-11-20); the Mac stays headless.
- **Night settings (Q7):** the night's proposed settings are adopted (the SB5a worktree and its tool allows in, the stale P16 worktree out).
- **After a P7 part 2 merge (Q8):** the SB5a night runs every task with local checks only; push, CI, benchmark and gate reviews stay with the owner.
- **SB5b Task 5 (Q1):** the browser benchmark and the release-build fault probe move to SB6, as the design's package cut has it.
- **SB5b approvals (Q3):** the test-app deploy, the branch push and the rendered benchmark window are asked once, together, for one named commit after local checks pass.
- **Listen check (Q4):** a ten-minute offline match with music and combat plus a rematch on the threaded test app, repeated in a chat app's browser where the link check passed.
- **Chat-app link check (Q2):** Discord only, and report-only, not a blocker before production goes threaded (links from chat apps are not a high priority); softens the SB5b gate of the [critique review](#sim-boundary-critique-review-user-2026-11-18).
- **SB6 arms (Q11):** the physics-cap arm is dropped; SB6 compares the worker against inline.
- **Input after an online end (Q12):** blocking input after an online match ends, as Zero Hour does, rides on P2.3a2 with its end wording.
- **SB6 go-rule limits (Q9, Q10):** set at the SB6 plan, with SB5a's measurements in hand.

## Lobby prototype answers (user, 2026-11-24)

The owner wrote an HTML lobby prototype (private) that improves the launcher now and leaves room for later lobby features. Answers before its War Room round:

- **Placement:** a new package, P20 A lobby for every match, right after P7 part 2 and ahead of P15; Skirmish and Host game share one slot page; P11 later adds ready-up and humans on both sides into the same layout.
- **Features that do not exist:** stay hidden, as the [new launcher](#new-launcher-user-2026-11-13) rule has it; the layout reserves room where each goes (Quick play, public games, larger formats, match settings, bot levels), so adding one later does not redesign the page.
- **Start flow:** online, the friend lands in the slot list and the host presses Start match; no ready badges until P11; no relay or protocol change.
- **No match format row:** the map decides how many slots there are (one per start), as in Zero Hour; fewer players than starts stays allowed, for example a 1v1 with a friend on a 4-start map; never more players than starts, so a 2v2 never runs on a 2-start map; the format shows only as a label worked out from the teams (director and player-experience reviewer, both recommended; user, 2026-11-24).
- **Round first:** a blocking War Room round built from the prototype (the look is the question): Play page (mode cards against today's mode row, reopening the P2.1 "no mode-card start screen" rule), slot list layout, slot colours (player colours, decided after the P7 part 2 match, against team colours), invite placement, guest view, map and faction pickers. Added after an engine and modern-RTS idea sweep (user, 2026-11-24): start pick on the map preview and a colour per slot with clash handling (both already planned for P11; the round shows where they go so the layout reserves room), a Random faction, and the host closing any single start (OpenRA). Out: a launcher results page (the in-match result panel stays), lobby chat, spectators; remembering the last setup and Play again exist already (P2.1, P2.2).


## Lobby round (user, 2026-11-26)

War Room round `lobby` (`warroom/rounds/lobby/`, pictures in `docs/images/lobby-round/`) for P20, blocking; drawn from the owner's lobby prototype (private) with the player-experience pass and one fix round before the owner saw it. Six picks are the recommendation; step 6 took an option the owner asked for.

- **Play page (B):** no start screen; Play opens on the lobby page with a Mode row (Skirmish, Host game), Join stays in the sidebar; the P2.1 "no mode-card start screen" rule holds. The mode cards (A, with a column kept for Quick play) are remembered for when Quick play and public games exist.
- **Unused starts (B):** no rows; one line "2 of 4 starts used" with + Add bot. A player who joins takes a free start and the count grows (asked by the owner, confirmed).
- **Slot list (A):** grouped under Team 1 and Team 2 headings.
- **Start pick (A):** click a free start on the map preview; markers in player colours; the host closes a single start there. P20 builds it (user, 2026-11-26), moved forward from P11; `StartSpots.assign` already takes chosen starts.
- **Colour (A):** a player colour swatch per row; no colour pick (stays P11).
- **Invite (D, added on the owner's note):** the Mode row becomes a toolbar: mode left, the room's code with a copy icon right, the code stays after the friend joined. Explanation (step 9 `invite-text`, C, user, 2026-11-26, after a player-experience pass): a small INVITE CODE label above the box, a visible Copy label that turns into "Copied" with a check for 2 s, and a tooltip on the box, "Send this code to your friend. They enter it under Join." (web: "Send this link to your friend."); no explanation line. A tooltip needs hover, so touch screens see only the label. No empty gap for Private or public: the toolbar is right-aligned, so that control is added later to its left (user, 2026-11-26). No separate Invite button while there is no friend list (Claude's default).
- **Guest (A):** the host's settings as text, only the guest's own faction editable; "The host places the starts."
- **Pickers (B):** inline dropdowns for map and faction; Random last in the faction list, picked when the match starts.
- **Defaults stated in the round, kept:** a joining friend lands on the host's team when bots hold the other side and on the other team in a 1v1; the host moves players with the row's ••• menu; leaving with a friend in asks first ("Switch to Skirmish?"); the online way out is "Stop hosting"; Start match stays locked while the open slot waits; a map with fewer starts than players asks first ("Switch to Dry Wells?") and removes the extra bots; maps with fewer starts than the humans present are greyed in the picker.
- **Open for the build:** which team a bot added with + Add bot joins (allied bots stay the Later item Team up with a bot); whether changing the map after the friend joined needs a protocol message (P11 lists it).

## Lobby build answers (user, 2026-11-26)

The one page's "Open for the build", answered before P20's first slice after a player-experience pass, the game director and three research passes (reference engines, web; private).

- **Hold before Start match (C):** the relay starts a room the moment it fills (`relay/room.go`), so the launcher keeps the lobby open after the relay's `start`; the host's Start match opens the match and the guest's window follows when the host's first lockstep frame arrives. No relay or protocol change. The signal works for any seat count, but friends arriving one by one and per-match seat counts still need relay protocol 3 or P11's lobby service, which replaces the signal and keeps the screens (confirmed, user, 2026-11-26). A headless two-client test with a late host start runs first; if it fails, fall back to holding in the faction step with lockstep running.
- **Lock (at Get invite code):** choosing Host game only switches the page; the code slot shows "Get invite code", which opens the room and locks map, teams and bots (they turn to text with one line saying why); each player's own faction stays open until Start match. P11 unlocks; there any host change clears everyone's ready (OpenRA, 0 A.D., Warzone 2100 and s25client all do this).
- **+ Add bot (side without humans):** offline matches become 1 against several bots in this slice. No team move for bots in P20: the button says it adds an enemy bot and the bot row's ••• menu removes it; a night spike sizes Team up with a bot, since the bots already pick friend and foe by team.

## Lobby look after the first bot match (user, 2026-11-26)

The owner played a bot match on slice 1 ("the rest looks fine") and asked for changes; a UI/UX pass, the player-experience reviewer, the game director and a research pass (private) answered first.

- **Look:** the launcher moves to the prototype's navy and cyan look with the War Room picture's density (`docs/images/lobby-round/lobby.html` CSS) in P20. This replaces the P2.1 rule "the minimal set keeps today's grey" for the launcher and pulls the launcher half of One look from menu to match into P20. Faction emblems stay out (none exist yet).
- **Invite:** one press, "Copy invite code", opens the room, locks the setup and copies the code; a line before the press says the map and bots are fixed once there is a code. A web check of the clipboard after the relay round trip comes first; the visible Copy label is the fallback. The box takes the shape of the owner's joined box (muted "Invite code", bold code, a "Copy code" segment); the exact look is picked in a War Room round with a few variants.
- **Remove a bot:** an X replaces the ••• menu (one click, no confirm, tooltip "Remove bot"); its hover look is picked in the same round. Every row reserves the action column, so the faction dropdowns line up.
- **Join:** the sidebar's Join page goes; Join game becomes the third mode in the Mode row (Skirmish, Host game, Join game). The round shows it.
- **Decided by Claude, not asked:** the count line names the limit when + Add enemy bot is greyed (a bigger map fits more bots; 1 kept for your friend; online games take up to 2 bots), with the same text as the button's tooltip.

## Lobby look round (user, 2026-11-26)

War Room round `lobby-look` (`warroom/rounds/lobby-look/`, pictures in `docs/images/lobby-look-round/`), blocking, after a player-experience pass; all three picks are the recommendation.

- **Remove (A):** a grey X that brightens on hover, in the action column every row reserves; tooltip "Remove bot", one click, no confirm.
- **Invite box (B):** the owner's joined box ("Invite code", bold code, "Copy code" segment) with a copy icon, turning into "Copied" with a check.
- **Join game (C):** a centred card, no slot list until joined. Owner's note: the card does not ask for the faction; the player picks it on the next screen (the joined guest view). The owner's reference for the card (private) is a small dialog: "Join a game", "Enter the invite code from your friend.", an "Invite code" field, Cancel and Join game.

## Live room in P20 (user, 2026-11-26)

After the look round the owner reopened hosting: the code should appear when Host game is clicked, may be shared by voice or chat (Copy is optional), and re-creating rooms on a settings change is rejected. An architect pass, a research pass (Steam, Photon, Unity, PlayFab, Epic lobbies; OpenRA and 0 A.D. code), the game director and the player-experience reviewer agreed on the standard lobby pattern (private).

- **Live room (design 1, protocol 3):** reverses "no relay or protocol change in P20" and the lock at Get invite code (Lobby build answers). Host game opens the room at once and the code stays until Stop hosting; the relay stores the host's settings (host-only `settings` message, forwarded to the other seats; `welcome` carries the current settings; a `joined` message tells seats already in the room); the room starts on the host's `start_request`, not when it fills; a guest leaving before start frees the seat for the same code; the host leaving closes the room; each settings change restarts the idle expiry up to a cap. Hold C retires. The relay serves protocol 2 and 3 rooms side by side. P11 keeps ready-up, humans on both sides and colour pick; its backend choice stays open (option A keeps all of this, option B removes about 90 relay lines).
- **Friend's view:** updates live with one line naming each change; the friend's faction pick survives setup changes; both views say who can start.
- **Factions visible both ways (user, 2026-11-26, owner's look):** each player sees the other's faction live before Start match: the host's pick rides in the settings snapshot; the friend's pick reaches the host through a guest-to-host message in protocol 3 (added before the relay deploy), and the host folds it into the snapshot so the match start carries every faction. Random shows as Random.
- **Theme split for now (user, 2026-11-26):** the navy look lives in `game/ui/launcher_theme.tres` on the launcher scene only; the project theme is `game/ui/game_theme.tres` (the match keeps its look). The two rejoin into one theme when One look from menu to match takes its match half.
- **Later, not P20:** Play again returning both players to the lobby with the same code (P9 or after the friend evening).

## Lobby after the friend match (user, 2026-11-26)

The owner and a friend played slice 1 on the production relay (owner on the web test build, friend on a Windows export of the same commit); the lobby "worked, nothing to fix", the match "plays real well".

- **Start pick (slice 2):** each player places their own start on the map preview; the friend's choice rides on the existing protocol 3 `pick` message and the host folds it into the settings, so no new relay message is needed.
- **Order:** slice 2, the owner's look, then one hardening pass and the merge.
- **In-match findings** (F57 to F61 in the [findings list](../STATUS.md#findings-list)) stay out of P20 and go to their packages.
- **No start countdown:** a friend's last-second faction switch is P11's ready-up, the OpenRA way (P11 row).
- **Allies start together (user, 2026-11-27):** an unpicked player is placed next to a teammate who picked a start; Zero Hour sends them to the farthest free start (GeneralsGameCode 967a361d7, GeneralsMD GameLogic.cpp:946-975).
- **Every mode leaves (user, 2026-11-27):** while hosting or joined, any other mode in the Mode row asks before it stops hosting or leaves, then switches.
- **Predicted starts later (user, 2026-11-27):** showing where bots and unpicked players will start once someone picks waits for the owner's look at slice 2.
- **Skirmish while hosting (user, 2026-11-27):** a Skirmish click in the Mode row opens the "Stop hosting?" question instead of a disabled button with a "Stop hosting first" tooltip; the friend expected Skirmish to leave hosting. Built in slice 2.

## Battlefield art round (user, 2026-11-26)

War Room round `battlefield-art` (`warroom/rounds/battlefield-art/`, pictures in `docs/images/map-art/source/` and `docs/images/art-direction-study/`), advisory input to Map life; no package started.

- **Ground (A, cell shading):** the game keeps today's per-cell shades. The owner first picked B (broad warm and cool patches, `paintGroundWash` in `pics.js`), then flipped A and B in an uncommitted Art Lab slice at zoom 0.5 on sand and dark ground with the picked firm cliff: "infantry still visible, but the patches look strange; keep cell shading." The slice was dropped.
- **Inspiration (E, hybrid):** illustrated ground that fades around armies and bases, colour kept at the edges, as the preferred study only; no note, so no detail is routed to a package. It is unproven in game, and the rejected patches were the same kind of wash; an in-game flip of the fade alone comes before any build.

## Faction guide round (user, 2026-11-27)

War Room round `faction-guide` (`warroom/rounds/faction-guide/`, pictures in `docs/images/faction-guide-round/`), blocking, for P21, after a player-experience pass.

- **Layout (A, roster list and one detail card):** not the recommended C (cards); the owner judged cards infeasible once the roster grows later in the game. Owner's note: make it clearer that the China and FRC columns also belong under "Beats" and "Weak against"; the label "first weapon" was unclear to the owner (it means an FRC unit's base weapon before salvage upgrades), so the build words it plainly or explains it.
- **Counter wording (B):** enemy units by name, grouped by faction.
- **F44 handling (A):** print the counters as computed; no balance fix before P21.

## P20 slice 2 look (user, 2026-11-27)

The owner's look at the merged slice 2 on the web test. Checked against Zero Hour, OpenRA, 0 A.D., Warzone 2100 and the Recoil games (Beyond All Reason, Zero-K).

- **Every mode leaves:** kept. Switching between Host game and Skirmish many times is safe. Each Host game opens a new room, and the relay deletes the old room as soon as its connection closes. The relay's tests cover this (`TestRoomsDoNotLeakGoroutines` opens and closes 60 rooms and leaves none; `TestHostLeavingClosesRoom`). The per-address limit ("too many joins" after 10 quick joins, refilling 1 a second) is off on fly until `WARGRID_CLIENT_IP_HEADER` is set; until then only the shared limit applies, 20 joins refilling 20 a second, and past it a join reads "relay busy". Both fail safely.
- **Closing starts dropped:** the host's right-click that closes a start on the preview goes. Zero Hour and Warzone 2100 close only whole player slots, and among these games only OpenRA closes a single start. It was also flaky: the preview ignores double-clicks (`map_preview.gd`), so a second right-click within about 0.4 s was dropped. That cause was found in the code, not reproduced.
- **Host places bots:** following Zero Hour (`SkirmishGameOptionsMenu.cpp`, the start buttons on the map), the host clicks an empty start to put the next bot without a start there, and clicks that bot again to clear it. Bots nobody places keep Zero Hour's fill rule; the hint stands for it (answer below). Under that rule a new team takes the free start farthest from all taken ones, and a teammate takes the free start nearest its team.
- **Join game screen inline:** no card. It is left-aligned like the other modes: the title "Join a friend's game", one line of help, the INVITE CODE label, the code field and the Join game button on one row, and "You'll choose your faction after joining the lobby." below.
- Rematch keeping picks was not tested; the owner expects it to work.
- **Fill rule shown by the hint only** (user, 2026-11-27): the preview draws only placed starts; "The game places the rest" stands for the rule, because the seed decides it at the start.
- **A click on a placed start only clears it** (user, 2026-11-27), without Zero Hour's hand-over to the next player without a start.
- **Gate review follow-ups** (user, 2026-11-27): a free start's hover ring takes the colour of whoever a click would place, and the guest's cues name the bot; the map hint stays short, and switching Skirmish and Host game keeps dropping bot placements.

## Zero Hour mechanics rounds (user, 2026-11-29)

The [mechanics question file](../questions/next-zh-mechanics.md) and the open points of the [mechanics preparation](zh-mechanics-prep.md#open-points-for-the-owner).

- **Command card:** the data-driven card is part of T1, built with the `upgrade` and `ability` commands (user, 2026-11-29).
- **First signature per gate:** Paladin laser (USA), Overlord add-ons (China), salvage tiers (FRC) (user, 2026-11-29).
- **Look rounds:** one per visual family across all factions, so one effect has one look (user, 2026-11-29).
- **Q1, missile whose target died:** burns out without damage, as Zero Hour (user, 2026-11-29).
- **Q2, Dragon Tank fire wall:** laid at once as a fixed line of burning patches along the attack direction, a departure from Zero Hour's stream of flame shots (user, 2026-11-29).
- **Q3, Toxin Tractor pool:** grows with the spray as Zero Hour: a medium field after at least 4 shots, 10 s of life per second sprayed, at most 180 s; the decided "cleans its spot first" rule applies to it too (user, 2026-11-29). Refines [batch A](../questions/next-batch-a.md) Q9's fixed 10 s, which had only the small field in view.
- **Q4, Nuke Cannon deploy:** by itself as Zero Hour, 3.3 s each way, with a committed deploy: a set-up or pack-up once started finishes, it packs up only for a move order the player gives, and deploying and attack pathing share one range check (user, 2026-11-29, after a player-experience review). The fix targets Zero Hour's pack-and-unpack flicker at the edge of range, whose cause was read in the source, not reproduced in the game: the deploy test and the pathfinder use different range checks and nothing locks the state (`DeployStyleAIUpdate.cpp:121-152`, `:170`, `:206`). First evidence: a headless test with a target moving across the range edge counts one deploy and at most one pack-up in 30 s.
- **Q5, fire spread:** not in A1; it comes with the China gate (A3), and until then only what a flame weapon hits burns (user, 2026-11-29).
- **Q6, low power and research:** research slows at the same 50-80 % rate as production, a departure from Zero Hour (user, 2026-11-29).
- **Q7, repeated effects:** per kind as Zero Hour: poison restarts its duration and keeps its tick timer, burning runs down a flame meter, a disable overwrites its end time (user, 2026-11-29).
- **Q8, designator bonus after the paint ends:** lasts until the shooter's next shot at an unpainted target, so one more fast reload, as Zero Hour (user, 2026-11-29).
- **Q9, recharging ability on the card:** the cell is disabled with a clock overlay until ready, as Zero Hour; the exact look comes from the `mech-card` round (user, 2026-11-29).
- **Q10, drones in the selection panel:** unselectable, no row, as Zero Hour, Zero-K and BAR (user, 2026-11-29).
- **Q11, fire-rate change mid-reload:** the pending wait restarts at the new rate, as Zero Hour and as horde and gattling ramp already ship (user, 2026-11-29).
- **Q23, aiming the fire wall:** one click on a ground point; the wall runs from the tank toward it, as Zero Hour (user, 2026-11-29).
- **Q12, factory repair:** a damaged vehicle drives to its War Factory or Arms Dealer and is fully repaired in 5 s, in A1 with the other repair work, as Zero Hour (user, 2026-11-29).
- **Q13, heavy tanks crush vehicles:** yes, with the crusher rules in the advanced avoidance package: a tank crushes anything of a lower crush level, as Zero Hour (user, 2026-11-29).
- **Q14, battle plans:** arrive with the Strategy Center in the USA gate (A2); search and destroy's stealth detection joins in batch B (user, 2026-11-29).
- **Q15, reactor overcharge:** in the China gate (A3), as a toggle on the reactor's card, as Zero Hour (user, 2026-11-29).
- **Q16, FRC Stinger Site:** in the FRC gate (A4) with its crew of three soldiers that can be shot one by one and are replaced 30 s after dying, as Zero Hour (user, 2026-11-29).
- **Q17, civilian garrisons:** a package of their own right after civilian buildings arrive as pathing obstacles (user, 2026-11-29).
- **Q18, garrison clearing:** arrives with civilian garrisons (Q17), since faction buildings that hold infantry are immune (user, 2026-11-29).
- **Q19, cliff crossing:** with Colonel Burton in batch B, as one passability change for him and the Combat Cycle, which drives on the ground until then (user, 2026-11-29).
- **Q20, satellite hacks:** with the Internet Center in batch A, after fog of war (P22), as Zero Hour (user, 2026-11-29): Hack One shows what enemy command centers see, Hack Two what every enemy object sees, for 20 s every 4 minutes (not the whole map; wording corrected 2026-11-29).
- **Q21, captured factory:** builds the enemy faction's units from its own card, as Zero Hour (inferred from the source, see the question) (user, 2026-11-29).
- **Q22, FRC camouflage netting:** with stealth in batch B (user, 2026-11-29).
- **Roster review:** the Hijacker stays in batch B; the Angry Mob stays in A4 with a redesign; the ECM Tank waits for aircraft; Nuke Cannon neutron shells, Scud warhead switching and the Toxin Truck's per-tier weapon entries are dropped or folded into data; the other cuts stay proposals ([blueprint roster cuts](../blueprint.md#ground-batch-a-after-unit-avoidance-user-2026-11-06-scope-refined-2026-11-07-not-designed)) (user, 2026-11-29).

## Licensing direction (user, 2026-11-30)

- Wargrid stays GPL-3.0-or-later; a Steam release would be a GPL build without the Steamworks SDK (option A of the IP strategy review, private). A proprietary or dual-licensed model is revisited only once the rights questions are answered and original maps exist (blueprint M9, Own maps).
- Dropped: the relay and protocol as a separately licensed module, and extracting a generic simulation core; under A they buy nothing and nobody outside asks for them.

## Licensed audio round (user, 2026-11-24; written 2026-12-01)

War Room round `licensed-audio`; the picks in use are wired in `tools/audio/licensed.py`.
- Fire and impact: rifle F (Laser Pistol Shot Automatic C), carbine B (Laser Pistol Shot Single A), cannon B (Particle Gun A), launch C (Missile Launch B), impact B (Rocket Explosion A).
- Weapons without a unit yet, not wired: flame C (Roar + Quantum Engine; acceptable, but some hiss frequencies are hard on the owner's ear, and the owner asks what a future-warfare flamethrower would sound like), spray B (Hiss + Magnet Pump), plasma A (Torch + Quantum Engine).
- Music: menu C (Night Infiltration), match A (Conflict; the owner asks to hear more of the assault pack), assault A (Assault MainTheme), assault more B (Incoming, a calmer part), industrial 1 E (Knuckles), industrial 2 D (Shadowrun, not wired); neither Pinkbloom track.

## P25 bot answers (user, 2026-12-01)

- P25 changes the bot's own orders only; the unit rules stay the player's. A hurt wave learns who hit it (defence buildings included) and retargets that attacker, switching at most about once per 10 s, after Zero-K's and Warzone 2100 NullBot's group retaliation.
- A bot's chase lets go by PurpleWave's rule: a unit does not follow a fleeing target into the range of a threat that is not already hitting it, and holds at its own range instead (`Combat.scala`, PurpleWave 88c1056aa). Zero Hour's guard leash is not added unless the owner's match still shows long chases.
- While infantry is most of what a bot has seen, two of every three barracks and line-factory picks are anti-infantry; the heavy factory keeps its turn. Zero-K, NullBot and PurpleWave all keep such a hedge.
- Engine comparison: bot engines report, 2026-12-01 (private).
- Review answers (user, 2026-12-04): a hurt wave finds who hit it by the `combat.target_id` of enemies it sees, defences ranked first, with weapon reach as the fallback (PurpleWave's way; most reference bots read an engine attacker record, left out to keep the simulation state unchanged). The let-go rule also covers units sent by `_defend`. The mix shift is checked on launched wave rosters first; waves take anti-infantry first only if the shift does not show there.

## P27 answers (user, 2026-12-01)

Selector rounds on the Zero Hour weapons study's decision list (private, 2026-12-01, §14); the [one page](../superpowers/specs/2026-12-01-p27-shots-you-can-see-fly-one-page.md) carries the details decided for the owner.

- Q2: a landing shell or missile hurts only what is inside its blast where it lands; there is no guaranteed direct hit on the target (Zero Hour default, `Weapon.cpp:1609-1615`). Vehicles and buildings are still always hit because shells bend after them and missiles lock on; walking infantry can leave the blast of a shell or rocket scattered against it, which flies to a fixed point (`Weapon.cpp:1152-1155`).
- Q3: shells and missiles travel; the Scout Car and Tunnel Hub guns stay instant like rifles and machine guns (a recorded departure: Zero Hour delays their damage 9-11 frames without a projectile).
- Q4: missiles fly at Zero Hour's speeds: launch at 6 cells/s, up to 9 cells/s, homing, a certain hit once close (Missile Battery 2 to 16 cells/s) (Zero Hour default, `weaponobjects.ini:3342-3346`, `locomotor.ini:3196-3217`).
- Q5: a shot whose target died or was removed flies to the last known point and bursts there, shells and missiles alike (a recorded departure: Zero Hour's missiles fizzle once the body is removed while shells explode, study §15.6).
- Q7: retaliation, the base-under-attack alert, kill credit and the salvage drop happen at impact; a shot from a launcher that died meanwhile gives no credit and drops no crate (Zero Hour default, `ActiveBody.cpp:362`, `:671-727`).
- Q8: no overkill guard; units keep firing at a target already doomed by shots in flight (Zero Hour default).
- Q9: shells stopped by buildings on the way wait for ground batch A1, built with line of sight.

## P22 fog looks round (user, 2026-12-01)

Advisory War Room round `p22-fog-looks`; both looks stay as P22 built them.
- Ghost panel: keep the LAST SEEN time and the grey health bar on a ghost's selection panel.
- Start note: A, "Grey = fog", the note bottom centre between the selection panel and the command card.

## Day run 2026-12-05 (user, 2026-12-05)

Decisions for the day run that built six lanes on one integration branch, `day-2026-12-05`. What each lane decided for the owner is on its one page (`docs/superpowers/specs/2026-12-05-*`); package states are in [STATUS](../STATUS.md).

- **Lanes:** one run with P3 minimap, P13 maps, bot allies offline (the Later item Team up with a bot, the seat only), P2.3a3 marks as a stretch lane, F83 and a small findings batch (F61, F75, F30, F59) (user, 2026-12-05). After the P25 merge, P29 Stuck units still shoot joins the F83 lane as its second fix, and P30 Bots that counter your tanks stays out of the run as the candidate for the next night run (user, 2026-12-05). New units are not in it; the run ends by preparing the artillery package (minimum range plus one artillery unit per faction: a one page, failing tests, a blocking War Room silhouette round) (user, 2026-12-05).
- **Maps:** P13 ships Defcon 6 as Flashpoint and Tournament Island as Breakwater, bare (no decoration, no biome); Alpine Assault is not in it, and decoration and biomes become their own later package (user, 2026-12-05).
- **Water:** drawn flat on every map, Dry Wells and Broken Crown included; the builder picks the default colour and an advisory War Room round lets the owner change it (user, 2026-12-05). Built default (agent): `Palette.WATER` `#2b5d6f` with a 1 px shore line; it sits at about 2:1 against the owner side colour, which the advisory round shows with an aircraft over water.
- **Flashpoint teams:** Flashpoint is a 3v3 map under the shipped "teammates start side by side" rule, which answers P13's first design question of 2026-11-17; the run measures the teams `StartSpots.assign` gives over 50 seeds first, and a team split across the ring is reported, not shipped (user, 2026-12-05). Measured: no team split ([more maps](more-maps.md#p13-flashpoint-and-breakwater-2026-12-05)).
- **One gate for the day:** one integration branch, the owner's matches cover all lanes, one hardening pass; each lane still lands on `main` as its own squash commit with its own tip tag, and a lane that is not green parks without blocking the rest (user, 2026-12-05).
- **Per-lane review:** through the CI review workflow (`ai-review.yml`) (user, 2026-12-05). As run, the workflow failed in its squash step after a dispatch checkout that leaves no `origin/main` ref, so every lane got an in-session Opus review instead ([F84](../STATUS.md#findings-list)).
- **Team colours offline:** in an offline match of more than two players, hue families: you blue, each ally its own cool hue, each enemy its own warm hue; the minimap's shapes are the cue beside colour. A plain self/ally/enemy switch with editable colours is not built now; it rides on the Later item Play it your way (user, 2026-12-05).

## Visual polish workshop (user, 2026-12-05)

After day-run match 1 (Breakwater) the owner took the minimap, placement, selection, order and power-loss complaints to a design workshop (WP1 to WP8; the handoff, screenshots, the check of each WP against Wargrid and the owner's words are in the private notes, `day-2026-12-05/workshop/`). Wargrid names: WP1 to WP3 minimap and power, WP4 placement, WP5 selection, WP6 orders, WP7 "Overlord" is the Twin-Gun (`china_heavy_tank`), WP8 the Play menu. The packages cut from it are P31 to P38 in the [day lane](../packages.md#day-lane); this section holds the owner's answers, not the build detail.

**Process and order**
- **Queue:** workshop packages come next in the day lane, before P30 and artillery. P30's first step (the headless bot-lab check of the 7450 netplay loss) may run on the lab VM or as a night backup meanwhile; artillery follows its round (user, 2026-12-05).
- **Day run:** merges as built after match 2 and the gate; the workshop packages follow as their own branches. P2.3a3's match-1 verdict is "change" for selection, move and placement marks (user, 2026-12-05).
- **Gate:** Wargrid's flow, not the workshop's blocking stop per package: slice, owner match, then an advisory War Room round on in-engine captures; a blocking round first only where the look is the question (mark colours, Twin-Gun body) (user, 2026-12-05).
- **Night run of 2026-12-05:** WP5 selection brackets first slice, branched from the day-2026-12-05 tip. Backups: mark-colours capture round prep, Twin-Gun round prep, the P30 bot-lab check on the lab VM (user, 2026-12-05).
- **Day run stage F advisory round:** drops the minimap diamond/square, lobby wording and reticle/dash steps; keeps water and shore, team colours and the F30 listening step (user, 2026-12-05).

**Selection (WP5, P31)**
- **Hover:** a faint copy of the selection bracket (about 45 %); the drag preview is the same. This gives up "told apart by shape" (2026-11-15) at this one spot (user, 2026-12-05).
- **Selected building:** brackets behind the body, on the ground, the building hides the far corner. This closes the open P2.3a3 question "outline above or under": under (user, 2026-12-05).
- **Owner match (user, 2026-12-06):** "much better"; infantry keep the closed diamond at the default zoom (the owner looked at a minimum-mark-size capture and kept today's look).

**Colour system**
- **Mark colours:** workshop turquoise, coral and amber against the art bible's white with no red are decided on in-game captures in a blocking War Room round (`mark-colours`), on sand and grey ground with red, orange and green units in frame. It blocks P36 (placement colours) and P35 (orders) (user, 2026-12-05).

**Minimap (WP1 to WP3, P33 and P34)**
- **Projection:** one version for everyone, no setting (the owner rejected the workshop's toggle). The research and the reviewers favour B; the owner compares four variants side by side in the in-game lab first: B plain, B dressed, C plain, C dressed ("dressed" = tips or edges reach the slot edge, leftover corners in the off-map tone with a frame line), picks one and it ships. The lab build is presentation only (minimap, `map_preview.gd` and fog transform together; corner clicks clamp to the map edge) (user, 2026-12-05).
- **Markers:** shape = owner (square own, disc ally, diamond enemy, as 2026-12-05), size = class (infantry small, vehicles larger, buildings by footprint); no fat discs (user, 2026-12-05). (Superseded 2026-12-07: shape = class, colour = owner, as set out next.) Reversed after the P33 match, where the markers still read as blobs and at 2 to 3 px a disc, square and diamond look alike: shape = class (infantry dot, vehicle square, heavy larger square, building outlined footprint, supply small muted gold diamond), colour = owner, so the team colours' hue families carry ally and enemy alone; the sizes come from a captured round of three sets (today's, fine 2 / 3 / 4 / 4 to 7 px, ultra-minimal dots), terrain returns to moderately muted (user, 2026-12-07). After the reference minimaps: a fourth set B' (infantry 2, vehicle 4, heavy 5 px); minimap terrain colours may be decoupled from the battlefield's, geography kept; camera frame one screen pixel; an enemy-only dark keyline shown as a round option for colour-blind players; remembered buildings as dim hollow footprints; bar: very good on a 24 to 27 inch desktop, good on a 16 inch laptop, best effort on the Steam Deck (user, 2026-12-07). Marker round `p33-markers`: set B is the provisional baseline, the neutral grey ground wins, the enemy keyline stays provisional; no set reads well enough at play size for bases, dense armies and infantry beside buildings, so the next round tests pixel alignment, units drawn above every building and filled against hollow buildings, judged from full-screen captures at HUD size and short moving clips, before any density-aware drawing; no number labels, marker spreading or clustering without evidence that the simpler fixes fail; the upright diamond stays; purple for teal is a later package (user, 2026-12-07). Then set C (every mobile unit a fine dot) replaces B as the baseline: the references (Zero Hour, StarCraft II, Age of Empires IV) tell no unit classes apart in a group either, so armies read by their area and bases by their footprint (user, 2026-12-07). The minimap's jobs, in order: ownership; locating friendly and enemy forces; telling stationary buildings from mobile forces, so buildings and units never merge into one blob; recognising concentrations of military activity; navigating terrain; recognising attacks and other important events. Better buildings get their own investigation (user, 2026-12-07). Round `p33-jobs`: on set C and the grey ground, buildings are dark filled plates (the owner colour 70 % toward the canvas), every enemy mark and group has the dark rim, the minimap's fog darkens to 65 % (the battlefield's fog is unchanged), and an attacked own or allied unit or building blinks white inside the amber ring, as 0 A.D. pings attacked entities. Plate ships everywhere, though framed was picked on the terrain step; the blue plate beside water (dE 9.6) is a known weak spot for the P33 match. The defaults are built now, before the P31/P32 merge (user, 2026-12-07).
- **Reduced motion:** one Settings row for all transitions, added with whichever of radar (P34) or orders (P35) lands second (user, 2026-12-05).
- **Sounds:** radar down and up cues plus a placement tick replacing the generic click, picked in one listening round; no extra synth per order, the unit voice stays the one acknowledgement (user, 2026-12-05).

**Placement (WP4, P32 and P36)**
- **Per cell:** only blocked cells get the strong mark; open cells of a refused footprint stay muted; fog, path and prerequisite causes still mark the whole footprint. The simulation's placement preview returns its blocked cells (query only, the same check the order uses; Opus review). Thin footprint outline, no grid beyond the footprint (no engine in the sweep draws one). This reverses the 2026-11-19 whole-footprint X for terrain and object blocks (user, 2026-12-05).
- **Reason:** on the HUD refusal line while hovering, in player words, before any click. Credits never colour the ghost (user, 2026-12-05).

**Orders (WP6, P35)**
- **Move:** converging brackets (about 150 ms close, hold, fade, about 400 ms in all); the closing ring is the fallback if captures read the brackets as "selected there" (user, 2026-12-05).
- **Destination:** one quiet deduplicated mark per destination while the units are selected, gone on deselect, arrival or a new order. The refused-order X lands with P2.3a2, which owns the refusal answer path (user, 2026-12-05).
- **Waypoint and queue marks** belong to the planned queued-orders work (STATUS "Controls from a friend's playtest") (user, 2026-12-05).

**Twin-Gun (WP7, P37)**
- **Order:** the Twin-Gun pilot first, as a small package; its result re-checks P2.4's tank picks before P2.4 redraws the Battle and Rotary Gun Tanks, since the complaint covered all China tanks (user, 2026-12-05).
- **Round:** a blocking `twin-gun-weight` round shows both a mass within today's 3.35 units and a taller heavy, against today. The same round tests a lighter lit side for all owned units (contrast bar re-measured) and vehicle shadows that scale with the hull (infantry keep 6 px); picked, this reverses "shadow size unchanged" (2026-11-15) (user, 2026-12-05).
- **Art direction:** the workshop's text enters beside the art bible as "proposed" (FRC reworded to scrap and salvage); lines are promoted as each package passes (user, 2026-12-05).

**Play menu (WP8, P38; after ally-bots is on `main`)**
- **Bot rows:** a row menu with "Move to other team" and "Remove bot" (reverses the 2026-11-26 one-click X) (user, 2026-12-05).
- **Numbers:** start numbers; a row shows the number of the start it holds, empty until picked (user, 2026-12-05).
- **Start picking:** both ways (select a row, then a start; with no row selected a click places you, then each bot) (user, 2026-12-05).
- **Predicted starts:** not now; 2026-11-27 stands (user, 2026-12-05).

**Agent defaults, reversible on the owner's word (not owner decisions)**
- Workshop tokens map onto existing Tokens (cyan to `sel`, amber to `amber`, coral to `warn`); turquoise is the only new hue and lands only if `mark-colours` adopts it. Low power keeps `warn`, not amber.
- Selected and focused controls look different (selected = fill plus underline, focus = a separate ring).
- WP8 team panels use a neutral accent (label plus grey bar), never the relation hue families.
- No radar "back online" brackets (a fourth bracket meaning); the cyan sweep and a rising cue confirm.
- Blocked-cell marks draw above the placement ghost; placement corner accents are shorter than selection brackets.
- No UI-scale setting; captures at 1280x720, 1280x800, 1920x1080, a wide size and Retina; web build and Deck at each package gate.
- The handoff and screenshots stay private; tracked docs cite them by file name, marked private.
- Mock-up text ("Bulldozer", "x / 4 slots") is not a pick; Wargrid wording stays.

## Bot hosting for P9 (user, 2026-12-06)

Answers to the [bot hosting research](bot-hosting-research.md)'s review proposals.
- **Bot owner:** P9 keeps host-run bots as P7 built them (seat 1, Mac host). Giving the bots to a native desktop seat when one is present is revisited in P8's design (user, 2026-12-06).
- **Server bot seat:** spiked after P8, and only if host-run bots fail P9's Deck measurement or P8's fresh-brain restart test (user, 2026-12-06).
- **Browser or Deck bot host bar:** over 3 runs each, the Deck Firefox host's median guest stall time per minute stays within 25 % of the Mac host's (or within 1 s per minute, whichever is larger), and its median "Waiting for player N" count per run is at most 2 above the Mac host's; otherwise bots need a desktop host, with a reason line in Create match (user, 2026-12-06).

## Workshop rounds answered (user, 2026-12-06; recorded 2026-12-07)

War Room picks from the evening of 2026-12-06, read back at the 2026-12-07 kickoff (the rounds ran on branch servers and were missed by the morning read-back).
- **Minimap shape (`minimap-projection`):** B, the upright diamond, for every player; corners B, dressed, so the map reaches the edges of the minimap square (user, 2026-12-06). Built on `p33-minimap-lab` (P33).
- **Mark colours (`mark-colours`):** B with C's placement: building spots are coloured, a turquoise free spot and a coral blocked one in the fill, lines and crosses ("B, what with the placement looking like in C) (not white)"); move, attack and rally marks stay white on their dark edge (user, 2026-12-06). Placement thereby leaves the art direction's white-marks rule; the colours fold into P32 before its match (user, 2026-12-07), so P36 keeps only what P32 does not take.
- **Twin-Gun weight (`twin-gun-weight`):** body C, taller (today's body stretched to 4.3); shadow B, a flat 2:1 shadow as far as each vehicle's hull reaches (riflemen keep 12 x 12 px); sides B, a lighter lit side (mid slate) on owned units and buildings (user, 2026-12-06). The owner asks for a director, player-experience and accessibility check of the shadow and lit-side picks before P37 builds them.
- **Twin-Gun lit side on grey ground (`twin-gun-grey`):** A, today's lit side `#1c2e39` stays on both grounds; this reverses sides B above. B measured 2.07:1 on grey ground (bar 3:1) and no lighter side reaches 3:1 there; on sand at zoom 0.63 B differed but did not read deeper ("B differs but doesn't read deeper at 0.63"). The taller body and the hull shadow stay. The Product Design Director recommended A, the game director D (B on sand, today's on grey) (user, 2026-12-07).

## P31 selection brackets round (user, 2026-12-07)

Advisory round `selection-brackets`, answered after the P31 merge: keep the corner brackets (A) and the under-stroke width as built (A), and the brackets hold at every window size (yes). Faint hover and drag-box preview: B, the faint white at 60 % so it reads white on sand, its under-stroke still at 45 % of the full one (`MapMarks.FAINT_WHITE`; user, 2026-12-07).

## Coral lightness round (user, 2026-12-07)

Round `coral-lightness`, owed from P32's gate: a refused building spot's fill, outline and crosses take B, the lighter coral `#ff9585` (1.48:1 on sand, 2.16:1 on grey ground, against today's `#f47b6c` at 1.18:1 and 1.72:1), for placement only; the HUD's warning colour `warn` stays `#f47b6c` (user, 2026-12-07; no note, so the round's placement-only default holds). Built in P40.

## P40 pair look (user, 2026-12-08)

Round `p40-pair-look`, every pick as built: the 35 % fill draws under the see-through building, so on a refused spot the outline and crosses carry the refusal (B; this replaces "under P32's coloured marks" for the fill); the free spot keeps the turquoise fill and outline, the refused spot the lighter coral fill, outline and crosses, one outline round the footprint as P32 matched, today's shared block as the model; the body finish, the coral body, staging and the unit behind the ghost confirmed (user, 2026-12-08).

## P15 advisory round (user, 2026-12-08)

Advisory round `p15-advisory`, defaults already built in P15, all kept: one stand-in heavy building shape for all three factions, the heavy tank's strip glyph tells apart from the Rotary Gun's, and the Sapper keeps its glyph, the boxy robot without a rifle (user, 2026-12-08).

## P35 order marks (user, 2026-12-09)

Round `p35-pair-look` was closed without per-step picks: the owner found its 14 near-identical pages gave no way to answer except accepting every recommendation, so the marks were judged in the running game with an A/B key instead. A, the build as made, stays: converging brackets for a move and the quiet destination mark; B is kept at tag `archive/p35-marks-b` (user, 2026-12-09). The pair-look rule changed with it: the whole look first, at most about four forks, motion judged in game (`AGENTS.md`, user, 2026-12-09).

## Attack-move mark (user, 2026-12-09)

Round `attack-mark`: attack-move keeps the move's white chevrons (A), against a coral mark (B), coral with an x (C), double chevrons (D1) and inward chevrons (D2), compared on sand, grey and dark ground, rapid alternation, a crowd, greyscale and three colour-vision simulations (comparison at tag `archive/attack-mark-lab`). The game director, the player-experience reviewer and the product design director all advised keeping A. The A03 reference research (private) found every source-available reference with a transient ground marker shares it between move and attack-move, with Zero-K the one exception by colour and size only. Two riders followed: armed attack-move gets its own cursor in P39, and the order-controls work shows queue lines only while Shift is held, plays no voice for a leg added to a moving unit and draws no new mark for force-attack (user, 2026-12-09). P39's card asks whether fast move and attack-move orders in a fight can be told apart; a "no" reopens a distinct attack-move mark in white shape, never colour.

## P39 cursors (user, 2026-12-10)

Round `p39-cursors`, every step C, the Wargrid-drawn set in the map marks' language (white over a dark edge, sharp at any size): attack the map's reticle, cannot move the struck ring, the pointer arrowhead, the eight-way pan the notched arrowheads. Move: not C's ring and dot but P35's closed chevrons, so the cursor matches the mark a move click draws (note on the move step). Armed attack-move: C's attack reticle with P35's four closed chevrons around it (asked after the round, since it had no attack-move step). C's sizes and line widths were starting values nobody picked; the pair look shows them.

## P39 pair look (user, 2026-12-10)

Offscreen captures of the slice beside the round's C pictures: attack and cannot move as picked; the pointer and pan arrows came out smaller with a thinner edge and are rebuilt at the round's size and edge. On macOS and the web a cursor image's pixels count as points, so those platforms use the 32 px image (the picked size, a little softer on a Retina screen); Windows and Linux use 64 px at 2x. The move cursor keeps the built numbers (chevrons on a 13 px circle, 6 px arms, a 4 px +), and armed attack-move the 9 px reticle inside the chevrons on a 17 px circle in a 40 px image.

## P39 cursor re-pick (user, 2026-12-12)

After a collage of the built cursors in match frames, the owner supplied a picture for move and attack-move: four right-angled chevrons pointing out on a diamond, a dot in the middle for move and a + for attack-move, white over a thin dark outline; it replaces P35's closed chevrons and the reticle inside them. The pointer is to be 15 to 20 % smaller. Size and stroke were left to the agent's judgement; three independent judges (fidelity to the picture, legibility on a Mac's 1x image, fit with the set) chose a 40 px image, with 2.7 px chevron strokes and 5.25 px arms, a 1.9 px dot and a 9.6 px + of 2.2 px bars, in the pointer's filled style with its shared dark rim; the pointer is drawn at 0.8 of the picked arrow. Differs from the picture: about 0.8 of its size beside the tanks, a softer outline with mitred corners, stair-stepped diagonals at 1x, and the attack reticle stays as picked, smaller than move, on the owner's answer (the picture's has outward ticks and a +, and matches move's size).

Same day, in play: the owner found the 40 px move cursor comically large at the farthest zoom, where a match starts, and fine at the closest. A research pass (private `research/cursor-size-2026-12-12.md`) found that every reference keeps its cursor at a fixed 20 to 32 px and none scales it with camera zoom; Wargrid's units are what is small ([F102](../STATUS.md#findings-list)). The owner picked one thin, crisp edge for every cursor (the move pair's 1.8 px edge with a 0.6 px feather), the pointer stays 15 to 20 % smaller, and the move pair's size was picked in play, where F8 flipped between the picture at 28 px (the smallest that keeps the four chevrons apart) and a simpler 24 px look: the owner picked the 24 px look, four chevrons with no dot for move and a + inside for attack-move.

## F55 rebuild site click (user, 2026-12-10)

While an FRC rebuild site is being rebuilt, a click picks the site, never the hole under it, as Zero Hour masks the hole for the player and the AI (`RebuildHoleBehavior.cpp:282-295`, `CnC_Generals_Zero_Hour` `0a05454`). An own builder's right-click there shows the cannot cursor and the line "Already being rebuilt"; Zero Hour issues no order and says nothing (`ActionManager.cpp:487-503`), so the cursor and line are a deliberate departure, chosen so P39's cursor tells the player the click does nothing. Built with P39.

## P2.3a2 owner questions (user, 2026-12-10)

Answered from the one page on `p2-3a2-why` (questions 1 to 4 and 7; 6 waits for slice 1's match as the page recommends; 5 is superseded by the P35 re-order fix below):
- **Voice:** "cannot", not "can't": "Cannot move there", "Cannot attack that", "Cannot go in there", "Cannot unload that", "Cannot see that target". P32's two placement words follow: "Cannot build there right now", "Your builder cannot reach that spot".
- **Words:** every recommended row as listed on the page, in that voice: "No armed units selected", "Out of range", "Outside the map", "No room inside", "Already being rebuilt", "Supply pile is empty", "Queue full", "Unit is inside a transport", "Too many orders at once", "Select only collectors", "Scout the build site first"; neutral "No longer in the queue", "Already finished".
- **Unreachable click:** presentation reads the ordered units ending `blocked` with no destination and shows "Cannot move there"; no simulation change. A partly reachable group gets no line; the match checks it.
- **Its acknowledgement:** the line clears the live chevrons and the quiet destination mark, with the beep.
- **Refusals a player cannot cause:** "Order not possible" beeps.
- **Click-time check (slice 2):** online only.
- **After the match (PX review):** "Supply pile is empty" is coral with the beep whether the pile ran dry before the click or vanished on the way; the cancelled entry that has just finished reads "Already finished", as the finished site does. The silent and grey rows, which an offline match cannot show, are checked online at the next friend session; the merge does not wait for it.

## P35 re-order mark (user, 2026-12-10)

A new move click hides the faint destination marks it sends units away from at once, rather than leaving them until the order runs (p35-harden-night review). Built on `main` (OD12, OD13).

## P37 shadow looks (user, 2026-12-08)

Round `p37-shadow-looks`, answered before P37 builds: the hull shadow stays the grid-aligned rhombus as picked, centred, 30 % on every ground, darkening where shadows overlap (A on turn, offset, grey-dark, overlap); vehicle hull shadows show at every quality, not only High (B; riflemen keep today's rule), so P37 needs a benchmark row for that pass on Low (user, 2026-12-08). Shadows draw before the horde and crate rings, and P37's pair look adds a capture with marks, health bars and a tight horde (build details).

## P37 pair look (user, 2026-12-08)

Round `p37-pair-look`, answered before the P37 match: yes on all four steps. The taller Twin-Gun and the hull shadows stay as built, with the differences the round listed (Power Plant pad and rim, hard pixel edges, roof streaks, ground pattern). The Low-quality look, the marks over the shadows and the vehicle shadows also stay as built (user, 2026-12-08).

## Day 2026-12-05 advisory round (user, 2026-12-08)

Round `day-2026-12-05-advisory`, every default kept as built: water A, teal-blue with a shore line; team colours A, green first; "Structure lost." and "Not enough credits." yes; refusal beep A, +10 dB (F30). The announcer stays 3 dB lower (F59), answered from matches because the step's mixed clips were not kept; the beep's clips were missing too and no refusal was noticed in recent matches, so a later match with a refusal on purpose can still reopen its level (user, 2026-12-08).

## Night reviews at kickoff (user, 2026-12-07)

- **Dry Wells balance input:** the wp5 night's bot lab had China win 37 of 40 against USA on Dry Wells in the Twin-Gun era (unverified, private `wp5-night/p30-botlab.md`); it is input for P37 and the P15 heavy tank numbers, after P30's varied matches confirm it (user, 2026-12-07).

## Knowledge audit decisions (user, 2026-12-10)

Answers to the [knowledge portability audit](../audits/knowledge-portability/consolidation-plan.md#owner-decisions):

- **Exploration:** welcome in named spikes and in the relay and netplay area; package work keeps "do not scaffold future systems".
- **Bot play styles:** five (aggressive, economic, defensive, raider, adaptive), the blueprint's 2026-11-29 scope; the three of 2026-11-08 and "raider was cut" in the question file are superseded.
- **Lobby backend:** the separate lobby service is the direction of 2026-11-09 and is re-decided at M9 planning, now that the live room runs in the relay.
- **Private stays private:** the outside-reviewer recipes, the reference-project table with its licence verdicts, the reference-sweep inputs and the research method stay in the private notes; tracked files name them. Agents on the owner's machine can read them; a cloud agent or the CI review cannot, and a public "never port from" line for that case was offered and declined.
- **Working agreement:** the autonomy rules are copied into `AGENTS.md` now, for every agent product, and reviewed about 2026-12-14; code style and the default loop go in with them as the audit plan's first step. The kickoff lane table is dropped.
- **Benchmark on a busy host:** never skip or dismiss a run by load average alone; a back-to-back pair decides. (The question named "the pair's own A/A check", which does not exist per run: the pair gate reports PASSED, FAILED or INCONCLUSIVE, and an inconclusive pair is rerun later.)
- **Night token alarm:** about 250M by default; a handoff may set another number.
- **Data layout:** the [decision](data-layout-decision.md) is approved as the standing direction.
- **This file:** it gets a topic index and "superseded" notes first; no split or rename now.
- **Spike evidence:** the unit-avoidance spike note is to be restored into the tree with paths cleaned (done 2026-12-10: [unit-avoidance-spike.md](unit-avoidance-spike.md)); the `archive/*` tags stay local; a ledger of rejected experiments carries the conclusions.
- **Readability bar:** very good on a 24 to 27 inch desktop, good on a 16 inch laptop, best effort on the Steam Deck, for every small mark, not only the minimap.
- **Keyed randomness:** the keyed generator is an input to the Cheaper step package only.
- **Follow-up round (same day):** Heavy Tank hit points stay unchanged and the item is closed (the bot lab found no reliable difference between 550 and 587, [packages](../packages.md)). The War Room picks sync stays a tooling note without a package row. `tools/session_usage.py --lanes` stays as an on-demand option. F47 is measured first and closes if running infantry escapes the USA defence at a rate near Zero Hour's. Measured the same day and closed: [STATUS](../STATUS.md) F47.
- **Memory notes round (user, 2026-12-12):** of the 51 agent memory notes, 34 were covered by tracked files or the private notes, or wrong today, and are retired. Seven notes' rules that existed only there are now tracked: reference departures as owner questions, player-facing numbers from the reference standard, and private notes before a gap claim ([AGENTS.md](../../AGENTS.md#read-before-changing)); a branch's handoff is read before pushing it ([AGENTS.md](../../AGENTS.md#working-agreement), from the red-runs note); a review for documentation with code claims ([AGENTS.md](../../AGENTS.md#verification-and-desktop-use)); an outside brief's goals survive refinement ([night run](../night-run.md)); red branch runs ([kickoff](../kickoff.md)); pages in Firefox, asked first ([agent map](../agent-map.md#war-room-warroom)). Three working preferences moved to the owner's personal instructions; device, cloud and account facts moved to `machines-and-accounts.md` (private). Runs and windows on the Steam Deck need no question ([performance ledger](performance.md#target-factor-measurement-2026-11-06)).

## P9 owner questions (user, 2026-12-13)

Answered from the p9-prep-night morning summary (private) and the one page on `p9-three-friends`:
- **Protocol:** P9 bumps to protocol 4 beside 2 and 3, not an extended 3; an old relay refuses 4 with the message the client already shows.
- **Room start:** the P20 live room ([live room](#live-room-in-p20-user-2026-11-26)): the host adds or removes a friend slot while waiting, Start match unlocks when every friend slot is filled, and turning an empty slot into a bot shrinks the room. This replaces "the match starts when everyone has joined" (2026-11-16).
- **Converted slot:** the bot joins the humans' team, so two friends still get a 3v3; only one slot can be converted. It keeps the empty slot's player number (seats 1 and 3, the bot is P2), one contract for P8 and P10.
- **Relay for the 3v3 match:** an experimental relay on its own new Fly app serving protocols 2, 3 and 4, not the production relay; it costs money on the owner's account, and creating it waits for the owner's own instruction naming the app.
- **Play again with two friends:** the line names who pressed and who is awaited ("P2 pressed Play again · waiting for you and P3").
- **Leftover units of a defeated player** ([M9 drops](../questions/next-m9-drops.md) Q9): destroyed at once and the defeat latched, as in Zero Hour (`VictoryConditions.cpp:192`, `:220` @ `0a05454`); the night had recommended keeping today's rebuild comeback. A research pass (private, `defeat-leftovers-and-vision-2026-12-13.md`) found that no reference engine keeps a defeated player's units or lets them return: OpenRA kills them, 0 A.D. hands them to Gaia, and Warzone 2100, BAR and Zero-K defeat whole teams instead.
- **What a defeated player sees** (Q8): the whole map, as an observer, as Zero Hour and every engine checked do.
- **Command digest (G7):** a digest of every input executed in the 30 ticks before the hash tick, folded per tick with tick and player and reset at each hash tick; a computed 0 maps to 1, so 0 still means unavailable. Departs from the rider's A2 (that tick's commands only), which would read an input difference at tick 17 as a state divergence; research pass (private, `netplay-digest-fingerprint-2026-12-13.md`).
- **Fingerprint (G7), revised (user, 2026-12-13, after the owner's research branch `research/netplay-determinism`):** one SHA-256 identity over the simulation's rules and its unit, building and weapon tables; the selected map keeps its existing SHA-256 check (`match_settings.gd:21-50`), so an edit to a map nobody picked blocks no room. Replaces the morning's "own FNV with every playable map folded in, since a guest's hello carries no map", which missed that check. Public protocol-4 builds still refuse a missing or 0 fingerprint, with a test for a client whose fingerprint fails to compute.
- **Mismatch line, revised (user, 2026-12-13):** one action per device and no blame: on the web "Your copies of Wargrid don't match. Reload Wargrid, then rejoin.", on desktop "Your copies of Wargrid don't match. Install the same release as your friends, then rejoin." A different selected map keeps "Your copy of Ashfall differs from the host's".
- **Start names its seats (user, 2026-12-13, after an independent review of the slice, private):** a protocol 4 start request carries the human seats the host's settings assumed, and the relay ignores one that no longer matches the room, so the host clicks Start again; a slot removal racing a replacement joiner can no longer make one player both a human and a bot.
- **Pair look `p9-pair-look`** (raw picks: whole yes, fit B, menu B, colours yes, lines yes; no notes) and its selectors (user, 2026-12-13): the team list holds you, two friends and three bots at 720 px without scrolling, so the Playtest helper's button becomes a short "This build ›" in the side bar under the version with the card's title as its tooltip, and "P3 joined" / "P3 left" show for their few seconds at the start of the footer line ("P3 joined · Everyone is here. Start when you are ready"); the row menu opens under its ••• button with their right edges in line and items about 31 px tall in SemiBold, plain, as the p9-lobby picture draws it (not P38's coloured starting values); the ••• icon is about 15 px with its outer dots at 3 and 13, and its tooltip reads "Row menu"; the third friend's ally green and the third bot's yellow stay for this match, with F60 left to P11's colour per player; the in-match lines stay as built, including two leave lines (a mid-match leave ends the match with "P2 USA left the match", a leave after the end reads "P3 left · Play again needs every player"); Host game opens with one friend slot and Try again keeps the count, "+ Add a second friend" hides when no start is free, Skirmish keeps the plain "You"; every two-friend text in the task 6 and task 7 lists stays as built, guests see the join and leave cues too, and the no-bot footer keeps the room clock. Seen built and accepted the same day: "This build ›" 12 px SemiBold in the side bar's muted colour under the version, on every page; popup items with 8 px side padding, 2 px under the button; the popup's hover band keeps the launcher's 4 px panel inset.
- **Experimental relay size (user, 2026-12-13):** performance-1x 2 GB like production (`relay/fly.toml`), billed per second and suspended between matches.
- **Agent readings, reversible on the owner's word (2026-12-13):** the G7 digest folds every order handed to the simulation in a completed step, rejected ones too, in `take` order, so it measures inputs apart from state; G7 also compares the final tick, the winner and the last partial window when a match ends, since today the ticks after the last hash tick are never compared (audit B1 on the research branch).
- **Match order (user, 2026-12-18):** skip the three-device rehearsal. The friends' match covers the lobby, Start and play together. Finish G7 and then start P5 while waiting for the match.
- **Defeat and digest plan answers (user, 2026-12-14):** the twenty owner questions of the defeat-and-digest plan (`docs/superpowers/plans/2026-12-13-p9-defeat-and-digest.md`, branch `p9-three-friends`) are answered there, at the recommendation except four. A defeated player cannot ping, as Zero Hour, OpenRA and Recoil cut a whole-map viewer's line to the living team. The fingerprint's rules part is hashed from the simulation sources at export and live in source runs, since exports carry no script source. The web refusal line asks both players to reload. The command digest uses SHA-256 because it is built in and cheaper, not for want of a 64-bit multiply. Reference pass for questions 1, 2, 4, 11 and 15-18 (OpenRA, Recoil, BAR, Zero-K, 0 A.D., Warzone 2100, OpenTTD, Klotho; StarCraft II untraced) in the plan's answers block. A friend who arrives after "Make it a bot" is refused until the host presses Remove bot; a joiner taking the bot's place is a later rider, since it changes the relay (night `p9-rest-night` question, private).
- **A defeated host (user, 2026-12-14):** player experience comes before a match the bots could still finish. While another human still plays, the host's out line asks them to stay and says that leaving ends the match for everyone; once only bots play on, the host may leave freely, with "or leave from the menu (Esc)" like a guest and a leave question that states the consequence without pressure. Lines name consequences, not how the game works ("it runs the bots" is gone). No host migration: the host's game runs the bots and the room, recorded as a limitation in guide 11.
- **Rounds `p9-defeat-tone` and `p9-tobot-pair-look`** (user, 2026-12-14; raw picks: pitch B; whole as built, given as a selector since the step was left unanswered; name B; texts B; no notes): the defeat tone is the teammate ping at pitch 0.8, a third below it. A friend slot made a bot keeps the made bot apart from the enemies' numbering: it takes the next free number (Bot 4) and the enemies keep Bot 1 to 3, in the lobby and the match. The texts name the ally bot: the guest reads "Host made P3's slot an ally bot", on Remove bot "Host opened P3's slot again"; a late friend reads "That game is full or has already started. Ask the host to open a slot, or to host a new one."; the host on a leave reads "P2 left · bot removed"; the count says "online games take up to 3 enemy bots". New lines keep straight apostrophes (plan answer 19). Telling the host about a refused late friend (option C) waits for G8.
- **Defeat message** ([M9 drops](../questions/next-m9-drops.md) Q10): everyone gets the text line "P2 has been defeated" with an existing UI sound, as Zero Hour shows a text line and plays a sound (`VictoryConditions.cpp:198-201` @ `0a05454`); no new announcer line. The loser's result panel says "Your team lost its last base building" under Defeat in team matches and the rider's "You lost your last base building" in a 1v1.
- **Lobby round `p9-lobby`** (raw picks: whole C, slots E, to-bot F, names B, waiting C; the recommendation was D in each step it offered): P38's row menu comes into P9 on every row in place of every X, a ••• square in the action column; an Open friend row's menu holds "Make it a bot" and "Remove this friend's slot", in Skirmish a bot row's menu holds "Move to other team" and "Remove bot" and the Ally/Enemy toggle leaves the bot rows, since the team headings say the side (follow-up question, user, 2026-12-13); in Host game, where bots stay on the enemy team today, a bot row's menu holds "Remove bot" as P38 drew it, and online bots on either team stay with P11 (agent reading of the follow-up, 2026-12-13, reversible); "+ Add a second friend" adds the second friend slot; every row shows its match name first ("P2 · Friend", "P3 · Open"); the waiting line names the missing seat ("Start match unlocks when P3 joins").

## P14 owner questions (user, 2026-12-13)

Answered from the p9-prep-night morning summary (private) and the one page on `p14-desync-reports`:
- **Storage:** a private bunny.net Storage zone in Frankfurt that the relay writes through bunny's native HTTP API (one PUT, no new relay dependency), reports kept 90 days and deleted by the relay itself (neither bunny nor Neon runs expiry rules; storage comparison, private, `report-storage-neon-vs-bunny-2026-12-13.md`), with a short "What a desync report holds" section linked from the card; the owner creates the zone and sets its secret. A Neon bucket was the alternative (needs the AWS SDK in the relay).
- **The card:** the body "The players' games went out of sync… Send a bug report so we can fix it? It holds this match's orders and game state, but no names or addresses.", one summary line ("38 KB · orders and game state of this match · map Ashfall · tick 4120") and a "Show what is sent" button that opens the exact upload; buttons Send bug report and Back to menu. Zero Hour sends a desync flag unasked; Wargrid asks every time.
- **No text log** goes with the report, for privacy (a desktop log names the home folder, the web build cannot read its log); this departs from the reference bug reporter and the 2026-11-14 rider, which send the log's head and tail.
- **Size cap:** twice the gzipped size of a measured 45-minute 3v3 report, rounded up to a power of two; the measurement is reported first.
- **No path on the card:** it says "Saved on this computer"; this answers P2.3a2's rider on whether players see the path at all.
- **Web download:** no automatic download on the web; the card offers a small "Save a copy", and the desktop keeps its silent local file.

## P5 movement lab (user, 2026-12-18)

Keep body-safe straightening on throughout. Compare the rectangle mesh against the finer grid for path shape. Compare node budgets calibrated to the cost of the current 384-cell tick, four times that work and unlimited for order response. Check movement in the local reference projects as well.

## P5 forward budget (user, 2026-12-18)

Use the [system shares](performance.md#p5-forward-budget) as planning guides. Keep existing pass/fail limits, including the P6 cap.

## P6 early measurement (user, 2026-12-18)

After the P5 mesh comparison, the owner prioritised units getting past each other. Start the P6 moving-unit cost check on the offline mesh before P5 closes. If it passes, compare movement with and without avoidance in the lab. Keep the +0.5 ms cap and existing package gates.

## Competitive movement (user, 2026-12-18)

Test routing and moving-unit avoidance together. Continue headless experiments under the existing cost and release gates. Repeated clicks should keep a moving vehicle rolling when the new direction is clear. A short move or split should leave the old group immediately, with no wait to assemble. Use each vehicle's own speed on ordinary moves, slowing for actual traffic. Ctrl-move keeps its explicit group speed.

Friendly traffic must leave stationary shooters and workers in place. A friendly pull-back needs a way through oncoming allies. Enemies can block and cannot be pushed. Test passing room and idle yielding separately from combat and work. A distance cutoff for short hops, reduced radii and lane pacing are hypotheses. Keep the later reverse-move round.

## P5 offline movement (user, 2026-12-18)

Try front-first slot assignment and sharing a checked middle section within one order on the rectangle mesh. Pause a search at the node limit and resume it next tick. Restarting from partial routes cycled on 7 of 200 paths at 64 nodes. A unit may start toward a known bend along a short, body-safe segment. Reaching that temporary point keeps the order pending. Compare offline against current movement. The default and online game stay together until the later rollout.

## P5 owner questions (user, 2026-12-13)

Answered from the p9-prep-night morning summary (private) and the design refresh on `p5-find-their-way`:
- **Mesh width against F94:** the design's mesh at 2 fine cells, with each unit's portal points inset by its own radius; provisional until the check of every shipped map at the candidate widths, and refuted if the F94 replay still rides over the cliff.

## Movement and avoidance (user, 2026-12-21)

**One package, one match, one default change.** P5 + P6 ship as Movement & Avoidance. Build from the P5 mesh trial in typed GDScript. The [one page](../superpowers/specs/2026-12-21-movement-and-avoidance-one-page.md) is approved (user, 2026-12-21). These decisions replace conflicting [November scope](#unit-avoidance-scope), [movement design](#movement-design-p21-rider-user-2026-11-14), [December mesh assumptions](#p5-owner-questions-user-2026-12-13) and earlier trial instructions. See the [acceptance criteria](performance.md#movement-and-avoidance) for what blocks testing and shipping.

### What the player controls

- In offline skirmish and the movement lab, F8 switches between **Current** and **New Movement + Avoidance**. Announce the active mode on screen. Keep the fog controls separate. Keep the HUD destination mark at the group click. Use the same movement rules for commands, pursuit, gathering, construction approaches, factory exits and rally orders.
- Current stays the default. Keep online play, existing tests and trace pins on the old rules through the trial. After the owner's ten-minute match sign-off and the shipping checks, change the default once for everyone and update traces once.
- Keep the 30 Hz clock, wheeled turns, acceleration and braking. A move should show a turn or roll within one to three ticks. Repeated clicks keep a moving vehicle rolling. A split detaches on the order tick. Stop takes effect immediately. Preserve Ctrl group speed and individual speed on ordinary moves. Keep the reachable-ground rule for blocked clicks.
- Move the P32 placement rule to [Order controls](../packages.md#later). A destination inside a proposed footprint does not reserve the ground against construction. Own units standing on the spot walk clear.

### Space on the map

Keep `CombatDefinitions.radius` unchanged for combat and other gameplay queries. Use a separate `move_radius` for traffic. The values below follow the drawn hulls, in map cells.

| Ground unit | Movement radius |
|---|---:|
| Infantry including the FRC Laborer | 0.22 |
| Light vehicle | 0.42 |
| Construction or supply vehicle | 0.45 |
| Standard tank | 0.48 |
| USA or FRC heavy tank | 0.50 |
| China heavy tank | 0.68 |

Cap future movement radii at 0.70. Vehicle routes clear terrain by `max(move_radius + 0.12, 0.60)`. **Infantry exception** (user, 2026-12-21). Apply only the 0.12 margin to infantry, giving 0.34 clearance. A one-cell gap admits infantry and excludes vehicles. Test actual swept movement as well as planned segments. Keep standard destination slots one cell apart, assigned front first. Only orders containing a movement radius above 0.50 widen spacing, to twice the largest movement radius plus 0.08.

### Passing and stopping

- Friendly and allied vehicles steer right, match a leader's pace and make room sideways. On open ground tanks should visibly drive clear of a friend (user, 2026-12-23). In the trial, tracked and wheeled vehicles feed the correction into their normal turn and speed limits. Offset followers can steer inside the existing lookahead margin. Start soft separation at the sum of movement radii. Weight by radius squared, correct about a quarter of penetration per tick with six times the lateral bias and redirect backward push sideways. Vehicles can brake or briefly wait to avoid driving through a friend on open ground (user, 2026-12-23). Stagger lookahead at 10 Hz by `(tick + id) % 3`. Leader pacing has a 45% cruise-speed floor. Braking for an imminent crossing can reduce the step further. At a shared bend, contact with a peer at or beyond the portal can advance the waypoint only if the next leg is safe.
- **Enemies block everyone** (user, 2026-12-21). This overrides the [November exceptions](#unit-avoidance-behaviour) for opposing infantry and active supply runners. A supply runner takes an open detour and resumes automatically when a blockade lifts.
- Infantry pass through friendly and allied infantry. Allow gentle unstacking when idle closer than half a movement radius. Friendly infantry part sideways for vehicles. Vehicles never brake for friendly infantry. During supply runs China collectors and gathering FRC builders can pass through friendly and allied traffic. Allow contact with an explicit boarding or Sapper target without passing through an enemy.
- Idle allies step aside one cell perpendicular to passing traffic, retain their order and control group and stay at the new spot. Settling groupmates do not trigger this. A stationary shooter or builder at work holds position. Having a combat target while moving does not anchor a vehicle. Enemies never yield or get pushed. Take a short detour around an open flank. Resolve static clearance last and preserve enemy blocking after correction.
- Vehicles in a group park at least the sum of their movement radii apart in open ground. Allow compression in tight spaces (user, 2026-12-23). Vehicles keep following a moving leader into the last cell. Stop short if a stationary ally occupies the assigned spot. In a single lane, or for infantry, keep the earlier rule on the final leg within `max(2.5 cells, 1.4 × group radius)` of the assigned slot. Settle at contact with a settled member of the same order or after 0.4 seconds below 25% speed behind settled groupmates. Leave the group quiet. No trading or reactivation to fill a slot.
- Count progress toward the goal. Turning in place does not count as a traffic jam. Under 0.75 cell of net progress in 75 ticks due only to friends allows 1.2 seconds of lateral squeeze at 35% friendly radius. In a single-lane alley still jammed at 135 ticks, allow friendly passage until clear. Enemy contact rules out that escape. Neither fallback bypasses terrain.

### Routing and simulation

Use one static rectangle mesh for terrain, buildings and supply piles. Preserve infantry-width openings in the mesh. Check reachability and filter portals by the mover’s required terrain clearance before choosing a corridor. A unit already on forbidden ground may path out, never farther in. Stopped units stay out of it. Rebuild dirty 32 × 32 fine-cell tiles and affected border links on a static change. Check local results against a full rebuild. Share one atomic corridor search per start and goal rectangle pair among units with compatible clearance on that order. Never send a vehicle through an infantry-only opening. Straighten each personal route through safe portals on the order tick. Do not start a blind leg or retain a paused search heap in snapshots. Measure the actual number of pairs and burst cost.

Keep hot movement fields on the simulation in `PackedFloat64Array` and `PackedInt32Array` columns. Read immutable tick-start positions, enumerate neighbours in ascending entity ID order using a linked list per 2 × 2 cell bin and apply results together. Follow the [determinism rules](determinism-rules.md), including multiplication for squares. Carry the offline selection as a string on `SimPump.Job`, defaulting to `old`. Handle F8 separately from `fog_key` and leave online input untouched. Read movement radii from the frozen unit definitions. Preserve the existing pump access and simulation static checks.

Retire the weighted-search and node-budget comparisons, stuck recorder, stuck-only and choke-only sweeps, three-state switch and separate default changes. Keep the private rigid-body, slot exchange, corridor allocation and native experiments archived. Carry no code over from those trials. No new faction mechanics, crushers, future unit layers or formation commands in this package.
