# P27 Shots you can see fly: one page

Package row: [packages](../../packages.md#day-lane) P27. Settled, not asked again: shells bend toward a moving target by up to 100 units/s, missiles follow their target and the Heavy Tank's laser shoots them down in flight, one package for both, minimum range and artillery stay in ground batch A1 (user, 2026-12-01); the one page answers below ([design answers](../../reference/design-answers-2026-11-08.md#p27-answers-user-2026-12-01)). Evidence: the private Zero Hour weapons study of 2026-12-01 (`research/zh-weapons-2026-12-01.md`), which cites every value here to Zero Hour INI lines and GeneralsGameCode `0f43d371d`.

## What the player will notice

Tank cannons and rockets stop landing the instant they fire. A tank shell crosses a full range in about half a second and a rocket in about one second, both visibly in the air. A shell bends after its target, so no vehicle outruns it; infantry that keeps walking can step out of a shell's blast. Rockets curve after their target and almost never miss a vehicle, unless a Heavy Tank's laser picks them off on the way: one rocket per second, the nearest first, a visible kill in the air instead of today's cut at fire time. Damage, the victim's reaction, the "under attack" alert, kill credit and FRC salvage crates all wait for the hit. Several shooters keep firing at a target that is already doomed, so extra rockets and shells fly at it and burst where it stood.

Rockets carry the package; shells change little. Today's shell streak already flies for 6 ticks; a cannon shot across 6 cells now takes about 13, so in a tank duel the hit flash, the boom and the health drop arrive about 0.2 s later. Rockets go from instant hits to about 0.85 s flights with a whoosh first and the boom on arrival.

Rifles, machine guns, rotary guns, the Scout Car and Tunnel Hub guns and the Sapper stay instant.

## Observations that would refute it

- The shots are not seen: a rocket volley at the default (farthest) zoom still reads as instant hits, or the flight is seen but not the laser kill.
- Rocket fire still seems too high, or higher: with longer flights more rockets are in the air at once, so a China horde may look heavier (the P15 match 4 complaint that started the package).
- Rocket infantry feels weaker than before against tanks without the laser in play (every rocket should still arrive; the only loss is the flight time).
- A group of rocket troopers wastes most of its volley on dead targets, so infantry-heavy armies lose to the same tanks they beat today (P15 match 4, the bot's rocket swarm, is the comparison).
- The Heavy Tank's laser stops a whole rocket squad instead of one rocket per second, or never fires.
- Tanks still kill walking infantry with every shell, or almost never.

Data that exists already: Zero Hour has no overkill guard and tank shells there also overkill, so wasted volleys are the reference, not a bug (study §0.7).

First evidence, headless, before the match: a scripted fight of 5 Anti-Tank Troopers against 3 Battle Tanks, with and without a Heavy Tank beside them, on `main` and on the branch: the winner and survivors, rockets lasered per second, and the share of rockets that burst on a dead target. Ten minutes of play cannot judge those.

## First playable slice

1. **Projectiles as simulation state** (test-first): a shot of a travelling weapon creates a projectile with id, owner, weapon, launcher id, target id, position, end point and ticks left; it is in the snapshot and the state hash; projectiles step in id order and their impacts join the tick's collected damage (today's collect-then-apply). A new `impact` event (point, victims, whether a target was there) is separate from `shot`, which keeps only the launch.
2. **Shells** (`cannon` 16 cells/s, on the Heavy Tank 12; `light_tank_gun(_plus)` 16, `twin_gun` 12, `pickup_cannon` 12, `scrap_gun` tiers 12 / 16 / 20): a straight 2D line, flight `ceil(length / speed per tick) + 1` ticks; each tick the end point moves toward the target's centre by up to 4 cells/s. Shots scattered against infantry (shells, `rocket` and `battery`; Zero Hour `Weapon.cpp:1152-1155`) fly to the scattered point and neither bend nor home. At the end the blast hits whatever is in it ([answer](../../reference/design-answers-2026-11-08.md#p27-answers-user-2026-12-01) Q2), with each row's radii (0.2 cell, `pickup_cannon` 1.0; against infantry 0.52, `pickup_cannon` 1.85).
3. **Missiles** (`rocket`, `pickup_rocket`, `battery`): launch at 6 cells/s, accelerate 27 cells/s² to 9 cells/s and fly straight at the target's current centre each tick (Missile Battery 2 to 16 cells/s, 18 cells/s²); a hit when within one tick's travel; fuel as below.
4. **Lost target**: a shot whose target died or was removed flies to the last known point and bursts there.
5. **Hit triggers at impact**: retaliation, the base alert, kill credit and the salvage drop move from fire to impact; a dead launcher's hits give no credit and drop no crate.
6. **Laser** interception in flight (numbers under Decided for you); the P15 fire-time cut is removed (`battery` is already flagged as a missile).
7. **Presentation**: shells and rockets drawn interpolated between ticks like units (at 16 cells/s a shell moves about 12 px per tick at the default zoom; drawn per tick it strobes); today's rocket look kept, the shell streak a slightly longer, brighter tracer core with its dark edge, readable at the default (farthest) zoom; the 6-tick streak cap (`DASH_TICKS`) goes. Launch sound on `shot`; the impact sound, hit flash, base-hit record and Space jump move to `impact` (today `sound_director.gd` plays the impact on `shot`). A lasered rocket shows the beam and the intercept cue at the kill point with no hit flash or impact sound; a burst with no target shows a ground burst, also while a death fade plays. One batch of offscreen screenshots of a mid-flight volley at the default zoom, reviewed before the owner's match.
8. **Re-pins** of every combat trace and golden series that moves, with values read from the runs.

**Owner match (ten minutes, offline, Dry Wells):** USA against a China bot. Watch tank duels and Battle Tanks against walking infantry; park a Heavy Tank beside a Battle Tank and let the bot's Anti-Tank Troopers attack them. A `p27-flying-shots` focus card asks whether shots read as flying, whether you could tell the rockets the laser stopped from those that hit, and whether rocket fire still seems too high.

## Out

Shells stopped by buildings on the way (A1, with line of sight); minimum range, artillery lobs and secondary radius (A1); delayed damage for the Scout Car and Tunnel Hub guns (stay instant, a recorded departure); a laser zap against infantry (P15 decision); turret aiming (A1); Bezier heights, missile no-turn leg, thrust physics and model bone launch points.

## Decided for you

Reversible on the owner's word.

- **Laser (study Q6):** Zero Hour's `PointDefenseLaserUpdate` values: rescan every 15 ticks within 4.8 cells, fire when a missile is within 2.5 cells centre to centre (65 − 2.5 units; replaces P15's 2.6-cell distance from the shot line, `point_defence.range` in `usa.gd`), 30 ticks between shots, nearest missile first, then lowest id, no velocity prediction (it is a no-op in Zero Hour). Zero Hour's random 0-3 frame rescan after a lost target becomes a fixed 2 ticks, so the laser draws no random numbers. A lasered missile is removed with no warhead damage; missiles get no health (a rule, not damage).
- **Per-kind values where kinds share a row:** Zero Hour sets shell speed and missile fuel per weapon object, so the kind may override its row: the Heavy Tank's `cannon` shell flies at 12 cells/s (`PaladinTankGun` 300), the Rocket Trooper's `rocket` has 90 ticks of fuel (Missile Defender, 3000 ms).
- **Fuel (Q4):** kept, from each Zero Hour missile: `rocket` 38 ticks (Tank Hunter and Tunnel Defender, 1250 ms; Rocket Trooper 90 as above), `pickup_rocket` 30 (1000 ms), `battery` 300 (10000 ms). Out of fuel, the missile bursts where it is. It matters only against a target fleeing fast.
- **Determinism (Q10):** projectiles live in the simulation only, never Godot physics; positions are `[x, y]` float pairs under the [determinism rules](../../reference/determinism-rules.md); no new random draws except the existing infantry scatter at fire time; impacts resolve in projectile-id order inside the tick's collect-then-apply step; flight length is an integer tick count; a point-blank shell gets a one-segment path (Zero Hour's short-path bug, study §15.7).
- **Performance (Q11):** the package gate's benchmark row and rendered rerun cover in-flight objects on the `contact` and `hordes300` layouts; no cap on projectiles unless a measured row exceeds its budget.
- **Re-pin scope (Q12):** every combat trace and golden series re-pins once in P27; A1 re-pins again for turret aiming and minimum range (accepted by the package row's split).
- **Damage bonuses** are captured at fire time, as in Zero Hour; today only the horde and gattling rate bonuses exist, so nothing moves.
