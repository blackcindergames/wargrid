import json
import math
import os
import struct
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(__file__))
import convert
import refpack

TYPE_INT, TYPE_ASCII = 1, 3


def astr(text):
    return struct.pack("<H", len(text)) + text.encode("latin-1")


def chunk(ids, name, version, payload):
    return struct.pack("<IHi", ids[name], version, len(payload)) + payload


def synthetic_file(objects, polygons=()):
    names = ["HeightMapData", "ObjectsList", "Object", "waypointID", "waypointName", "PolygonTriggers"]
    ids = {n: i + 1 for i, n in enumerate(names)}
    toc = b"CkMp" + struct.pack("<i", len(names))
    for n in names:
        toc += bytes([len(n)]) + n.encode() + struct.pack("<I", ids[n])
    heights = struct.pack("<iiiiiii", 4, 4, 1, 1, 2, 2, 16) + bytes(range(16))
    body = b""
    for template, x, y, props in objects:
        d = struct.pack("<H", len(props))
        for key, value in props:
            if isinstance(value, int):
                d += struct.pack("<i", (ids[key] << 8) | TYPE_INT) + struct.pack("<i", value)
            else:
                d += struct.pack("<i", (ids[key] << 8) | TYPE_ASCII) + astr(value)
        body += chunk(ids, "Object", 3, struct.pack("<ffffi", x, y, 0.0, 0.5, 7) + astr(template) + d)
    triggers = struct.pack("<i", len(polygons))
    for z, points in polygons:
        triggers += astr("water") + astr("") + struct.pack("<iBBi", 1, 1, 0, 0) + struct.pack("<i", len(points))
        triggers += b"".join(struct.pack("<iii", x, y, z) for x, y in points)
    return (
        toc
        + chunk(ids, "HeightMapData", 4, heights)
        + chunk(ids, "ObjectsList", 3, body)
        + chunk(ids, "PolygonTriggers", 4, triggers)
    )


def raw_map(w_cells, h_cells, cliff_cells=(), cliff_samples=(), starts=(), sources=(), piles=()):
    w, h = int(w_cells * 2.5), int(h_cells * 2.5)
    cliff = [False] * (w * h)
    for cx, cy in cliff_cells:
        for j in range(int(cy * 2.5), int((cy + 1) * 2.5)):
            for i in range(int(cx * 2.5), int((cx + 1) * 2.5)):
                cliff[j * w + i] = True
    for i, j in cliff_samples:
        cliff[j * w + i] = True
    objects = []
    for seat, (cx, cy) in enumerate(starts, 1):
        props = {"waypointName": f"Player_{seat}_Start"}
        objects.append(
            dict(
                template="*Waypoints/Waypoint",
                x=cx * 25 + 12.5,
                y=cy * 25 + 12.5,
                z=0.0,
                angle=0.0,
                flags=0,
                props=props,
            )
        )
    for template, cells in (("SupplyDock", sources), ("SupplyPileSmall", piles)):
        for cx, cy in cells:
            objects.append(
                dict(template=template, x=cx * 25 + 12.5, y=cy * 25 + 12.5, z=0.0, angle=0.0, flags=0, props={})
            )
    return dict(
        width=w,
        height=h,
        border=0,
        boundary=(w, h),
        heights=[0] * (w * h),
        cliff=cliff,
        water_polygons=[],
        objects=objects,
    )


def wall(x0, x1, h_cells):
    return [(x, y) for x in range(x0, x1) for y in range(h_cells)]


class RefpackTest(unittest.TestCase):
    def test_refpack_literals_and_copies(self):
        stream = bytes([0x10, 0xFB, 0, 0, 17])
        stream += bytes([0xE0]) + b"abcd"
        stream += bytes([0x01, 3]) + b"X"
        stream += bytes([0x80, 0, 0])
        stream += bytes([0xC0, 0, 7, 0])
        stream += bytes([0xFC])
        self.assertEqual(refpack.decode(stream), b"abcdXbcdddddXbcdd")


