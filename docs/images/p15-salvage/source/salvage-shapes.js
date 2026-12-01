// P15 salvage round (warroom/rounds/p15-salvage): crate candidates and the FRC salvagers, in the export's shape format
// (docs/reference/map-art-shapes.md, "How to read shapes-picked.json"): x, y in cells, z in height units, slots 0-7.
// Each crate option carries its own eight slot colours, so a look is changed here, not in the page.
(function (root) {
  const B = (x, y, z, sx, sy, sz, slot) => ({ type: 'box', offset: [x, y, z], size: [sx, sy, sz], slot });
  const C = (x, y, z, d, sz, slot) => ({ type: 'cylinder', offset: [x, y, z], size: [d, d, sz], slot });
  const fixed = (name, prims) => ({ name, angle: 'fixed', pivot: [0, 0], prims });
  const crate = (id, name, parts) => ({ id, name, layer: 'ground', footprint: [1, 1], has_turret: false, parts });
  const SIDE = '#1c2e39', SIDE_DARK = '#0e1b23'; // shapes-picked.json palette.side, side_dark

  // Slots: 0 roof, 1 roof_dark, 2 side, 3 side_dark, 4 machine, 5 smoke, 6 owner_flat, 7 skin.
  const CRATES = {
    // P2.5's pick (user, 2026-11-13): small crate beside a drum on an oblong mat; grey crate, dark drum, cream mat (accepted).
    a: { ring: true, slots: ['#ffffff', '#ffffff', SIDE, SIDE_DARK, '#8098a5', '#2a2c2e', '#ffffff', '#d8c8ae'] },
    // FRC rule (art direction §6): unequal boxes pushed together off-centre, one upright drum, a tyre, on A's cream mat;
    // the tallest box is cargo white so the heap is findable without its ring and never reads as a grey wreck.
    b: { ring: true, slots: ['#b4c0c7', '#ffffff', SIDE, SIDE_DARK, '#8098a5', '#2a2c2e', '#ffffff', '#d8c8ae'],
      shape: crate('salvage_heap', 'Salvage heap', [
        fixed('mat', [B(0.04, 0, 0, 0.84, 0.74, 0.06, 7)]),
        fixed('heap', [
          B(-0.14, 0.06, 0.06, 0.34, 0.32, 1.3, 4),
          B(0.13, -0.08, 0.06, 0.2, 0.24, 1.84, 1),
          B(-0.2, -0.24, 0.06, 0.2, 0.18, 0.9, 0),
          C(0.16, 0.21, 0.06, 0.24, 0.3, 5),
          C(0.36, -0.06, 0.06, 0.16, 1.5, 5),
        ]),
        fixed('top', [B(-0.18, 0.08, 1.36, 0.16, 0.14, 0.4, 0), C(0.16, 0.21, 0.36, 0.09, 0.04, 4)]),
      ]) },
    // The owner's mock-up direction in Wargrid's look: a khaki tarp on four posts, set back, over olive and tan boxes; one
    // of each, a plate and tyres outside the posts on the camera side, so the mock-up's colours show. No emblem.
    c: { ring: true, slots: ['#c8a06a', '#6b7552', SIDE, SIDE_DARK, '#9aa3a8', '#2a2c2e', '#d9b07a', '#d8c8ae'],
      shape: crate('salvage_stall', 'Tarp stall', [
        fixed('under', [
          B(-0.41, -0.41, 0, 0.05, 0.05, 2.6, 3), B(0.21, -0.41, 0, 0.05, 0.05, 2.6, 3), B(-0.41, 0.21, 0, 0.05, 0.05, 2.6, 3), B(0.21, 0.21, 0, 0.05, 0.05, 2.6, 3),
          B(-0.24, -0.22, 0, 0.26, 0.26, 2.2, 1),
          B(0.03, 0.03, 0, 0.26, 0.26, 2.0, 0),
        ]),
        fixed('tarp', [B(-0.1, -0.1, 2.6, 0.62, 0.62, 0.12, 6)]),
        fixed('front', [B(0.36, -0.12, 0, 0.04, 0.28, 1.2, 4), B(0.46, 0.18, 0, 0.2, 0.2, 1.2, 1), B(-0.24, 0.42, 0, 0.2, 0.18, 1.0, 0), C(0.0, 0.38, 0, 0.22, 0.22, 5), C(0.24, 0.38, 0, 0.22, 0.22, 5)]),
      ]) },
  };

  // The game's Scrap Tank (shapes.gd tank_frc_heavy and _scrap_turret at this branch).
  const hull = (prims) => ({ name: 'body', angle: 'heading', pivot: [0, 0], prims });
  const turret = (prims) => ({ name: 'turret', angle: 'turret', pivot: [-0.16, -0.06], prims });
  const tracks = [B(0, -0.22, 0, 0.8, 0.1, 1.4, 2), B(0, 0.22, 0, 0.8, 0.1, 1.4, 2)];
  const twin = (x, gap, z, len, w) => [B(x, -gap, z, len, w, 0.3, 4), B(x, gap, z, len, w, 0.3, 4)];
  const TURRETS = [
    [B(0, 0, 1.9, 0.36, 0.34, 1.0, 0), B(0.38, 0, 2.2, 0.4, 0.09, 0.4, 4)],
    [B(0, 0, 1.9, 0.42, 0.38, 1.1, 0), B(-0.06, 0.26, 1.9, 0.24, 0.14, 0.8, 0), B(0.46, 0, 2.25, 0.5, 0.1, 0.42, 4)],
    [B(0, 0, 1.9, 0.46, 0.42, 1.2, 0), B(-0.06, 0.28, 1.9, 0.24, 0.14, 0.9, 0), B(-0.1, -0.27, 1.9, 0.18, 0.12, 0.6, 0), ...twin(0.5, 0.09, 2.3, 0.54, 0.09)],
  ];
  const scrapTank = (tier) => ({ id: 'frc_heavy_tank', name: 'Scrap Tank', faction: 'frc', class: 'vehicle', layer: 'ground', has_turret: true,
    parts: [hull([B(0, 0, 0, 0.84, 0.34, 1.9, 1), ...tracks]), turret(TURRETS[tier])] });

  root.SALVAGE = { CRATES, scrapTank };
})(typeof window !== 'undefined' ? window : globalThis);
