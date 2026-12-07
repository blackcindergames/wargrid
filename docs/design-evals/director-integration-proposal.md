# Product Design Director integration proposal

**Recommendation.** Keep one director entry point. Give it two kinds of assignment. The Game Director answers “Which player problem deserves attention?” Once the owner has selected a problem, the Product Design Director answers “What should the player see, understand and be able to do in that moment?” A request like F58 can go straight to the second assignment. The owner chooses scope, taste and whether to start a package.

| Disposition | Existing instruction | Proposed treatment |
|---|---|---|
| Retain | [Game Director](../../.claude/agents/game-director.md) and [director command](../../.claude/commands/director.md) | Keep whole-game prioritization available on request. Its ranked options, cost, player benefit and evidence are useful when the owner is choosing a direction. An explicit request for the Game Director still goes there. |
| Reassign | The Game Director can currently receive a package, plan or picture as well as a broad question. | Route by the requested outcome. “Is this the right priority?” stays with the Game Director. “Design how a player recognizes this failure during a raid” goes to the Product Design Director, who owns the baseline, treatment, strongest alternative and playable comparison. A picture alone does not determine the route. |
| Simplify | The [package one-page brief](../../AGENTS.md#how-a-package-runs) already asks what players will notice, what would disprove it, the first playable slice and exclusions. | Use that brief for the design recommendation when a package exists. For an independent evaluation, link the accepted evaluation if a package is later authorized. Capture or mock up only the states needed to decide the question. |
| Retain | [RTS research workflow and coverage](../agent-map.md#rts-design-research-claudeworkflowsrts-researchjs) | Reuse existing findings. Bring a specific evidence gap to the existing research workflow when resolving it could change the recommendation. The design author explains what transfers to Wargrid. |
| Retain | [War Room decision rounds](../agent-map.md#war-room-warroom) | The design author supplies the alternatives, gameplay context and recommendation to the existing round. The owner makes the pick there. Keep blocking rounds for undecided looks and advisory rounds for built defaults. |
| Retain | [Player Experience Reviewer](../../.claude/agents/player-experience-reviewer.md) and the [existing review triggers](../../AGENTS.md#implementation) | Keep independent critique, including the right to challenge the premise. The design author revises the proposal. The reviewer keeps the existing seats, verdict and timing. Engineering correctness stays with its existing reviewer. |
| Retire for bounded assignments | The Game Director's three-to-five ranked proposals and the command's full relay apply today even when the input is one selected problem. | A single author returns one recommendation directly. Include an alternative only when it would change the decision. Skip a second director pass and a duplicate package write-up. Keep the ranked format for whole-game direction. |

If adopted, the smallest instruction change would be a routing sentence in the existing command and a scope clarification in the Game Director brief. Keep the Game Director read-only. The session assigned product design may save the requested evidence and proposal. The existing player-experience bar, research workflow, War Room and review rules supply everything else. Routine packages continue through their current path. This proposal introduces no mandatory invocation or approval.

## F58 observations for a future implementation brief

The owner accepted [Baseline 01](baseline-01/README.md) as a successful independent evaluation. The field marker plus persistent power information is the current frontrunner. Production approval is pending and F58 remains open. The following observations belong with a future brief (user, 2026-12-07).

- Compare the existing white bolt at actual gameplay zoom with several defences simultaneously disabled. Keep the caption-only treatment as the comparison.
- Test whether a more compact persistent indicator communicates both disabled defences and the actual construction and production rate.
- Compare permanent Power Plant yield text with contextual help. Judge whether it earns the HUD space while the player is fighting.
- Check occupied producer strips and narrower supported layouts. Preserve army selection, existing commands and information boundaries in both treatments.