class ReadMapTest(unittest.TestCase):
    def test_chunks_roundtrip(self):
        data = synthetic_file(
            [
                ("*Waypoints/Waypoint", 100.0, 200.0, [("waypointID", 5), ("waypointName", "Player_1_Start")]),
                ("*Waypoints/Waypoint", 300.0, 400.0, [("waypointID", 6), ("waypointName", "Player_2_Start")]),
                ("SupplyDock", 50.0, 60.0, []),
            ]
        )
        raw = convert.read_map(data)
        self.assertEqual((raw["width"], raw["height"], raw["border"], raw["boundary"]), (4, 4, 1, (2, 2)))
        self.assertEqual(raw["heights"], list(range(16)))
        self.assertEqual(len(raw["cliff"]), 16)
        self.assertEqual(raw["water_polygons"], [])
        self.assertEqual(
            [o["template"] for o in raw["objects"]], ["*Waypoints/Waypoint", "*Waypoints/Waypoint", "SupplyDock"]
        )
        first = raw["objects"][0]
        self.assertEqual((first["x"], first["y"], first["flags"]), (100.0, 200.0, 7))
        self.assertEqual(first["props"], {"waypointID": 5, "waypointName": "Player_1_Start"})

    def test_water_polygon_keeps_its_height(self):
        raw = convert.read_map(synthetic_file([], polygons=[(7, [(0, 0), (50, 0), (50, 50)])]))
        self.assertEqual(raw["water_polygons"], [(7, [(0, 0), (50, 0), (50, 50)])])

    def test_water_polygon_without_points_is_skipped(self):
        self.assertEqual(convert.read_map(synthetic_file([], polygons=[(7, [])]))["water_polygons"], [])

    def test_cliff_fallback_from_heights(self):
        self.assertTrue(convert.derive_cliffs(2, 2, [0, 0, 0, 16])[0])
        self.assertFalse(convert.derive_cliffs(2, 2, [0, 0, 0, 15])[0])
        self.assertFalse(any(convert.read_map(synthetic_file([]))["cliff"]))


class ResampleTest(unittest.TestCase):
    def test_resample_half_rule(self):
        # cell (0,0) covers samples [0, 2.5): half of the 6.25 sample areas is 3.125.
        over = raw_map(4, 4, cliff_samples=[(0, 0), (1, 0), (0, 1), (2, 2)])  # 3 + 0.25
        self.assertEqual(convert.resample(over)["cells"][0][0], "#")
        under = raw_map(4, 4, cliff_samples=[(0, 0), (1, 0), (0, 1)])  # 3.0
        grid = convert.resample(under)
        self.assertEqual(grid["cells"][0][0], ".")
        self.assertEqual(grid["size"], [4, 4])
        self.assertEqual(len(grid["heights"]), 4)

    def test_water_polygon_blocks(self):
        raw = raw_map(4, 4)
        raw["water_polygons"] = [(5, [(0, 0), (50, 0), (50, 50), (0, 50)])]
        cells = convert.resample(raw)["cells"]
        self.assertEqual(cells[0][:2], "~~")
        self.assertEqual(cells[2][:2], "..")

    def test_ground_above_the_water_level_is_dry(self):
        raw = raw_map(4, 4)
        raw["heights"] = [100] * (raw["width"] * raw["height"])  # 62.5 world units against water at 5
        raw["water_polygons"] = [(5, [(0, 0), (50, 0), (50, 50), (0, 50)])]
        self.assertEqual(convert.resample(raw)["cells"][0][:2], "..")
        self.assertTrue(convert.passable_samples(raw)[0][0])


