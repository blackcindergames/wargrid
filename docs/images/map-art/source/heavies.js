// P15 heavy tank candidates in the export's shape format (map-art-shapes.md, "How to read shapes-picked.json").
// x forward, y sideways in cells, z in height units; slots 0 roof, 1 roof_dark, 2 side, 4 machine.
// A prim that sits on another goes in a later part: parts paint in order, prims inside a part by ground position.
(function (root) {
  const B = (x, y, z, sx, sy, sz, slot) => ({ type: 'box', offset: [x, y, z], size: [sx, sy, sz], slot });
  const C = (x, y, z, d, sz, slot) => ({ type: 'cylinder', offset: [x, y, z], size: [d, d, sz], slot });
  const hull = (name, prims) => ({ name, angle: 'heading', pivot: [0, 0], prims });
  const turret = (name, pivot, prims) => ({ name, angle: 'turret', pivot, prims });
  const tank = (id, name, faction, parts) => ({ id, name, faction, class: 'vehicle', role: id, layer: 'ground', has_turret: true, parts });
  const tracks = (len, y, h, w) => [B(0, -y, 0, len, w, h, 2), B(0, y, 0, len, w, h, 2)];
  const twin = (x, gap, z, len, w) => [B(x, -gap, z, len, w, 0.3, 4), B(x, gap, z, len, w, 0.3, 4)];

  const china = {
    A: tank('china_heavy_A', 'Stepped citadel', 'china', [
      hull('body', [B(0, 0, 0, 1.24, 0.58, 1.6, 1), ...tracks(1.2, 0.37, 1.3, 0.16)]),
      hull('deck', [B(0, 0, 1.6, 0.92, 0.46, 0.6, 1)]),
      turret('turret', [-0.04, 0], [B(0, 0, 2.2, 0.56, 0.48, 0.7, 0), B(0, 0, 2.9, 0.32, 0.3, 0.45, 0), ...twin(0.62, 0.12, 2.45, 0.68, 0.09)]),
    ]),
    B: tank('china_heavy_B', 'Gun deck', 'china', [
      hull('body', [B(0, 0, 0, 1.3, 0.6, 1.4, 1), ...tracks(1.26, 0.38, 1.2, 0.16)]),
      turret('turret', [-0.34, 0], [B(0, 0, 1.4, 0.5, 0.58, 0.8, 0), ...twin(0.68, 0.14, 1.75, 0.86, 0.09)]),
    ]),
    C: tank('china_heavy_C', 'Drum turret', 'china', [
      hull('body', [B(0, 0, 0, 1.2, 0.58, 1.7, 1), ...tracks(1.16, 0.37, 1.4, 0.16)]),
      turret('turret', [-0.06, 0], [C(0, 0, 1.7, 0.64, 0.95, 0), C(0, 0, 2.65, 0.3, 0.45, 0), ...twin(0.62, 0.11, 2.0, 0.62, 0.09)]),
    ]),
  };

  const usaBody = () => hull('body', [B(0, 0, 0, 0.9, 0.26, 1.2, 1), ...tracks(0.9, 0.165, 1.2, 0.07)]);
  const usa = {
    A: tank('usa_heavy_A', 'Wide turret, low', 'usa', [
      usaBody(),
      turret('turret', [-0.04, 0], [B(0, 0, 1.2, 0.66, 0.46, 1.0, 0), B(0, 0, 2.2, 0.36, 0.3, 0.4, 0), B(0.49, 0, 1.55, 0.32, 0.11, 0.4, 4), B(0.69, 0, 1.5, 0.08, 0.18, 0.5, 4)]),
    ]),
    // The Battle Tank's deck under the wide turret: as tall as the line tanks, as the Paladin is as tall as the Crusader.
    B: tank('usa_heavy_B', 'Wide turret on the deck', 'usa', [
      usaBody(),
      hull('deck', [B(-0.175, 0, 1.2, 0.55, 0.24, 0.8, 1)]),
      turret('turret', [-0.04, 0], [B(0, 0, 2.0, 0.66, 0.46, 0.7, 0), B(0, 0, 2.7, 0.36, 0.3, 0.35, 0), B(0.49, 0, 2.25, 0.32, 0.11, 0.4, 4), B(0.69, 0, 2.2, 0.08, 0.18, 0.5, 4)]),
    ]),
  };

  const FRC_PIVOT = [-0.16, -0.06];
  const frcTank = (id, name, extraHull, turretPrims, junk) => tank(id, name, 'frc', [
    hull('body', [B(0, 0, 0, 0.84, 0.34, 1.9, 1), ...tracks(0.8, 0.22, 1.4, 0.1), ...extraHull]),
    turret('turret', FRC_PIVOT, turretPrims),
    ...(junk ? [turret('junk', FRC_PIVOT, junk)] : []),
  ]);
  const gun0 = [B(0, 0, 1.9, 0.36, 0.34, 1.0, 0), B(0.38, 0, 2.2, 0.4, 0.09, 0.4, 4)];
  const plateL = B(0.04, -0.31, 0.45, 0.56, 0.08, 1.25, 4), plateR = B(0, 0.31, 0.45, 0.5, 0.08, 1.25, 4);
  const ram = B(0.445, 0, 0.3, 0.05, 0.34, 1.3, 4);
  const frc = {
    // Zero Hour swaps the whole turret per salvage tier, tier 2 with two barrels (glavehicle.ini:5581-5656).
    A: [
      frcTank('frc_heavy_A0', 'Tier 0', [], gun0),
      frcTank('frc_heavy_A1', 'Tier 1', [], [B(0, 0, 1.9, 0.42, 0.38, 1.1, 0), B(-0.06, 0.26, 1.9, 0.24, 0.14, 0.8, 0), B(0.46, 0, 2.25, 0.5, 0.1, 0.42, 4)]),
      frcTank('frc_heavy_A2', 'Tier 2', [], [B(0, 0, 1.9, 0.46, 0.42, 1.2, 0), B(-0.06, 0.28, 1.9, 0.24, 0.14, 0.9, 0), B(-0.1, -0.27, 1.9, 0.18, 0.12, 0.6, 0), ...twin(0.5, 0.09, 2.3, 0.54, 0.09)]),
    ],
    // Scrap piles onto the hull and turret; the gun stays one barrel.
    B: [
      frcTank('frc_heavy_B0', 'Tier 0', [], gun0),
      frcTank('frc_heavy_B1', 'Tier 1', [plateL], gun0, [B(-0.08, 0, 2.9, 0.2, 0.22, 0.25, 4)]),
      frcTank('frc_heavy_B2', 'Tier 2', [plateL, plateR, ram], gun0, [B(-0.08, 0, 2.9, 0.2, 0.22, 0.5, 4)]),
    ],
  };

  // The same shape at k times its ground size and kz times its height: the size step's one-cell version.
  const shrink = (s, k, id, kz = 1) => ({ ...s, id, parts: s.parts.map((p) => ({ ...p, pivot: [p.pivot[0] * k, p.pivot[1] * k],
    prims: p.prims.map((q) => ({ ...q, offset: [q.offset[0] * k, q.offset[1] * k, q.offset[2] * kz], size: [q.size[0] * k, q.size[1] * k, q.size[2] * kz] })) })) });

  // twin-gun-weight round: more mass inside today's 3.35 (same ground reach), or today's body stretched to 4.3.
  const mass = tank('china_heavy_mass', 'More mass, 3.35 tall', 'china', [
    hull('body', [B(0, 0, 0, 1.24, 0.58, 2.0, 1), ...tracks(1.2, 0.37, 1.5, 0.16)]),
    hull('deck', [B(0, 0, 2.0, 1.0, 0.5, 0.35, 1)]),
    turret('turret', [-0.04, 0], [B(0, 0, 2.35, 0.66, 0.5, 0.65, 0), B(0, 0, 3.0, 0.34, 0.32, 0.35, 0),
      B(0.64, -0.13, 2.5, 0.62, 0.12, 0.4, 4), B(0.64, 0.13, 2.5, 0.62, 0.12, 0.4, 4)]),
  ]);
  const weight = { mass, tall: shrink(china.A, 1, 'china_heavy_tall', 4.3 / 3.35) };

  // Today's Battle Tank, Rotary Gun Tank and rifleman as shapes.gd builds them (_append_tank, _soldier).
  const lineTank = (id, name, faction, size, dome, barrel, sideways, twinGun) => {
    const body = [B(0, 0, 0, size[0], size[1] - 0.2, 2, 1), ...[-1, 1].map((l) => B(0, l * (size[1] / 2 - 0.05), 0, size[0] - 0.04, 0.1, 1.5, 2))];
    const reach = dome[0] / 2 + barrel / 2;
    const guns = twinGun ? [-1, 1].map((l) => B(reach, l * 0.08, 2.2, barrel, 0.07, 0.6, 4)) : [B(reach, 0, 2.2, barrel, 0.12, 0.7, 4)];
    return tank(id, name, faction, [hull('body', body), turret('turret', [0, sideways], [B(0, 0, 2, dome[0], dome[1], dome[2], 0), ...guns])]);
  };
  const today = {
    battle: lineTank('usa_tank', 'Battle Tank', 'usa', [0.75, 0.5], [0.4, 0.34, 1], 0.4, 0, false),
    rotary: lineTank('china_tank', 'Rotary Gun Tank', 'china', [0.8, 0.6], [0.45, 0.45, 1], 0.35, 0, true),
    rifle: { id: 'rifle_infantry', name: 'Rifleman', faction: 'usa', class: 'infantry', role: 'infantry', layer: 'ground', has_turret: false,
      parts: [hull('body', [C(0, 0, 0, 0.13, 1.8, 3), C(0, 0, 1.8, 0.16, 1.4, 6), C(0, 0, 3.2, 0.11, 1.3, 7), B(0.12, 0.1, 2.2, 0.22, 0.04, 0.4, 4)])] },
    // Today's Power Plant (_slab(1.7, 3, 0) + _drums(0)): owned buildings share the units' side colours.
    plant: { id: 'power_plant', name: 'Power Plant', class: 'building', layer: 'ground', has_turret: false,
      parts: [{ name: 'body', angle: 'fixed', pivot: [0, 0], prims: [[-1, -1], [1, -1], [-1, 1], [1, 1]].map(([x, y]) => B(x * 0.425, y * 0.425, 0, 0.85, 0.85, 3, 0))
        .concat([C(-0.4, -0.4, 3, 0.5, 10, 4), C(0.3, -0.3, 3, 0.5, 10, 4)]) }] },
  };

  root.HEAVIES = { china, usa, frc, shrink, weight, today };
})(typeof window !== 'undefined' ? window : globalThis);
