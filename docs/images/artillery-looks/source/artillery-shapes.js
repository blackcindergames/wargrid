// Artillery silhouette candidates in the export's shape format (map-art-shapes.md, "How to read shapes-picked.json").
// x forward, y sideways in cells, z in height units; slots 0 roof, 1 roof_dark, 3 side_dark, 4 machine, 5 smoke, 7 skin.
// Boxes only can't tilt, so a raised barrel or rail is a staircase of short boxes, each higher than the one behind.
(function (root) {
  const B = (x, y, z, sx, sy, sz, slot) => ({ type: 'box', offset: [x, y, z], size: [sx, sy, sz], slot });
  const hull = (name, prims) => ({ name, angle: 'heading', pivot: [0, 0], prims });
  const turret = (name, pivot, prims) => ({ name, angle: 'turret', pivot, prims });
  const unit = (id, name, faction, parts) => ({ id, name, faction, class: 'vehicle', role: id, layer: 'ground', has_turret: parts.some((p) => p.angle === 'turret'), parts });
  // One band per side, as the Scout Car's: short wheel boxes sort behind the body and break the paint order.
  const wheels = (len, y, w, h) => [B(0, -y, 0, len, w, h, 3), B(0, y, 0, len, w, h, 3)];
  // A tube raised towards the front: n boxes from x0 forward, each `rise` units above the last.
  const raised = (x0, y, z0, n, len, w, h, rise, slot) => Array.from({ length: n }, (_, i) => B(x0 + i * len, y, z0 + i * rise, len, w, h, slot));

  // USA: a long, slim, symmetric wheeled truck with the cab in front, as Zero Hour's Tomahawk (a truck, TruckArmor).
  const usaBody = () => hull('body', [B(0, 0, 0.35, 0.9, 0.24, 0.95, 1), ...wheels(0.84, 0.15, 0.06, 0.8)]);
  const usaCab = () => hull('cab', [B(0.33, 0, 1.3, 0.2, 0.24, 1.0, 0)]);
  const usa = {
    A: unit('usa_artillery_A', 'Missile stood up', 'usa', [
      usaBody(), usaCab(),
      // Owner colour on the cradle, not the missile: a band on the slate missile reads as a soldier at zoom 0.5.
      hull('cradle', [B(-0.2, 0, 1.3, 0.38, 0.22, 0.3, 6)]),
      hull('missile', [B(-0.24, 0, 1.6, 0.14, 0.14, 3.7, 0), B(-0.24, 0, 5.3, 0.1, 0.1, 0.6, 7)]),
    ]),
    B: unit('usa_artillery_B', 'Box launcher', 'usa', [
      usaBody(), usaCab(),
      turret('turntable', [-0.16, 0], [B(0, 0, 1.3, 0.3, 0.22, 0.2, 4)]),
      turret('launcher', [-0.16, 0], [B(-0.12, 0, 1.5, 0.26, 0.3, 0.9, 0), B(0.14, 0, 1.9, 0.26, 0.3, 0.9, 0), B(0.295, -0.075, 2.25, 0.05, 0.09, 0.45, 7), B(0.295, 0.075, 2.25, 0.05, 0.09, 0.45, 7)]),
    ]),
    C: unit('usa_artillery_C', 'Missile on a raised rail', 'usa', [
      usaBody(), usaCab(),
      turret('rail', [-0.1, 0], [B(0.06, 0, 1.3, 0.06, 0.06, 2.2, 4), ...raised(-0.3, 0, 1.5, 6, 0.09, 0.13, 0.9, 0.55, 0), B(0.255, 0, 4.6, 0.06, 0.1, 0.7, 7)]),
    ]),
  };

  // China: broad, mass stepping inwards, on the hull both China tanks share; Zero Hour's Inferno Cannon is half again a tank's height.
  const chinaBody = () => hull('body', [B(0, 0, 0, 0.76, 0.48, 2, 1), B(0, -0.29, 0, 0.72, 0.1, 1.5, 2), B(0, 0.29, 0, 0.72, 0.1, 1.5, 2)]);
  const china = {
    A: unit('china_artillery_A', 'Open gun behind shields', 'china', [
      chinaBody(),
      turret('deck', [-0.06, 0], [B(-0.04, 0, 2, 0.44, 0.42, 0.3, 1)]),
      turret('gun', [-0.06, 0], [B(0.02, -0.18, 2.3, 0.4, 0.06, 1.1, 0), B(0.02, 0.18, 2.3, 0.4, 0.06, 1.1, 0),
        ...raised(-0.02, 0, 2.5, 5, 0.08, 0.14, 0.9, 0.6, 4)]),
    ]),
    B: unit('china_artillery_B', 'Long gun raised', 'china', [
      chinaBody(),
      turret('turret', [-0.08, 0], [B(-0.04, 0, 2, 0.46, 0.44, 0.55, 0), B(-0.04, 0, 2.55, 0.3, 0.3, 0.45, 0), ...raised(0.24, 0, 2.35, 6, 0.09, 0.12, 0.7, 0.4, 4)]),
    ]),
    C: unit('china_artillery_C', 'Short thick mortar, steep', 'china', [
      chinaBody(),
      turret('turret', [-0.04, 0], [B(-0.06, 0, 2, 0.48, 0.44, 0.4, 0), B(-0.06, 0, 2.4, 0.3, 0.3, 0.3, 1)]),
      turret('tube', [-0.04, 0], [...raised(-0.02, 0, 2.7, 3, 0.1, 0.22, 1.0, 0.8, 4), B(0.18, 0, 5.3, 0.08, 0.16, 0.05, 5)]),
    ]),
    // Near upright so the height shows when the gun faces the camera, where a sloped barrel shrinks to a nub.
    D: unit('china_artillery_D', 'Tall gun, nearly upright', 'china', [
      chinaBody(),
      turret('turret', [-0.06, 0], [B(-0.06, 0, 2, 0.48, 0.44, 0.6, 0), B(-0.06, 0, 2.6, 0.32, 0.3, 0.6, 1)]),
      turret('tube', [-0.06, 0], raised(-0.1, 0, 3.2, 4, 0.04, 0.24, 0.8, 0.8, 4)),
    ]),
  };

  // FRC: a low, short buggy, below the tanks as Zero Hour's Rocket Buggy (13 x 9, 7.5 tall), with the load pushed off-centre.
  // The driver's block stands in front of the bed, not on it, so the turret part can paint after the whole body.
  const frcBody = () => hull('body', [B(-0.06, 0, 0.3, 0.48, 0.3, 0.7, 1), B(0.24, 0, 0.3, 0.12, 0.2, 1.3, 0), ...wheels(0.56, 0.19, 0.07, 0.7)]);
  const FRC_PIVOT = [-0.14, 0.06];
  // The launcher sits to one side of the turret, FRC's lopsided turret; the wide pod breaks the paint order past 0.1.
  const SIDE_Y = 0.13, POD_Y = 0.1;
  const noses = (x, z0, rows, ys) => rows.flatMap((z) => ys.map((y) => B(x, y, z0 + z, 0.06, 0.07, 0.25, 7)));
  const frc = {
    A: unit('frc_artillery_A', 'Rocket pod on the back', 'frc', [
      frcBody(),
      turret('pod', FRC_PIVOT, [B(0, POD_Y, 1.0, 0.36, 0.3, 1.0, 0), ...noses(0.21, 1.15, [0, 0.45], [POD_Y - 0.08, POD_Y + 0.08])]),
    ]),
    B: unit('frc_artillery_B', 'Rocket rack on a post', 'frc', [
      frcBody(),
      turret('post', FRC_PIVOT, [B(0, SIDE_Y, 1.0, 0.1, 0.1, 2.2, 4)]),
      turret('rack', FRC_PIVOT, [B(-0.09, SIDE_Y, 3.0, 0.2, 0.32, 0.9, 0), B(0.11, SIDE_Y, 3.4, 0.2, 0.32, 0.9, 0), ...noses(0.235, 3.7, [0], [SIDE_Y - 0.08, SIDE_Y + 0.08])]),
    ]),
    C: unit('frc_artillery_C', 'Rack raised steeply', 'frc', [
      frcBody(),
      turret('cradle', FRC_PIVOT, [B(-0.08, SIDE_Y, 1.0, 0.3, 0.26, 0.25, 4)]),
      turret('rack', FRC_PIVOT, [...raised(-0.12, SIDE_Y, 1.25, 4, 0.06, 0.28, 1.0, 0.9, 0), B(0.12, SIDE_Y, 4.85, 0.06, 0.28, 0.6, 7)]),
    ]),
  };

  root.ARTILLERY = { usa, china, frc };
})(typeof window !== 'undefined' ? window : globalThis);