class PlaceTest(unittest.TestCase):
    def test_lost_route_fails(self):
        raw = raw_map(80, 30, cliff_cells=wall(38, 42, 30), starts=[(10, 15), (70, 15)], sources=[(16, 15), (64, 15)])
        for i in range(95, 105):
            raw["cliff"][37 * raw["width"] + i] = False
        with self.assertRaisesRegex(convert.ConvertError, "route lost: 1-2"):
            convert.convert(raw, "T", "n")

    def test_every_start_has_slots_and_supply(self):
        starts = [(10, 15), (70, 15), (40, 15)]
        sources = [(16, 15), (64, 15)]
        ring = [(x, y) for x in range(26, 55) for y in range(1, 30) if max(abs(x - 40), abs(y - 15)) >= 3]
        with self.assertRaisesRegex(convert.ConvertError, "no slots: seat 3"):
            convert.convert(raw_map(80, 30, cliff_cells=ring, starts=starts, sources=sources), "T", "n")
        with self.assertRaisesRegex(convert.ConvertError, "no supply: seat 3"):
            convert.convert(raw_map(80, 30, starts=starts, sources=sources), "T", "n")

    def test_slots_ordered_and_apart(self):
        raw = raw_map(80, 30, starts=[(10, 15), (70, 15)], sources=[(16, 15), (64, 15)])
        out = convert.convert(raw, "T", "n")
        first = out["starts"][0]
        self.assertEqual((first["seat"], first["cell"]), (1, [10, 15]))
        self.assertEqual(
            first["slots"]["power_plant"], [8, 17]
        )  # ring 2, y then x ascending, clear of the builder and the 4x5 pile (+1 ring)
        footprints = []
        for kind, size in (
            ("power_plant", 2),
            ("supply_center", 3),
            ("barracks", 2),
            ("factory", 3),
            ("command_center", 3),
            ("defence", 1),
            ("heavy_factory", 3),
        ):
            x, y = first["slots"][kind]
            footprints.append({(i, j) for i in range(x, x + size) for j in range(y, y + size)})
        for n, a in enumerate(footprints):
            for b in footprints[n + 1 :]:
                self.assertFalse(a & b)
        self.assertEqual(out["sources"][0], {"origin": [14, 13], "boxes": 400})

    def test_supply_center_slot_nearest_supply(self):
        raw = raw_map(80, 30, starts=[(10, 15), (70, 15)], sources=[(22, 15), (58, 15)])
        first = convert.convert(raw, "T", "n")["starts"][0]
        self.assertEqual(first["slots"]["supply_center"], [16, 14])
        self.assertEqual(first["slots"]["power_plant"], [12, 13])

    def test_supply_center_slot_ignores_small_piles(self):
        raw = raw_map(80, 30, starts=[(10, 15), (70, 15)], sources=[(40, 15), (64, 15)], piles=[(14, 15)])
        x, y = convert.convert(raw, "T", "n")["starts"][0]["slots"]["supply_center"]
        self.assertEqual((x, y), (22, 14))

    def test_supply_center_slot_tie_takes_first_in_ring_scan(self):
        raw = raw_map(80, 40, starts=[(10, 5), (70, 5)], sources=[(10, 22), (70, 22)])
        out = convert.convert(raw, "T", "n")["starts"][0]
        self.assertEqual(out["slots"]["supply_center"], [8, 16])

    def test_shipped_supply_centers_moved_closer(self):
        before = {
            "dry_wells": [27.2, 19.5],
            "broken_crown": [22.4, 18.1, 15.9, 19.8],
            "ashfall": [21.5, 22.4, 25.1, 18.0, 20.4, 21.1, 23.7, 26.5],
        }
        maps = os.path.join(os.path.dirname(__file__), "..", "..", "game", "data", "maps")
        for name, limits in before.items():
            with open(os.path.join(maps, name + ".json")) as f:
                data = json.load(f)
            centres = [
                (s["origin"][0] + s.get("footprint", [4, 5])[0] / 2, s["origin"][1] + s.get("footprint", [4, 5])[1] / 2)
                for s in data["sources"]
                if s["boxes"] == 400
            ]
            for start, limit in zip(data["starts"], limits, strict=True):
                x, y = start["slots"]["supply_center"]
                nearest = min(math.dist((x + 1.5, y + 1.5), c) for c in centres)
                self.assertLess(nearest, limit, f"{name} seat {start['seat']}")

    def test_new_maps_supply_centers_sit_at_their_docks(self):
        measured = {"flashpoint": [4.5] * 6, "breakwater": [4.9, 4.9, 5.6, 5.4]}
        maps = os.path.join(os.path.dirname(__file__), "..", "..", "game", "data", "maps")
        for name, distances in measured.items():
            with open(os.path.join(maps, name + ".json")) as f:
                data = json.load(f)
            docks = [(s["origin"][0] + 2, s["origin"][1] + 2.5) for s in data["sources"] if s["boxes"] == 400]
            self.assertEqual(len(data["starts"]), len(distances), name)
            for start, expected in zip(data["starts"], distances, strict=True):
                x, y = start["slots"]["supply_center"]
                nearest = min(math.dist((x + 1.5, y + 1.5), c) for c in docks)
                self.assertAlmostEqual(nearest, expected, delta=0.05, msg=f"{name} seat {start['seat']}")

    def test_small_piles_are_separate_sources(self):
        raw = raw_map(80, 30, starts=[(10, 15), (70, 15)], sources=[(16, 15), (64, 15)], piles=[(40, 5), (41, 6)])
        out = convert.convert(raw, "T", "n")
        pile = dict(boxes=50, footprint=[1, 1], delete_when_empty=True)
        self.assertEqual(
            out["sources"],
            [
                {"origin": [14, 13], "boxes": 400},
                {"origin": [62, 13], "boxes": 400},
                dict(origin=[40, 5], **pile),
                dict(origin=[41, 6], **pile),
            ],
        )

    def test_overlapping_sources_fail(self):
        raw = raw_map(80, 30, starts=[(10, 15), (70, 15)], sources=[(16, 15), (64, 15)], piles=[(40, 5), (40, 5)])
        with self.assertRaisesRegex(convert.ConvertError, "sources overlap"):
            convert.convert(raw, "T", "n")

    def test_slots_keep_clearance_from_small_piles(self):
        raw = raw_map(80, 30, starts=[(10, 15), (70, 15)], sources=[(24, 15), (64, 15)], piles=[(13, 15)])
        out = convert.convert(raw, "T", "n")
        sizes = dict(convert.FOOTPRINTS)
        for kind, (x, y) in out["starts"][0]["slots"].items():
            gap = min(max(abs(x + i - 13), abs(y + j - 15)) for i in range(sizes[kind]) for j in range(sizes[kind]))
            self.assertGreater(gap, 1, kind + " clearance from the 1x1 pile")

    def test_edge_source_stays_inside_map(self):
        raw = raw_map(80, 30, starts=[(10, 15), (70, 15)], sources=[(16, 15), (79, 29)])
        out = convert.convert(raw, "T", "n")
        self.assertEqual(out["sources"][1]["origin"], [76, 25])

    def test_slots_keep_pile_clearance_and_edge_margin(self):
        raw = raw_map(80, 30, starts=[(2, 3), (70, 15)], sources=[(8, 6), (64, 15)])
        out = convert.convert(raw, "T", "n")
        pile = {
            (out["sources"][0]["origin"][0] + i, out["sources"][0]["origin"][1] + j) for i in range(4) for j in range(5)
        }
        sizes = dict(convert.FOOTPRINTS)
        for kind, (x, y) in out["starts"][0]["slots"].items():
            fp = {(x + i, y + j) for i in range(sizes[kind]) for j in range(sizes[kind])}
            self.assertTrue(all(1 <= i < 79 and 1 <= j < 29 for i, j in fp), kind + " edge margin")
            gap = min(max(abs(a - c), abs(b - d)) for a, b in fp for c, d in pile)
            self.assertGreater(gap, 1, kind + " clearance from the 4x5 pile")


