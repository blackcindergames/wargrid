# Movement & Avoidance · P5 + P6

**Approved (user, 2026-12-21).** One offline comparison, one ten-minute match and one release. P5 never ships alone.

## What should feel different

Send a mixed column through a busy pass on Ashfall. The front turns or rolls within a tenth of a second. Following vehicles take the bend, slow behind friends and spread back out past the exit. Click again and they keep rolling. Pull one Scout back and the column continues. Stop the Scout and it stops immediately.

In open ground, friendly vehicles steer right around each other. In a crowd they compress. After 2.5 seconds stuck behind friends they squeeze sideways. At 4.5 seconds in a single-lane alley they can pass through friends. Idle allies step aside without losing orders. Busy builders and stationary shooters hold their ground. Infantry part for vehicles and fit through a one-cell opening. **Enemies block everyone**, including infantry and supply runners. Only friendly traffic gets the pass-through exceptions. No push carries a unit through a wall or over a cliff.

Near the destination, the group can settle against teammates already there. Within two seconds of the tail reaching the group, it should be still. Idle tanks yield to passing traffic, never to groupmates looking for a parking spot.

## First playable slice

Start from the P5 mesh on `p5-find-their-way` at `0975948b`, brought up to date with main before building. Use typed GDScript, separate traffic and combat radii, update only changed terrain tiles and share routes through common openings. The [movement decisions](../../reference/design-answers-2026-11-08.md#movement-and-avoidance-user-2026-12-21) cover steering, arrival and recovery.

In the offline lab and skirmish, F8 switches **Current** ↔ **New Movement + Avoidance**. Show the selected mode. On the next tick, keep positions, selections and orders, then recompute active routes under that mode. Keep Current as default and leave online play unchanged. Cover player orders, pursuit, gathering, construction, factory exits and rallies. Run six lab drills covering head-on passing, crossing, a crowded bend, a split and Stop, a defended gap and a packed arrival. Record the longest wait per unit and how often the fallback fires. In the arrival drill, click again and check whether the group gets closer.

In the defended gap, put an enemy rifleman on a supply route. With a side route open, the truck or Laborer should detour and keep delivering. Close the side route and withdraw the rifleman. Deliveries should resume without a new order. Repeat with a friendly rifleman who should let the runner through.

Offer the skirmish once the [pre-match checks](../../reference/performance.md#movement-and-avoidance) pass. Run native and Firefox diagnostics on the Deck alongside the match on the development machine. Watch the first bend, pull one vehicle back under fire and send reinforcements through the same gap. Compare both modes at normal speed and play zoom.

**What would disprove it.** Friends routinely drive through each other in open ground, a valid move jams permanently behind friends, a split stalls the column, a supply run needs restarting, enemies lose their block, a Bulldozer clips the cliff or a parked group keeps shuffling. Fix what the match reveals before changing the default or updating traces.

**Outside this package.** No new roster, crusher rules, formation controls, building-placement walk-off, native port or menu of solver experiments.

**Shipping checks.** Require the owner’s match sign-off, deterministic movement and the [3v3 performance limits](../../reference/performance.md#movement-and-avoidance). Keep the live horde battle. Check that all 300 settle before tick 3,000 in a separate attack without defenders and in both 300-unit round trips.
