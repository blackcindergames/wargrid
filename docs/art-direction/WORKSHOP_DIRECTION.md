# Workshop art direction (proposed)

All lines here are **proposed**: they come from the 2026-12-05 visual polish workshop and enter beside the [art bible](ART_DIRECTION.md); each line is promoted into the bible when a package passes (user, 2026-12-05, [design answers](../reference/design-answers-2026-11-08.md#visual-polish-workshop-user-2026-12-05)). Where a line conflicts with the bible or a later user decision, the bible or the decision wins; for example the workshop's turquoise marks were decided in the `mark-colours` round, which kept white for move, attack and rally marks (user, 2026-12-06). Wargrid's names are used: the workshop's "Overlord" is the Twin-Gun (`china_heavy_tank`).

Wargrid should feel like a deliberate minimalist RTS, not a debugging prototype and not a conventional detailed low-poly military game.

- **Geometric, not flat:** volume, material separation, contact with ground, silhouette and proportions before decorative geometry. Matte surfaces, selective technical details, strong team readability.
- **Competitive readability:** persistent UI must support units, not dominate them. Test at gameplay scale and with large armies; keep line thickness and symbol size readable at zoom extremes.
- **Quiet persistence, expressive transitions:** no constant pulsing or glow for ordinary states. Short contextual motion and synthesized feedback acknowledge actual state changes or commands.
- **Functional futurism:** cyan and turquoise technical accents, coherent symbols, restrained transitions; avoid decorative sci-fi frames, busy textures, fake telemetry and gratuitous effects.
- **Performance-conscious:** inexpensive geometry, batched rendering, cached terrain, simple materials and bounded transient effects; native and browser compatible; no invented budgets, use the repository's baselines.
- **Accessible:** distinguish states by shape or pattern or text as well as colour, adequate contrast, HUD scaling, reduced motion, controller and keyboard support wherever relevant; keep existing control semantics.

## Factions (direction, not a roster-wide redesign)

- **USA:** precision engineering; lower, clean silhouettes, disciplined proportions.
- **China:** industrial heavy machinery; thick hull, prominent tracks, substantial turret, stacked armour, visible weapon mass.
- **FRC:** scrap and salvage; exposed structural components, unusual silhouettes.

Keep the common geometric style. The Twin-Gun is the pilot (P37) before anything generalises. Keep owner colours with generous visible coloured armour surfaces.

## Non-goals

No balance changes, new commands, collision or occupied-tile changes, whole-HUD rewrite, health bar redesign, expensive renderer upgrades, new map browser, or rebuilding the whole asset roster. Existing working behaviour wins over speculative mock-up details.