class MainTest(unittest.TestCase):
    def test_map_name_comes_from_the_command_line(self):
        raw = raw_map(80, 30, starts=[(10, 15), (70, 15)], sources=[(16, 15), (64, 15)])
        with tempfile.TemporaryDirectory() as directory, mock.patch.object(convert, "load", return_value=raw):
            out = os.path.join(directory, "m.json")
            self.assertEqual(convert.main(["convert.py", "in.map", out, "Dry Wells"]), 0)
            with open(out) as f:
                self.assertEqual(json.load(f)["name"], "Dry Wells")

    def test_conversion_date_goes_into_the_notice_only_when_given(self):
        raw = raw_map(80, 30, starts=[(10, 15), (70, 15)], sources=[(16, 15), (64, 15)])
        notices = []
        for extra in ([], ["2026-12-05"]):
            with tempfile.TemporaryDirectory() as directory, mock.patch.object(convert, "load", return_value=raw):
                out = os.path.join(directory, "m.json")
                self.assertEqual(convert.main(["convert.py", "in.map", out, "Flashpoint", *extra]), 0)
                with open(out) as f:
                    notices.append(json.load(f)["notice"])
        self.assertEqual(notices[0], convert.NOTICE)
        self.assertIn("Converted 2026-12-05.", notices[1])


