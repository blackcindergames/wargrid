// P15 Sapper round (warroom/rounds/p15-sapper): FRC infantry as the game draws them (shapes.gd at this branch) and the
// Sapper candidates, in the export's shape format (docs/reference/map-art-shapes.md): x, y in cells (+x is the unit's front),
// z in height units (3.5 px at zoom 1), slots 0-7. Only the game's eight slots, so any option builds without a new colour.
(function (root) {
  const B = (x, y, z, sx, sy, sz, slot) => ({ type: 'box', offset: [x, y, z], size: [sx, sy, sz], slot });
  const C = (x, y, z, d, sz, slot) => ({ type: 'cylinder', offset: [x, y, z], size: [d, d, sz], slot });
  const unit = (id, name, prims) => ({ id, name, class: 'infantry', layer: 'ground', has_turret: false, parts: [{ name: 'body', angle: 'heading', pivot: [0, 0], prims }] });
  // Slots: 0 roof, 1 roof_dark, 2 side, 3 side_dark, 4 machine, 5 smoke, 6 owner_flat, 7 skin.
  const soldier = () => [C(0, 0, 0, 0.13, 1.8, 3), C(0, 0, 1.8, 0.16, 1.4, 6), C(0, 0, 3.2, 0.11, 1.3, 7)];

  const INSURGENT = unit('frc_rifle_infantry', 'Insurgent', [...soldier(), B(0.12, 0.1, 2.2, 0.22, 0.04, 0.4, 4)]);
  const ROCKET = unit('frc_rocket_infantry', 'Rocket Fighter', [...soldier(), B(0, 0.11, 2.4, 0.3, 0.07, 0.7, 4)]);
  const LABORER = unit('frc_builder', 'Laborer', [...soldier(), B(-0.1, 0, 2.45, 0.06, 0.09, 0.45, 1), B(-0.1, 0, 2.9, 0.05, 0.11, 0.3, 7)]);

  // The robot of the owner's sketch (A2): dark legs and chassis, owner collar, cream core on the chest, grey box head with a cream visor band.
  const robot = (shoulders) => [
    B(0, 0, 0, 0.08, 0.14, 1.5, 3),
    B(0, 0, 1.5, 0.16, 0.18, 1.3, 2),
    B(0, -0.135, 1.5, 0.07, 0.05, 0.95, 4), B(0, 0.135, 1.5, 0.07, 0.05, 0.95, 4),
    B(0, 0, 2.8, 0.18, 0.18, 0.35, 6),
    ...(shoulders ? [B(0, -0.135, 2.45, 0.18, 0.09, 0.7, 6), B(0, 0.135, 2.45, 0.18, 0.09, 0.7, 6)] : []),
    B(0.1, 0, 1.75, 0.04, 0.12, 0.8, 7),
    B(0, 0, 3.15, 0.13, 0.14, 0.25, 4), B(0, 0, 3.4, 0.13, 0.14, 0.22, 7), B(0, 0, 3.62, 0.13, 0.14, 0.28, 4),
  ];
  // The sketch's A4 additions: a pack on the back and a thin antenna.
  const a4 = [B(-0.13, 0, 1.6, 0.1, 0.16, 0.9, 5), B(-0.13, -0.06, 2.5, 0.03, 0.03, 1.9, 4)];

  // Each option: shape, the chest core prim (for its glow) or null, and its A4 variant when it has one.
  // D has no satchel: one on the back pulls its owner colour under the infantry floor (30 %).
  const OPTIONS = {
    a: { shape: unit('frc_suicide_infantry', 'Sapper', [...soldier(), B(-0.14, 0, 1.7, 0.2, 0.3, 0.7, 1), B(0.12, 0.08, 2.3, 0.12, 0.12, 0.25, 4)]), core: null },
    b: { shape: unit('sapper_b', 'Sapper', robot(false)), a4: unit('sapper_b4', 'Sapper', [...robot(false), ...a4]) },
    c: { shape: unit('sapper_c', 'Sapper', robot(true)), a4: unit('sapper_c4', 'Sapper', [...robot(true), ...a4]) },
    d: { shape: unit('sapper_d', 'Sapper', [...soldier(), B(0.1, 0, 2.1, 0.05, 0.12, 0.8, 7)]) },
  };
  for (const o of Object.values(OPTIONS)) if (o.core === undefined) o.core = o.shape.parts[0].prims.find((q) => q.slot === 7 && q.offset[0] > 0.05 && q.offset[2] < 3);

  root.SAPPER = { INSURGENT, ROCKET, LABORER, OPTIONS };
})(typeof window !== 'undefined' ? window : globalThis);