class RouteTest(unittest.TestCase):
    def test_route_matrix_straight_and_diagonal(self):
        open_grid = [[True] * 20 for _ in range(20)]
        starts = [dict(seat=1, cell=[0, 0]), dict(seat=2, cell=[10, 0]), dict(seat=3, cell=[10, 10])]
        m = convert.route_matrix(open_grid, 10.0, starts)
        self.assertAlmostEqual(m[(1, 2)], 100.0, places=9)
        self.assertAlmostEqual(m[(1, 3)], 100.0 * math.sqrt(2), places=9)
        walled = [[not (x == 5 and y != 19) for x in range(20)] for y in range(20)]
        m = convert.route_matrix(walled, 10.0, starts[:2])
        self.assertAlmostEqual(m[(1, 2)], 10 * (8 * math.sqrt(2) + 32), places=9)

    def test_start_metrics_rows(self):
        grid = dict(size=[30, 10], cells=["." * 30] * 10)
        placed = dict(
            starts=[dict(seat=1, cell=[2, 5]), dict(seat=2, cell=[27, 5])], sources=[dict(origin=[5, 4], boxes=400)]
        )
        rows = convert.start_metrics(grid, placed, {(1, 2): 625.0})
        self.assertEqual(
            rows,
            [
                dict(seat=1, buildable=150, supply=3, routes={2: 625.0}),
                dict(seat=2, buildable=150, supply=22, routes={1: 625.0}),
            ],
        )


class SkippedTest(unittest.TestCase):
    def test_skipped_table_groups_roads_waypoints_and_marks_bridges(self):
        raw = raw_map(80, 30, starts=[(10, 15), (70, 15)], sources=[(16, 15), (64, 15)])
        extra = [("Tree", 0)] * 3 + [("Rock", 0)] + [("Road", 0x02)] * 2 + [("Bridge", 0x10)]
        extra += [("*Waypoints/Waypoint", 0)] * 2
        raw["objects"] += [dict(template=t, x=0.0, y=0.0, z=0.0, angle=0.0, flags=f, props={}) for t, f in extra]
        rows, warnings = convert.skipped_objects(raw)
        self.assertEqual(rows, [("Tree", 3), ("road pieces", 2), ("waypoints", 2), ("Bridge (bridge)", 1), ("Rock", 1)])
        self.assertEqual(len(warnings), 1)
        self.assertIn("Bridge", warnings[0])


if __name__ == "__main__":
    unittest.main()
