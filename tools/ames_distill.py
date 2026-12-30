#!/usr/bin/env python3
"""Ames R1 data-pack distiller (T-171).

Reads the COMMITTED ring-0 survey inputs and emits data/ames/ames_core.json —
the versioned city database every later Ames ticket consumes (master plan §2).

Run from the repo root (offline, stdlib only):

    python -I tools/ames_distill.py

Canonical invocation has NO arguments; it is byte-identical on every re-run
from the same committed inputs (no timestamps, no RNG, sorted iteration).
`--distill-commit` only stamps provenance into meta.distill_commit and is NOT
part of the canonical byte-identity contract.

Committed inputs (all under docs/references/ames-survey/):
  osm/ames_merged.json            merged OSM extract, pulled 2026-11-08
                                  (309,870 nodes / 37,531 ways / 251 relations;
                                  merged nodes carry NO tags)
  census/authored-buildings.csv   the census classification of all 3,737
                                  in-core buildings (BUILD-CENSUS.md §6)
  census/tagged-nodes-core.json   tagged NODES (natural=tree, venue name/addr
                                  anchors) — a verbatim snapshot of the census
                                  lane's tagged_nodes.json cache, committed at
                                  T-171 so the pack builds without the 84 MB
                                  raw tiles (which stay local per the survey's
                                  owner-approved commit split; every node in it
                                  is © OpenStreetMap contributors, ODbL, same as
                                  the merged dataset — see ODBL-NOTE.md)

Coordinate convention (master plan §2, the ONE transform in to_local()):
  local meters; origin at Lincoln Way × Welch (the campus/Campustown seam);
  +X east, −Z north, Y up; equirectangular scale at lat 42.02.
  Re-centering the origin is a pack-version bump (bump `version`, change the
  `origin` constants, re-run) — never a refactor.

Pack version history:
  v1 (T-171): the census core bbox W−93.6590 S42.0120 E−93.6100 N42.0355.
  v2 (T-203): the bbox-east — E −93.6100 → −93.6070 (+248 m; Bandshell Park
      and the S Duff corridor's context blocks come inside; W/S/N and the
      origin unchanged). Counts re-pinned against the grown box (the deltas
      recorded in T-203's ticket).
  v3 (T-204): the bbox-south — S 42.0120 → 42.0030 (+1.0 km south, exactly
      SUMMARY §3's planned "cheap optional extension" window; Reiman
      Gardens, the ISU Vet Med campus and the town's south blocks come
      inside; W/E/N and the origin unchanged). Counts re-pinned against the
      grown box (the v2 pins and the south-strip deltas recorded in
      T-204's ticket).
  v4 (T-205): the bbox-north — N 42.0355 → 42.0780 (+4.72 km north). The
      ticket's parks/fabric/Cafe band (Moore Memorial + Inis Grove parks,
      The Cafe at 2616 Northridge Pkwy, the north residential blocks) sits
      inside SUMMARY §3's planned "+1.6 km north" window (N 42.0500); but
      the ticket's own What/AC put ADA HAYDEN HERITAGE PARK in the build —
      twin quarry lakes at data geometry, trail ring walkable-adjacent —
      and the data places that park at lat 42.05999..42.07618 (relation
      12032468, 1500 × 1798 m; SUMMARY §3 itself lists it "farther out").
      Landing the acceptance criteria therefore grows the box past the
      park: N 42.0780 covers the whole park way + its Ada Hayden Road +
      Grand Avenue's north end. W/S/E and the origin unchanged; the v3
      north edge is stamped `core_bbox_north_v3` and buildings north of it
      ride the census §6 rule exactly like the east/south strips. v4 also
      joins two data families the small windows never needed: NAMED
      natural=water ways (≥ 1 ha in-core — Ada Hayden Lake 52.1 ha, Arnold
      Lake 2.0 ha) and the R5-north parks' TRAILS (footway/path/cycleway
      runs inside the Ada Hayden / Inis Grove / Moore Memorial park
      polygons).
  v5 (T-303): every building's OUTLINE (yaw + parts, see "building outlines"
      below) and honest heights (the 10 × levels `height` tags are no longer
      trusted). Counts are untouched; `centroid` and `bbox_m` keep their
      bytes (other systems read them). The box, the origin and the strips
      are unchanged.
  (T-309, no version bump — one key joins, the T-236/T-240/T-304 law): the
      `highway` layer — US 30 and its ramps as scenery, which `build_streets`
      always skipped (OSM gives the road only a `ref`; the ramps are
      `motorway_link`). See "highway (T-309)" below.
  (T-310, no version bump — the census grows by two): the east-edge rule
      (`reaches_in_from_east`). A footprint the centre rule leaves out is
      kept when it straddles the core's EAST edge and no other, is 2,000 m²
      or more, and part of its outline lies inside the core. It lands Target
      and Walmart on South Duff; each census count moves by those two
      (CENSUS_PINNED carries the arithmetic).

   (T-312, no version bump — the same law once more): the `landcover` layer:
       the mapped woods, scrub, grassland, wetland and farmland polygons with
       their ground and the woods' clump centres, which the pack never
       carried. See "landcover (T-312)" below.

Census faithfulness: every count/geometry rule below is the census lane's rule
(docs/references/ames-survey/census/scripts/ames_census.py), so the pack's
numbers ARE the census's numbers. The script hard-fails if any pinned count
drifts.
"""
import argparse
import base64
import bisect
import csv
import hashlib
import json
import math
import os
import re
import struct
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SURVEY = os.path.join(REPO, "docs", "references", "ames-survey")
MERGED = os.path.join(SURVEY, "osm", "ames_merged.json")
AUTHORED_CSV = os.path.join(SURVEY, "census", "authored-buildings.csv")
TAGGED_NODES = os.path.join(SURVEY, "census", "tagged-nodes-core.json")
## (T-303) OPTIONAL per-building facts, joined by id when the file exists —
## see `load_facts`. A missing file leaves the fact fields off the pack.
FACTS_CSV = os.path.join(REPO, "tools", "ames_building_facts.csv")
FACTS_FIELDS = ["id", "name", "storeys", "height_m", "wall_material", "wall_hex",
                "trim_hex", "roof_form", "roof_hex", "window_style", "confidence", "source"]
## (T-303) The `confidence` values that make a facts row SOURCED. Every other
## value (`guess`, a blank) is judgement: still used over the district
## defaults, but the pack's `height_src` says "facts:guess" for it.
FACTS_SOURCED = ("photo", "text")
OUT = os.path.join(REPO, "data", "ames", "ames_core.json")

# --- core constants (BUILD-CENSUS.md definitions + T-203 east / T-204 south) -

# Game-core bbox W, S, E, N. The v1 census box (E −93.6100) left Bandshell
# Park ~30 m outside its east edge (census §5's own ⚠ — "decide: widen the E
# edge"). T-203 widens it: E −93.6100 → −93.6070, +248 m east (the ticket's
# 200–300 m band). T-204 widens south: S 42.0120 → 42.0030, +1.0 km south
# (9.0e-3° through the pack's own transform ≈ 999.7 m — SUMMARY §3's planned
# "+1.0 km south" window, the town's garden gate): the whole Reiman Gardens
# grounds (the 414 × 475 m garden way, bbox south 42.00633), the conservatory
# (way/180765068), the ISU Vet Med campus and the south blocks + their trees
# come inside. T-205 widens north: N 42.0355 → 42.0780, +4.72 km north —
# past the whole Ada Hayden Heritage Park (relation 12032468, bbox lat
# 42.05999..42.07618: the ticket's twin-lakes/trail-ring acceptance criteria
# need the park AT data geometry and walkable, and SUMMARY §3's own +1.6 km
# north window (N 42.0500) stops ~2 km short of it — see the version
# history), landing the park + its Ada Hayden Road (bbox north 42.07794) +
# Grand Avenue's north end + the Moore Memorial / Inis Grove parks + The
# Cafe (2616 Northridge Pkwy, lat 42.04874) + the north residential blocks.
# W/S/E are the census/T-203/T-204 lines, untouched.
CORE = (-93.6590, 42.0030, -93.6070, 42.0780)  # game-core bbox W, S, E, N

# The v1 census east edge — the window the committed census classification
# (authored-buildings.csv) covers. Buildings east of it ride the census §6
# rule mechanically (see build_buildings); the const is also stamped into
# meta so consumers can derive strip membership from the pack alone.
CENSUS_V1_EAST = -93.6100

# The v2 south edge — the OTHER boundary the census CSV window sits inside
# (the v2 box = the CSV window grown east only). Buildings south of it ride
# the census §6 rule mechanically, the exact T-203 treatment mirrored; the
# const is stamped into meta the same way.
CENSUS_V2_SOUTH = 42.0120

# The v3 north edge — the third boundary the census CSV window sits inside
# (the v3 box = the CSV window grown east AND south). Buildings north of it
# ride the census §6 rule mechanically, the T-204 treatment mirrored once
# more; the const is stamped into meta the same way (T-205).
CENSUS_V3_NORTH = 42.0355

# (T-310) THE EAST-EDGE RULE. The census keeps a building when the bbox centre
# of its footprint lies in the core. South Duff's two biggest stores stand a
# few metres outside it: their centres fall east of the edge while their
# outlines reach 40 m and more into the map, so the town ended at their
# doorsteps. A building the centre rule leaves out is kept as well when its
# footprint straddles the EAST edge and no other, is EAST_EDGE_MIN_AREA_M2 or
# more, and part of its outline lies inside the core (a node in the core, or
# an edge crossing the east boundary). Only the east edge, and only big boxes:
# the sheds and garages mapped past it stay out, and so does every building
# off the south, north and west edges. It lands Target and Walmart; the census
# counts move by those two (CENSUS_PINNED carries the arithmetic).
EAST_EDGE_MIN_AREA_M2 = 2000.0

# --- coordinate convention (master plan §2) — THE transform -----------------

SCALE_LAT = 42.02  # equirectangular scale latitude
M_PER_DEG_LAT = 111074.0  # survey standard at 42.02 N (SUMMARY §1)
M_PER_DEG_LON = 111320.0 * math.cos(math.radians(SCALE_LAT))  # ≈ 82,700 m/°
ORIGIN_LON = -93.65015  # Lincoln Way × Welch (survey verification §1 scan)
ORIGIN_LAT = 42.02278   # Lincoln Way mean lat in the Campustown window


def to_local(lon, lat):
    """WGS84 lon/lat -> local meters (x, z). +X east, −Z north. THE helper."""
    return (round((lon - ORIGIN_LON) * M_PER_DEG_LON, 2),
            round(-(lat - ORIGIN_LAT) * M_PER_DEG_LAT, 2))


def local_to_lonlat(x, z):
    """Local meters -> WGS84 lon/lat (inverse of to_local, unrounded)."""
    return (ORIGIN_LON + x / M_PER_DEG_LON,
            ORIGIN_LAT - z / M_PER_DEG_LAT)


def in_core(p, margin=0.0):
    return (CORE[0] - margin <= p[0] <= CORE[2] + margin
            and CORE[1] - margin <= p[1] <= CORE[3] + margin)


def reaches_in_from_east(pts):
    """(T-310) TRUE when a building the centre rule leaves out reaches into
    the core across its EAST edge: the footprint straddles that edge and no
    other, it is EAST_EDGE_MIN_AREA_M2 or more, and a node of its outline
    lies in the core or one of its edges crosses the east boundary."""
    if in_core(bbox_center(pts)):
        return False
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    if not (min(xs) < CORE[2] <= max(xs) and min(ys) >= CORE[1] and max(ys) <= CORE[3]):
        return False ## Not astride the east edge alone.
    ring = ring_of(pts) if is_closed(pts) else pts
    if shoelace_m2(ring) < EAST_EDGE_MIN_AREA_M2:
        return False ## A shed or a garage past the edge.
    for i in range(len(ring)):
        if in_core(ring[i]) or seg_intersection(ring[i], ring[(i + 1) % len(ring)],
                                                (CORE[2], CORE[1]), (CORE[2], CORE[3])):
            return True
    return False


# --- census geometry helpers (verbatim rules from ames_census.py) -----------

def way_pts(w, nodes):
    return [nodes[n] for n in w.get("nodes", []) if n in nodes]


def bbox_center(pts):
    return ((min(p[0] for p in pts) + max(p[0] for p in pts)) / 2,
            (min(p[1] for p in pts) + max(p[1] for p in pts)) / 2)


def bbox_dims_m(pts):
    latc = (min(p[1] for p in pts) + max(p[1] for p in pts)) / 2
    return ((max(p[0] for p in pts) - min(p[0] for p in pts)) * m_per_deg_lon_at(latc),
            (max(p[1] for p in pts) - min(p[1] for p in pts)) * M_PER_DEG_LAT)


def m_per_deg_lon_at(lat):
    return 111320.0 * math.cos(math.radians(lat))


def is_closed(pts):
    return len(pts) >= 4 and pts[0] == pts[-1]


def ring_of(pts):
    return pts[:-1] if is_closed(pts) else pts


def shoelace_m2(pts):
    if len(pts) < 3:
        return 0.0
    xy = [to_local_lonlat_free(p) for p in pts]
    s = 0.0
    n = len(xy)
    for i in range(n):
        x1, y1 = xy[i]
        x2, y2 = xy[(i + 1) % n]
        s += x1 * y2 - x2 * y1
    return abs(s) / 2.0


def to_local_lonlat_free(p):
    """Unrounded planar projection (for areas/lengths; never stored)."""
    return ((p[0] - ORIGIN_LON) * M_PER_DEG_LON,
            -(p[1] - ORIGIN_LAT) * M_PER_DEG_LAT)


def segs_in_bbox(pts, bbox=CORE):
    """Sub-segments whose midpoint lies in bbox (the census in-core rule)."""
    out = []
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        if bbox[0] <= mx <= bbox[2] and bbox[1] <= my <= bbox[3]:
            out.append((a, b))
    return out


def seg_len_m(a, b):
    ax, ay = to_local_lonlat_free(a)
    bx, by = to_local_lonlat_free(b)
    return math.hypot(bx - ax, by - ay)


def hav_m(a, b):
    """Haversine meters (analyze.py's hav — the survey's street-stat rule)."""
    p1, p2 = math.radians(a[1]), math.radians(b[1])
    dp = p2 - p1
    dl = math.radians(b[0] - a[0])
    h = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * 6371000.0 * math.asin(math.sqrt(h))


def named_highway_extra3_km(nodes, ways):
    """SUMMARY §3's '99.6 km of named street' — the extra3.py §5 rule verbatim:

    every way carrying a `highway` tag and a name, NODES filtered to the
    core bbox, haversine over the consecutive survivors. This is a survey
    statistic over a different node-filter than streets[] (it rejoins gaps
    across dropped nodes and folds cycleway/service/pedestrian into one
    sum); the pack carries it so the survey figure is derivable from
    committed data, while the streets[] graph itself pins the census §4
    midpoint rule (see build_streets).
    """
    total = 0.0
    by_class = {}
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        if "highway" not in t or not t.get("name"):
            continue
        pts = [p for p in way_pts(w, nodes)
               if CORE[1] <= p[1] <= CORE[3] and CORE[0] <= p[0] <= CORE[2]]
        ln = sum(hav_m(pts[i], pts[i + 1]) for i in range(len(pts) - 1))
        by_class[t["highway"]] = by_class.get(t["highway"], 0.0) + ln
        total += ln
    return total, by_class


def seg_intersection(a, b, c, d):
    """Planar segment intersection; returns (x, y) lon/lat or None."""
    ax, ay = to_local_lonlat_free(a)
    bx, by = to_local_lonlat_free(b)
    cx, cy = to_local_lonlat_free(c)
    dx, dy = to_local_lonlat_free(d)
    rx, ry = bx - ax, by - ay
    sx, sy = dx - cx, dy - cy
    den = rx * sy - ry * sx
    if abs(den) < 1e-9:
        return None
    t = ((cx - ax) * sy - (cy - ay) * sx) / den
    u = ((cx - ax) * ry - (cy - ay) * rx) / den
    if -1e-6 <= t <= 1 + 1e-6 and -1e-6 <= u <= 1 + 1e-6:
        return (ax + t * rx, ay + t * ry)
    return None


def runs_from_segments(segs):
    """Stitch midpoint-in-core segments into contiguous point runs.

    Each run becomes one polyline; runs partition the in-core segments, so
    summing run lengths reproduces the census's in-core length exactly.
    """
    if not segs:
        return []
    pts = [list(s[0]) for s in segs] + [list(segs[-1][1])]
    runs = []
    cur = [pts[0]]
    for i in range(len(segs)):
        a, b = segs[i]
        if cur[-1] == list(a):
            cur.append(list(b))
        else:
            runs.append(cur)
            cur = [list(a), list(b)]
    runs.append(cur)
    return runs


def run_local_m(run):
    return sum(seg_len_m(run[i], run[i + 1]) for i in range(len(run) - 1))


def poly_local(pts):
    """Store a lon/lat polyline as rounded local-meter points [[x, z], ...]."""
    return [[to_local(p[0], p[1])[0], to_local(p[0], p[1])[1]] for p in pts]


def polyline_km_local(points):
    """Length of a STORED (rounded, local) polyline, in km."""
    total = 0.0
    for i in range(len(points) - 1):
        total += math.hypot(points[i + 1][0] - points[i][0],
                            points[i + 1][1] - points[i][1])
    return total / 1000.0


# --- loading ----------------------------------------------------------------

def load_inputs():
    with open(MERGED, encoding="utf-8") as f:
        d = json.load(f)
    nodes = {int(k): tuple(v) for k, v in d["nodes"].items()}
    ways = {int(k): v for k, v in d["ways"].items()}
    rels = {int(k): v for k, v in d["relations"].items()}
    authored = {}
    with open(AUTHORED_CSV, encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            authored[f"{row['osm_type']}/{row['osm_id']}"] = row
    with open(TAGGED_NODES, encoding="utf-8") as f:
        raw = json.load(f)
    tagged = {int(k): (v[0], v[1], v[2]) for k, v in raw.items()}
    return nodes, ways, rels, authored, tagged


# --- sections ---------------------------------------------------------------

ROAD_CLASSES = ("motorway", "trunk", "primary", "secondary", "tertiary",
                "unclassified", "residential", "living_street")

# Census §7.3 generator width defaults (OSM carries no lane/width detail for
# Ames — SUMMARY §10). motorway/trunk/unclassified/living_street have no
# in-core census row; they extend the same arterials-to-local ladder.
WIDTH_BY_CLASS = {
    "motorway": 24.0, "trunk": 20.0, "primary": 20.0, "secondary": 16.0,
    "tertiary": 13.0, "residential": 11.0, "unclassified": 11.0,
    "living_street": 9.0, "service": 7.0,
}

GREEN_TAGS = (("leisure", ("park", "garden")),
              ("natural", ("wood", "scrub")),
              ("landuse", ("recreation_ground", "forest", "grass", "meadow",
                           "village_green")))


def build_streets(nodes, ways):
    """Named drivable centerlines, midpoint-in-core segments, run-split."""
    entries = []
    km_census_rule = 0.0  # unrounded census method (meta audit field)
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        hw = t.get("highway")
        name = (t.get("name") or "").strip()
        if hw not in ROAD_CLASSES or not name:
            continue
        pts = way_pts(w, nodes)
        segs = segs_in_bbox(pts)
        if not segs:
            continue
        for a, b in segs:
            km_census_rule += seg_len_m(a, b)
        for run in runs_from_segments(segs):
            points = poly_local(run)
            km = polyline_km_local(points)
            entries.append({
                "name": name,
                "class": hw,
                "width_m": WIDTH_BY_CLASS[hw],
                "width_source": "census-§7.3-default",
                "km": round(km, 3),
                "points": points,
            })
    entries.sort(key=lambda e: (e["name"], e["class"], e["points"][0]))
    return entries, km_census_rule


def collect_building_set(nodes, ways, rels):
    """The census buildings mode: footprint bbox centroid inside the core —
    and, since T-310, a footprint that reaches into the core across the east
    edge (`reaches_in_from_east`).

    `pts` stays what it always was — the way's nodes, or every member way's
    nodes concatenated in member order — because `centroid` and `bbox_m`
    derive from it byte-for-byte. (T-303) `rings` keeps the same nodes in
    their ROLES (`outer` / `inner` node-id chains) for the outline: a way is
    one outer ring; a relation's members are its multipolygon rings."""
    blds = []
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        b = t.get("building")
        if not b or b == "no":
            continue
        pts = way_pts(w, nodes)
        if len(pts) < 2:
            continue
        c = bbox_center(pts)
        if in_core(c) or reaches_in_from_east(pts):
            blds.append({"id": f"way/{wid}", "tags": t, "pts": pts, "c": c,
                         "rings": {"outer": [list(w.get("nodes", []))], "inner": []}})
    for rid in sorted(rels):
        r = rels[rid]
        t = r.get("tags") or {}
        b = t.get("building")
        if not b or b == "no":
            continue
        pts = []
        rings = {"outer": [], "inner": []}
        for m in r.get("members", []):
            if m.get("type") == "way" and m.get("ref") in ways:
                pts.extend(way_pts(ways[m["ref"]], nodes))
                role = "inner" if m.get("role") == "inner" else "outer"
                rings[role].append(list(ways[m["ref"]].get("nodes", [])))
        if not pts:
            continue
        c = bbox_center(pts)
        if in_core(c) or reaches_in_from_east(pts):
            blds.append({"id": f"relation/{rid}", "tags": t, "pts": pts, "c": c,
                         "rings": rings})
    return blds


def flt(v):
    try:
        return float(str(v).strip())
    except (TypeError, ValueError):
        return None


# The census §6 class rule (ames_census.py buildings mode, verbatim key set):
# named -> authored-named; unnamed but use-tagged -> semi-tagged; else
# procedural. Applied ONLY to the strips' CSV-less buildings: the T-203 east
# strip (east of CENSUS_V1_EAST), the T-204 south strip (south of
# CENSUS_V2_SOUTH) and the T-205 north strip (north of CENSUS_V3_NORTH — the
# guards are disjoint, an SE-corner building counts in the east strip and an
# NE-corner one in the north strip, the first guard wins).
CENSUS_POI_TAGS = ("amenity", "shop", "leisure", "tourism", "historic",
                   "office", "craft", "healthcare", "man_made")


def census_class_of(tags):
    if (tags.get("name") or "").strip():
        return "authored-named"
    if any(tags.get(k) for k in CENSUS_POI_TAGS):
        return "semi-tagged"
    return "procedural"


# --- building outlines (T-303) ------------------------------------------------
#
# `collect_building_set` hands every building its outline nodes. Until T-303
# the pack kept a north-aligned bounding box of them and nothing else, so
# Friley Hall's two courtyards, the campus L- and U-wings and every house on
# a diagonal street baked as one solid slab. The outline is distilled here,
# into two fields the bake and the runtime only read:
#
#   yaw    radians. The dominant wall direction as Godot's rotation about +Y
#          (x east, z south), normalised to (-pi/4, pi/4], 0.0 within
#          OUTLINE_AXIS_SNAP_DEG of the axes. It rotates the building's
#          LOCAL frame: a part's local (lx, lz) stands at
#              x = cx + lx*cos(yaw) + lz*sin(yaw)
#              z = cz - lx*sin(yaw) + lz*cos(yaw)
#          which is `Basis(Vector3.UP, yaw)` in Godot. `prove_yaw_sign` holds
#          that convention against a hand-derived square and the real stock.
#   parts  disjoint rectangles [cx, cz, w, d] in world metres — the centre,
#          then the extents along the yawed local x and z.
#
# How a shape becomes parts (`outline_parts`): the outline is rotated into the
# yaw frame; its vertex coordinates are clustered with a tolerance; a cell of
# the resulting compressed grid is kept where its midline is at least half
# inside the polygon (multipolygon inner rings are holes); the kept cells are
# merged greedily into maximal rectangles and slivers are dropped. The
# tolerance climbs until a rung fits under OUTLINE_MAX_PARTS rectangles; of
# the rungs measured on the way, the best-fitting one wins. A building whose
# oriented bounding rectangle is at least OUTLINE_FILL_ONE_PART full is
# exactly ONE part — that rectangle — and a small one
# (under OUTLINE_SMALL_M2) needs only OUTLINE_SMALL_FILL.
#
# The fit is measured, never assumed: `outline_error` clips the outline
# against every part (Sutherland–Hodgman, four half-planes — a concave ring
# needs no triangulation) and returns the symmetric difference. `main` prints
# the worst 20 and the median, and refuses a pack whose median is off.

OUTLINE_AXIS_SNAP_DEG = 2.0      # a wall this close to the axes is ON them
OUTLINE_TOL_M = 1.5              # first coordinate-cluster tolerance (m)
OUTLINE_TOL_STEP = 1.25          # the ladder's factor, to OUTLINE_TOL_MAX_M
OUTLINE_TOL_MAX_M = 12.0
OUTLINE_MAX_PARTS = 14
OUTLINE_MAX_PARTS_BIG = 24       # footprints over OUTLINE_BIG_AREA_M2
OUTLINE_BIG_AREA_M2 = 5000.0
OUTLINE_SMALL_M2 = 250.0         # under this: one part while the rectangle holds
## A small building's jags are survey noise (a porch notch, a bay window), so
## its oriented rectangle stands for it — but only while that rectangle is at
## least this full, and only for the UNNAMED filler: the ticket's first rule
## was "under 250 m² is ALWAYS one part", and that drew the L-shaped
## storefronts the town is known by as boxes — B-Bop's 73 % off, State Farm
## 70 %, First National Bank's wedge 85 %. Named buildings always take the
## 0.88 line; an unnamed small building under this one is decomposed like
## any other (about 400 of 7,900; the rest keep one part).
OUTLINE_SMALL_FILL = 0.70
OUTLINE_FILL_ONE_PART = 0.88     # an oriented rectangle this full IS the part
OUTLINE_SLIVER_M = 0.6           # a part thinner than this is dropped (m)
OUTLINE_EQ_M = 0.06              # a part this close to the bbox box is that box
## Hard lines for the fit (symmetric difference over the outline's area). The
## stock's median is a bug net; the named bound is loose on purpose — a park
## shelter is a hexagon and a wedge of a bank stays a wedge, rectangles or
## not — and the worst 20 print every run for the eye.
OUTLINE_ERR_MEDIAN_MAX = 0.10
OUTLINE_ERR_NAMED_MAX = 0.50
## (T-303) The `height = 10 × building:levels` import: 118 buildings, 115 of
## them named, carry a height that is exactly ten metres per tagged level
## (3-storey Morrill Hall says 30 m). That is a bad import, not a survey —
## the pack drops the height and lets the baker's level ladder size the
## building. A `height` this tall (m) is a STACK standing on the building,
## never its roofline: the ISU Power Plant's 100 m. It is sized as a
## STACK_LEVELS-storey block; the stack itself is the power_plant landmark's.
BOGUS_HEIGHT_PER_LEVEL = 10.0
STACK_MIN_HEIGHT_M = 90.0
STACK_LEVELS = 5


def _local_ring(node_ids, nodes):
    """A node-id chain -> [(x, z)] in planar local metres: missing nodes
    skipped, consecutive duplicates dropped, the closing node removed."""
    out = []
    for n in node_ids:
        p = nodes.get(n)
        if p is None:
            continue
        q = to_local_lonlat_free(p)
        if out and math.hypot(q[0] - out[-1][0], q[1] - out[-1][1]) <= 1e-9:
            continue
        out.append(q)
    while len(out) > 1 \
            and math.hypot(out[0][0] - out[-1][0], out[0][1] - out[-1][1]) <= 1e-9:
        out.pop()
    return out


def _ring_area(ring):
    """Signed shoelace area (m²) of a ring given as [(x, z)]."""
    s = 0.0
    for i in range(len(ring)):
        x1, z1 = ring[i]
        x2, z2 = ring[(i + 1) % len(ring)]
        s += x1 * z2 - x2 * z1
    return s * 0.5


def building_rings(b, nodes):
    """(T-303) One building's outline as ([outer rings], [inner rings]) in
    planar local metres. A relation's same-role ways are stitched into
    closed chains first (member order is not chain order). Rings with fewer
    than three nodes or under 1 m² are not walls and are dropped."""
    outers, inners = [], []
    for role, dest in (("outer", outers), ("inner", inners)):
        chains = b.get("rings", {}).get(role, [])
        if len(chains) > 1:
            chains = _stitch_chains(chains)
        for chain in chains:
            ring = _local_ring(chain, nodes)
            if len(ring) >= 3 and abs(_ring_area(ring)) >= 1.0:
                dest.append(ring)
    return outers, inners


def dominant_yaw(rings):
    """The dominant wall direction of `rings`, as the Godot +Y rotation of
    the building's local frame (see the section doc). Every edge votes with
    its length, twice over: the two wall families (theta and theta + 90°)
    are the same direction, so the vote is taken on the circle of a quarter
    turn (four times the edge's own angle). Returns 0.0 within
    OUTLINE_AXIS_SNAP_DEG of the axes."""
    sx = sz = 0.0
    for ring in rings:
        for i in range(len(ring)):
            ax, az = ring[i]
            bx, bz = ring[(i + 1) % len(ring)]
            length = math.hypot(bx - ax, bz - az)
            if length <= 1e-9:
                continue
            alpha = -4.0 * math.atan2(bz - az, bx - ax)
            sx += length * math.cos(alpha)
            sz += length * math.sin(alpha)
    if sx == 0.0 and sz == 0.0:
        return 0.0
    yaw = math.atan2(sz, sx) * 0.25
    if yaw <= -math.pi * 0.25:
        yaw += math.pi * 0.5
    if abs(yaw) < math.radians(OUTLINE_AXIS_SNAP_DEG):
        return 0.0
    return round(yaw, 4)


def _to_frame(ring, yaw):
    """World (x, z) -> the yaw frame (the inverse of the mapping above)."""
    c, s = math.cos(yaw), math.sin(yaw)
    return [(x * c - z * s, x * s + z * c) for x, z in ring]


def from_frame(lx, lz, yaw):
    """A point of the yaw frame -> world (x, z): `Basis(Vector3.UP, yaw)`.
    THE forward mapping — the runtime rotates every part by exactly this."""
    c, s = math.cos(yaw), math.sin(yaw)
    return (lx * c + lz * s, -lx * s + lz * c)


def _cluster_lines(values, tol):
    """Sorted coordinates -> the means of their clusters: consecutive values
    no further than `tol` from their cluster's first value share one line."""
    out = []
    start = total = 0.0
    count = 0
    for v in sorted(values):
        if count and v - start > tol:
            out.append(total / count)
            count = 0
        if not count:
            start = v
            total = 0.0
        total += v
        count += 1
    if count:
        out.append(total / count)
    return out


def _spans_x(ring, z):
    """Where the horizontal line `z` is inside `ring`: [x0, x1] spans."""
    xs = []
    for i in range(len(ring)):
        ax, az = ring[i]
        bx, bz = ring[(i + 1) % len(ring)]
        if (az > z) != (bz > z):
            xs.append(ax + (z - az) * (bx - ax) / (bz - az))
    xs.sort()
    return [(xs[i], xs[i + 1]) for i in range(0, len(xs) - 1, 2)]


def _merge_spans(spans):
    out = []
    for u, v in sorted(spans):
        if out and u <= out[-1][1]:
            if v > out[-1][1]:
                out[-1] = (out[-1][0], v)
        else:
            out.append((u, v))
    return out


def _subtract_spans(spans, holes):
    """`spans` minus `holes` (both merged and sorted)."""
    out = []
    for u, v in spans:
        pieces = [(u, v)]
        for p, q in holes:
            nxt = []
            for r, t in pieces:
                if q <= r or p >= t:
                    nxt.append((r, t))
                    continue
                if p > r:
                    nxt.append((r, p))
                if q < t:
                    nxt.append((q, t))
            pieces = nxt
            if not pieces:
                break
        out.extend(pieces)
    return out


def _region_spans(outers, inners, z):
    """Where `z` is inside the building: inside an outer ring, out of every
    inner one (the multipolygon holes)."""
    inside = _merge_spans([s for ring in outers for s in _spans_x(ring, z)])
    holes = _merge_spans([s for ring in inners for s in _spans_x(ring, z)])
    return _subtract_spans(inside, holes) if holes else inside


def _grid_rects(grid):
    """Every all-True rectangle of a boolean grid, greedy: the largest first
    (the squarer one on a tie), its cells cleared, until none is left. The
    rectangles never overlap and together they are exactly the kept cells.
    Returns [(top, left, rows, cols)]."""
    out = []
    n_rows, n_cols = len(grid), len(grid[0])
    while True:
        heights = [0] * n_cols
        best = None
        best_key = (0, 0)
        for i in range(n_rows):
            row = grid[i]
            for j in range(n_cols):
                heights[j] = heights[j] + 1 if row[j] else 0
            ## The largest rectangle whose bottom row is i: every bar of the
            ## running histogram, popped at the first shorter bar to its right.
            stack = []
            for j in range(n_cols + 1):
                h = heights[j] if j < n_cols else 0
                left = j
                while stack and stack[-1][1] >= h:
                    start, bar = stack.pop()
                    key = (bar * (j - start), min(bar, j - start))
                    if key > best_key:
                        best_key = key
                        best = (i - bar + 1, start, bar, j - start)
                    left = start
                if h > 0 and (not stack or stack[-1][1] < h):
                    stack.append((left, h))
        if best is None:
            return out
        top, left, rows, cols = best
        out.append(best)
        for i in range(top, top + rows):
            row = grid[i]
            for j in range(left, left + cols):
                row[j] = False


def _cells(outers, inners, xs, zs):
    """The compressed grid: a cell is kept where its midline is at least half
    inside the building."""
    grid = []
    for j in range(len(zs) - 1):
        spans = _region_spans(outers, inners, (zs[j] + zs[j + 1]) * 0.5)
        row = [False] * (len(xs) - 1)
        for i in range(len(xs) - 1):
            xa, xb = xs[i], xs[i + 1]
            cover = 0.0
            for u, v in spans:
                lo = u if u > xa else xa
                hi = v if v < xb else xb
                if hi > lo:
                    cover += hi - lo
            row[i] = cover * 2.0 >= xb - xa
        grid.append(row)
    return grid


def outline_parts(outers, inners, yaw, area, named):
    """(T-303) The parts of one outline, as (xa, za, xb, zb) rectangles of
    the yaw frame, largest first. Returns (rectangles, tolerance used).
    `named` marks one of the authored buildings — the likeness bar, which
    gets no small-building allowance."""
    fr_out = [_to_frame(r, yaw) for r in outers]
    fr_in = [_to_frame(r, yaw) for r in inners]
    xs_all = [p[0] for r in fr_out + fr_in for p in r]
    zs_all = [p[1] for r in fr_out + fr_in for p in r]
    obb = (min(xs_all), min(zs_all), max(xs_all), max(zs_all))
    obb_area = (obb[2] - obb[0]) * (obb[3] - obb[1])
    ## One part: a rectangle this full is a rectangle — and an unnamed small
    ## building's is allowed to be less full before its jags count as walls.
    if obb_area > 0.0:
        fill = area / obb_area
        if fill >= OUTLINE_FILL_ONE_PART \
                or (not named and area < OUTLINE_SMALL_M2 and fill >= OUTLINE_SMALL_FILL):
            return [obb], 0.0
    limit = OUTLINE_MAX_PARTS_BIG if area > OUTLINE_BIG_AREA_M2 else OUTLINE_MAX_PARTS
    ## The tolerance climbs until a rung fits the part limit; every rung
    ## measured on the way is kept, and the best-fitting one wins (a coarser
    ## grid can merge two wings a finer one split, and so fit better).
    best = None
    tol = OUTLINE_TOL_M
    while True:
        xs = _cluster_lines(xs_all, tol)
        zs = _cluster_lines(zs_all, tol)
        rects = []
        if len(xs) >= 2 and len(zs) >= 2:
            for top, left, rows, cols in _grid_rects(_cells(fr_out, fr_in, xs, zs)):
                xa, xb = xs[left], xs[left + cols]
                za, zb = zs[top], zs[top + rows]
                if min(xb - xa, zb - za) >= OUTLINE_SLIVER_M:
                    rects.append((xa, za, xb, zb))
        rects.sort(key=lambda r: (-(r[2] - r[0]) * (r[3] - r[1]), r[0], r[1]))
        if len(rects) > limit:
            rects = rects[:limit]
        err, _ = outline_error(outers, inners, yaw, rects)
        if best is None or err < best[0]:
            best = (err, rects, tol)
        if len(rects) <= limit or tol >= OUTLINE_TOL_MAX_M:
            return best[1], best[2]
        tol = min(OUTLINE_TOL_MAX_M, tol * OUTLINE_TOL_STEP)


def _clip_rect(ring, xa, za, xb, zb):
    """`ring` clipped to the axis-aligned rectangle (Sutherland–Hodgman
    against its four half-planes). A concave ring comes back with bridges
    along the clip lines; they run both ways, so its area stays right."""
    poly = list(ring)

    def clip(poly, inside, axis, value):
        out = []
        n = len(poly)
        for i in range(n):
            a = poly[i]
            b = poly[(i + 1) % n]
            ia, ib = inside(a), inside(b)
            if ia:
                out.append(a)
            if ia != ib:
                t = (value - a[axis]) / (b[axis] - a[axis])
                out.append((a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])))
        return out

    poly = clip(poly, lambda q: q[0] >= xa, 0, xa)
    poly = clip(poly, lambda q: q[0] <= xb, 0, xb)
    poly = clip(poly, lambda q: q[1] >= za, 1, za)
    poly = clip(poly, lambda q: q[1] <= zb, 1, zb)
    return poly


def outline_error(outers, inners, yaw, rects):
    """(symmetric difference m², outline m²) between the outline and the
    yaw-frame rectangles `rects` — the parts as the runtime will draw them."""
    inside = 0.0
    parts = 0.0
    for xa, za, xb, zb in rects:
        parts += (xb - xa) * (zb - za)
        for ring in outers:
            inside += abs(_ring_area(_clip_rect(_to_frame(ring, yaw), xa, za, xb, zb)))
        for ring in inners:
            inside -= abs(_ring_area(_clip_rect(_to_frame(ring, yaw), xa, za, xb, zb)))
    area = sum(abs(_ring_area(r)) for r in outers) - sum(abs(_ring_area(r)) for r in inners)
    return area + parts - 2.0 * inside, area


def _outline_has(x, z, ring):
    """TRUE when (x, z) is inside `ring` (even-odd ray crossing)."""
    inside = False
    n = len(ring)
    for i in range(n):
        ax, az = ring[i]
        bx, bz = ring[(i + 1) % n]
        if (az > z) != (bz > z) and x < (bx - ax) * (z - az) / (bz - az) + ax:
            inside = not inside
    return inside


def _ring_gap(x, z, ring):
    """Distance from (x, z) to the nearest edge of `ring` (m)."""
    best = float("inf")
    n = len(ring)
    for i in range(n):
        ax, az = ring[i]
        bx, bz = ring[(i + 1) % n]
        dx, dz = bx - ax, bz - az
        l2 = dx * dx + dz * dz
        t = 0.0 if l2 <= 1e-12 else max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / l2))
        best = min(best, math.hypot(x - (ax + t * dx), z - (az + t * dz)))
    return best


def _on_outline(x, z, outers, inners, slack):
    """TRUE when (x, z) is inside the building — in an outer ring, out of
    every inner one — or within `slack` metres of one of its walls."""
    if any(_outline_has(x, z, r) for r in inners):
        return False
    if any(_outline_has(x, z, r) for r in outers):
        return True
    return min(_ring_gap(x, z, r) for r in outers + inners) <= slack


def prove_yaw_sign(samples):
    """(T-303) The yaw SIGN proof, in two legs. (1) A hand-derived case: a
    square whose street wall runs 30° north of east. A point one metre along
    that wall sits at (cos 30°, -sin 30°) — x east, z south — and the Godot
    mapping puts local +x there only when yaw is +30°. (2) The real stock:
    every rotated building's parts are sampled and pushed through THE
    forward mapping (`from_frame`, the formula the runtime's Basis applies);
    the samples must land on the building. The same count under a negated
    yaw is the control — a flipped sign misses the walls. Returns (proofs,
    failures); `failures` non-empty fails the distill."""
    proofs = []
    bad = []
    # (1) the hand-derived square: corners in wall order, 30° north of east.
    a, b = math.cos(math.radians(30.0)), math.sin(math.radians(30.0))
    square = [(0.0, 0.0), (10.0 * a, -10.0 * b),
              (10.0 * a + 6.0 * b, -10.0 * b + 6.0 * a), (6.0 * b, 6.0 * a)]
    got = dominant_yaw([square])
    if abs(got - math.radians(30.0)) > 0.00051:
        bad.append("yaw sign: a wall 30° north of east reads %.4f rad, want +pi/6" % got)
    proofs.append("hand-derived square (wall 30° N of E) -> yaw %+.4f rad (want +0.5236)" % got)

    # (2) the real rotated stock: sample each part's area, push the samples
    # through THE forward mapping, and count how many stand on the building.
    n_rot = 0
    hit = total = ctrl_hit = 0
    shown = None
    for s in samples:
        if s["yaw"] == 0.0:
            continue
        n_rot += 1
        for xa, za, xb, zb in s["rects"]:
            for i in range(5):
                for j in range(5):
                    lx = xa + (xb - xa) * (i + 0.5) / 5.0
                    lz = za + (zb - za) * (j + 0.5) / 5.0
                    wx, wz = from_frame(lx, lz, s["yaw"])
                    cx, cz = from_frame(lx, lz, -s["yaw"])
                    total += 1
                    if _on_outline(wx, wz, s["outers"], s["inners"], 0.25):
                        hit += 1
                    if _on_outline(cx, cz, s["outers"], s["inners"], 0.25):
                        ctrl_hit += 1
        if shown is None and 0.2 < abs(s["yaw"]) < 1.3 and s["area"] > 400.0:
            shown = s
    if n_rot and (hit < 0.75 * total or ctrl_hit > hit // 2):
        bad.append("yaw sign: %d of %d part samples stand on their building under +yaw, "
                   "%d under -yaw (want >= 75%%, the control under half of that)"
                   % (hit, total, ctrl_hit))
    proofs.append("%d rotated buildings: %.1f%% of the parts' area lies on its "
                  "building under the Godot mapping (%.1f%% under a negated yaw, "
                  "the control)"
                  % (n_rot, 100.0 * hit / max(total, 1), 100.0 * ctrl_hit / max(total, 1)))
    if shown is not None:
        first = shown["rects"][0]
        wx, wz = from_frame((first[0] + first[2]) * 0.5, (first[1] + first[3]) * 0.5,
                            shown["yaw"])
        proofs.append("known rotated building: %s (%s) yaw %+.4f rad, largest part "
                      "%.1f x %.1f m at (%.1f, %.1f)" % (
                          shown["id"], shown["name"] or "unnamed", shown["yaw"],
                          first[2] - first[0], first[3] - first[1], wx, wz))
    return proofs, bad


def distill_outline(b, nodes):
    """(T-303) One building's pack fields and fit: {"yaw", "parts", "err",
    "area", "n"} or None when the outline has no wall to read (the building
    then keeps its bounding box alone, as before this ticket)."""
    outers, inners = building_rings(b, nodes)
    if not outers:
        return None
    area = sum(abs(_ring_area(r)) for r in outers) - sum(abs(_ring_area(r)) for r in inners)
    if area <= 0.0:
        return None
    yaw = dominant_yaw(outers)
    rects, tol = outline_parts(outers, inners, yaw, area,
                               bool((b["tags"].get("name") or "").strip()))
    if not rects:
        return None
    err, _ = outline_error(outers, inners, yaw, rects)
    parts = []
    for xa, za, xb, zb in rects:
        cx, cz = from_frame((xa + xb) * 0.5, (za + zb) * 0.5, yaw)
        parts.append([round(cx, 2), round(cz, 2), round(xb - xa, 2), round(zb - za, 2)])
    return {"yaw": yaw, "parts": parts, "err": err / area, "area": area,
            "n": len(rects), "tol": tol, "outers": outers, "inners": inners,
            "rects": rects}


def build_buildings(blds, authored_csv, nodes, facts):
    entries = []
    missing_csv = []
    strip_n = {"authored-named": 0, "semi-tagged": 0, "procedural": 0}
    south_n = {"authored-named": 0, "semi-tagged": 0, "procedural": 0}
    north_n = {"authored-named": 0, "semi-tagged": 0, "procedural": 0}
    outlines = [] ## (T-303) the fit record of every building that has an outline
    for b in sorted(blds, key=lambda x: x["id"]):
        row = authored_csv.get(b["id"])
        t = b["tags"]
        name = (t.get("name") or "").strip()
        if row is None:
            # The strips: the census CSV classified the v1 core only, and
            # every building OUTSIDE its window rides the census's OWN §6
            # rule, applied mechanically — named -> authored-named, unnamed
            # + POI tag -> semi-tagged, else procedural. East of the v1 edge
            # = the T-203 east strip; south of the v2 south edge = the T-204
            # south strip; north of the v3 north edge = the T-205 north
            # strip (disjoint: the east guard wins an SE-corner building,
            # the north guard an NE-corner one). The authored set stays
            # CLOSED: no hand curation ever happens here — a CSV-less
            # building inside ALL edges is census-window drift and
            # hard-fails.
            if b["c"][0] > CENSUS_V1_EAST:
                census_class = census_class_of(t)
                strip_n[census_class] += 1
            elif b["c"][1] < CENSUS_V2_SOUTH:
                census_class = census_class_of(t)
                south_n[census_class] += 1
            elif b["c"][1] > CENSUS_V3_NORTH:
                census_class = census_class_of(t)
                north_n[census_class] += 1
            else:
                missing_csv.append(b["id"])
                continue
        else:
            census_class = row["class"]
        dims = bbox_dims_m(b["pts"])
        x, z = to_local(*b["c"])
        levels = flt(t.get("building:levels"))
        height_m = flt(t.get("height"))
        height_src = None
        # (T-303) A height of exactly ten metres per tagged level is the
        # bogus import, not a survey: drop it, the level ladder sizes the
        # building. A stack's tag sizes a five-storey block instead.
        if height_m is not None and levels is not None \
                and abs(height_m - BOGUS_HEIGHT_PER_LEVEL * levels) <= 0.01:
            height_src = "levels"
            if height_m >= STACK_MIN_HEIGHT_M:
                levels = float(STACK_LEVELS)
            height_m = None
        entry = {
            "id": b["id"],
            "name": name if name else None,
            "class": "authored" if census_class == "authored-named" else "procedural",
            "census_class": census_class,
            "levels": levels,
            "height_m": height_m,
        }
        if height_src is not None:
            entry["height_src"] = height_src
        entry.update({
            "centroid": [x, z],
            "bbox_m": [round(dims[0], 1), round(dims[1], 1)],
            "wgs84": [round(b["c"][0], 6), round(b["c"][1], 6)],
        })
        # (T-303) the outline. `parts` is omitted when it IS the bounding
        # box — one axis-aligned rectangle the size of bbox_m at the
        # centroid — which is most of the town: the bake draws that box
        # either way, and the pack stays the size it was.
        o = distill_outline(b, nodes)
        if o is not None:
            if o["yaw"] != 0.0:
                entry["yaw"] = o["yaw"]
            one = o["n"] == 1 and o["yaw"] == 0.0
            if one:
                px, pz, pw, pd = o["parts"][0]
                one = abs(px - x) <= OUTLINE_EQ_M * 0.5 and abs(pz - z) <= OUTLINE_EQ_M * 0.5 \
                    and abs(pw - entry["bbox_m"][0]) <= OUTLINE_EQ_M \
                    and abs(pd - entry["bbox_m"][1]) <= OUTLINE_EQ_M
            if not one:
                entry["parts"] = o["parts"]
            outlines.append({
                "id": b["id"], "name": name, "class": entry["class"], "err": o["err"],
                "area": o["area"], "n": o["n"], "yaw": o["yaw"], "tol": o["tol"],
                "implicit": one, "outers": o["outers"], "inners": o["inners"],
                "rects": o["rects"],
            })
        if facts:
            apply_facts(entry, facts.get(b["id"]))
        entries.append(entry)
    return entries, missing_csv, strip_n, south_n, north_n, outlines


# --- building facts (T-303) ---------------------------------------------------


def load_facts(path=FACTS_CSV):
    """(T-303) `tools/ames_building_facts.csv` -> {id: row}, or {} when the
    file is absent (every fact field then stays off the pack). The header
    must be FACTS_FIELDS exactly; a malformed value fails the distill naming
    its row, so a typo can never quietly override a building's height."""
    if not os.path.isfile(path):
        return {}
    facts = {}
    with open(path, encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        if reader.fieldnames != FACTS_FIELDS:
            raise SystemExit(f"{path}: header {reader.fieldnames} is not {FACTS_FIELDS}")
        for n, row in enumerate(reader, 2):
            bid = (row.get("id") or "").strip()
            if not re.match(r"^(way|relation|node)/\d+$", bid):
                raise SystemExit(f"{path}:{n}: id {bid!r} is not an OSM id")
            if bid in facts:
                raise SystemExit(f"{path}:{n}: duplicate id {bid}")
            fact = {}
            storeys = (row.get("storeys") or "").strip()
            height = (row.get("height_m") or "").strip()
            if storeys and not re.match(r"^\d+$", storeys):
                raise SystemExit(f"{path}:{n}: storeys {storeys!r} is not a whole number")
            if storeys:
                fact["storeys"] = int(storeys)
            fact["height_m"] = flt(height) if height else None
            if height and fact["height_m"] is None:
                raise SystemExit(f"{path}:{n}: height_m {height!r} is not a number")
            for col, key in (("wall_hex", "wall"), ("trim_hex", "trim"), ("roof_hex", "roof")):
                hx = (row.get(col) or "").strip().lstrip("#")
                if hx and not re.match(r"^[0-9A-Fa-f]{6}$", hx):
                    raise SystemExit(f"{path}:{n}: {col} {row.get(col)!r} is not RRGGBB")
                if hx:
                    fact[key] = "#" + hx.lower()
            windows = (row.get("window_style") or "").strip()
            if windows:
                fact["windows"] = windows
            ## `guess` rows are judgement, not sources: they still override
            ## the district defaults, but the pack's height_src says so.
            fact["guess"] = (row.get("confidence") or "").strip().lower() not in FACTS_SOURCED
            facts[bid] = fact
    return facts


def apply_facts(entry, fact):
    """(T-303) One facts row onto one building entry, in place. A row is
    consulted only when its id is in the pack. `height_m` (a surveyed
    height) wins; a `storeys` alone sends the building up the baker's level
    ladder. `height_src` is "facts" for a sourced row and "facts:guess" for
    a guess row, which never replaces a mapped height. Nothing absent on the
    row is touched."""
    if fact is None:
        return entry
    src = "facts:guess" if fact.get("guess") else "facts"
    if fact.get("guess") and entry.get("height_m") is not None:
        pass  # A mapped height beats a guess.
    elif fact.get("height_m") is not None:
        entry["height_m"] = fact["height_m"]
        entry["height_src"] = src
    elif "storeys" in fact:
        entry["height_m"] = None
        entry["height_src"] = "levels"
    if "storeys" in fact:
        entry["levels"] = float(fact["storeys"])
    for key in ("wall", "trim", "roof", "windows"):
        if key in fact:
            entry[key] = fact[key]
    return entry


def facts_selfcheck(facts, buildings):
    """(T-303) The join, on a fixture and on the real file when there is one.
    Returns (notes, failures)."""
    bad = []
    base = {"id": "way/1", "levels": 3.0, "height_m": None, "height_src": "levels"}
    got = apply_facts(dict(base), {"storeys": 4, "height_m": 15.5, "wall": "#aa0000",
                                   "trim": "#00ff00", "roof": "#0000ff", "windows": "ribbon",
                                   "guess": False})
    if got != dict(base, levels=4.0, height_m=15.5, height_src="facts", wall="#aa0000",
                   trim="#00ff00", roof="#0000ff", windows="ribbon"):
        bad.append("facts fixture: a full sourced row did not override every field: %s" % got)
    got = apply_facts(dict(base), {"storeys": 4, "height_m": 15.5, "guess": True})
    if got != dict(base, levels=4.0, height_m=15.5, height_src="facts:guess"):
        bad.append("facts fixture: a guess row did not mark height_src: %s" % got)
    tagged = dict(base, height_m=7.0, height_src="osm")
    got = apply_facts(dict(tagged), {"height_m": 8.0, "guess": True})
    if got != tagged:
        bad.append("facts fixture: a guess replaced a mapped height: %s" % got)
    got = apply_facts(dict(base), {"storeys": 2, "guess": True})
    if got != dict(base, levels=2.0, height_m=None, height_src="levels"):
        bad.append("facts fixture: storeys alone did not take the level ladder: %s" % got)
    got = apply_facts(dict(base), None)
    if got != base:
        bad.append("facts fixture: a missing row changed the building: %s" % got)
    notes = ["facts fixture: a sourced row, a guess row, a storeys-only row and a "
             "missing row behave"]
    if facts:
        ids = {b["id"] for b in buildings}
        stray = sorted(set(facts) - ids)
        if stray:
            bad.append("facts rows name %d building(s) outside the pack: %s"
                       % (len(stray), stray[:5]))
        joined = sum(1 for b in buildings if b["id"] in facts)
        guesses = sum(1 for f in facts.values() if f.get("guess"))
        notes.append("facts file: %d row(s), %d joined to the pack (%d guesses, "
                     "height_src facts:guess)" % (len(facts), joined, guesses))
    else:
        notes.append("facts file: absent (tools/ames_building_facts.csv) — no fact fields")
    return notes, bad


def outline_report(outlines):
    """(T-303) The fit of the distilled outlines: [note, ...] for the distill's
    log — the median and worst 20 (named buildings first, they are the
    likeness bar) — plus the same numbers as failures when a hard line is
    crossed."""
    bad = []
    if not outlines:
        return ["outlines: none"], ["outlines: no building kept an outline"]
    ratios = sorted(o["err"] for o in outlines)
    median = ratios[len(ratios) // 2]
    named = [o for o in outlines if o["name"]]
    named_median = sorted(o["err"] for o in named)[len(named) // 2]
    rotated = sum(1 for o in outlines if o["yaw"] != 0.0)
    multi = sum(1 for o in outlines if o["n"] > 1)
    implicit = sum(1 for o in outlines if o["implicit"])
    notes = [
        "outlines: %d buildings (median fit error %.1f%%, named %.1f%%); "
        "%d rotated (yaw != 0), %d with several parts, %d drawn as their own bbox"
        % (len(outlines), median * 100.0, named_median * 100.0, rotated, multi, implicit),
    ]
    worst = sorted(outlines, key=lambda o: (-o["err"], o["id"]))
    worst_named = sorted(named, key=lambda o: (-o["err"], o["id"]))[:10]
    shown = []
    for o in worst_named:
        shown.append(o)
    for o in worst:
        if len(shown) >= 20:
            break
        if o not in shown:
            shown.append(o)
    for o in shown:
        notes.append("  fit %5.1f%%  %s  %s  %d part(s) yaw %+.3f tol %.1f  %.0f m2"
                     % (o["err"] * 100.0, o["id"], o["name"] or "(unnamed)",
                        o["n"], o["yaw"], o["tol"], o["area"]))
    if median > OUTLINE_ERR_MEDIAN_MAX:
        bad.append("outlines: median fit error %.1f%% is past %.0f%%"
                   % (median * 100.0, OUTLINE_ERR_MEDIAN_MAX * 100.0))
    for o in named:
        if o["err"] > OUTLINE_ERR_NAMED_MAX:
            bad.append("outlines: %s (%s) fits its outline %.1f%% off (max %.0f%%)"
                       % (o["id"], o["name"], o["err"] * 100.0,
                          OUTLINE_ERR_NAMED_MAX * 100.0))
    return notes, bad


CREEK_PIPE_MIN_M = 50.0  # A piped creek at least this long is not drawn.


def build_water(nodes, ways, rels):
    out = []
    # Lake LaVerne — relation 3329428, two chained outer ways (SUMMARY §7).
    for rid in sorted(rels):
        r = rels[rid]
        t = r.get("tags") or {}
        if rid != 3329428 and "laverne" not in (t.get("name") or "").lower():
            continue
        pts = []
        for m in r.get("members", []):
            if m.get("type") == "way" and m.get("ref") in ways:
                pts.extend(way_pts(ways[m["ref"]], nodes))
        area = shoelace_m2(pts)
        if not (10800.0 <= area <= 11300.0):  # V-12 settled 11,050 m²
            raise SystemExit(f"Lake LaVerne ring area out of band: {area:.0f} m2")
        cx, cz = to_local(*bbox_center(pts))
        out.append({
            "kind": "lake",
            "name": t.get("name") or "Lake LaVerne",
            "polygon": poly_local(pts),
            "area_m2": round(area),
            "bbox_m": [round(v, 1) for v in bbox_dims_m(pts)],
            "center": [cx, cz],
            "wgs84": [round(bbox_center(pts)[0], 6), round(bbox_center(pts)[1], 6)],
        })
        break
    # Named water bodies (T-205): every NAMED natural=water CLOSED way whose
    # bbox center sits in core and whose area clears 1 ha joins as a lake
    # entry. This is the north-Ames rule the twin-quarry-lake read needs:
    # Ada Hayden Lake (way/44802137, 52.1 ha over a 860 × 1125 m bbox — ONE
    # closed ring tracing both quarry lobes around the isthmus pinch) and
    # Arnold Lake (way/50107227, 2.0 ha farm pond at the park's SW). LaVerne
    # predates the rule (admitted above, by relation) and its own shoreline
    # ways are unnamed, so the two rules are disjoint. The lake ways'
    # `bank` field carries the shore character the survey's cluster note
    # gives ("flat quarry-banked shoreline", IMAGE_INDEX nature notes):
    # Ada Hayden = "quarry" (the bake paints its shore band pale gravel),
    # everything else the default mown shore.
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        if t.get("natural") != "water":
            continue
        name = (t.get("name") or "").strip()
        if not name:
            continue
        pts = way_pts(w, nodes)
        if not is_closed(pts):
            continue
        c = bbox_center(pts)
        if not in_core(c):
            continue
        area = shoelace_m2(ring_of(pts))
        if area < 10000.0:
            continue
        cx, cz = to_local(*c)
        out.append({
            "kind": "lake",
            "name": name,
            "bank": "quarry" if "hayden" in name.lower() else None,
            "polygon": poly_local(ring_of(pts)),
            "area_m2": round(area),
            "bbox_m": [round(v, 1) for v in bbox_dims_m(pts)],
            "center": [cx, cz],
            "wgs84": [round(c[0], 6), round(c[1], 6)],
        })
    # The named lakes join AFTER LaVerne (biggest first): the v3 list order
    # is load-bearing — the swan/gate consumers read the FIRST lake entry as
    # Lake LaVerne, so LaVerne keeps index 0 exactly as the v1/v2/v3 packs
    # carried it.
    named_lakes = [e for e in out if e.get("name") != "Lake LaVerne"]
    laverne = [e for e in out if e.get("name") == "Lake LaVerne"]
    named_lakes.sort(key=lambda e: -e["area_m2"])
    out = laverne + named_lakes
    # College / Ioway Creek centerlines (mapped waterway lines, in core).
    for creek in ("College Creek", "Ioway Creek"):
        runs = []
        km = 0.0
        for wid in sorted(ways):
            w = ways[wid]
            t = w.get("tags") or {}
            if t.get("name") != creek or not t.get("waterway"):
                continue
            segs = segs_in_bbox(way_pts(w, nodes))
            if not segs:
                continue
            # A long pipe shows no water. Short ones stay: the road over them
            # hides the ribbon, and the creek keeps reading as one line.
            if t.get("tunnel") and sum(seg_len_m(p, q) for p, q in segs) >= CREEK_PIPE_MIN_M:
                continue
            for a, b in segs:
                km += seg_len_m(a, b)
            for run in runs_from_segments(segs):
                points = poly_local(run)
                if polyline_km_local(points) > 0.005:  # drop sub-5 m slivers
                    runs.append(points)
        runs.sort(key=lambda p: (p[0], p[-1]))
        out.append({
            "kind": "creek",
            "name": creek,
            "centerlines": runs,
            "width_m": 6.0,
            "width_source": "default",
            "in_core_km": round(km / 1000.0, 2),
        })
    # (T-236) The creeks list stays hard-coded on purpose: every entry that
    # carries `centerlines` gets the T-176 crumb ring (ames_world.gd
    # `_add_ground_rings`), so "every named stream" is a bread-economy
    # change (Worrell + Clear Creek measured at <= 768 spots), not a
    # worldbuilding one. The river joins last, AFTER the creeks, as a bank
    # polygon with no centerlines at all.
    out.extend(build_rivers(nodes, ways, rels))
    return out


def _stitch_chains(id_lists):
    """Join node-id polylines sharing an endpoint until stable.

    A multipolygon's outer ways arrive in relation-member order, not chain
    order; returns the open chains (a closed outer ring comes back closed).
    """
    chains = [list(c) for c in id_lists if len(c) >= 2]
    changed = True
    while changed:
        changed = False
        for i in range(len(chains)):
            for j in range(i + 1, len(chains)):
                a, b = chains[i], chains[j]
                if a[-1] == b[0]:
                    a.extend(b[1:])
                elif a[-1] == b[-1]:
                    a.extend(reversed(b[1:]))
                elif a[0] == b[-1]:
                    a[:0] = b[:-1]
                elif a[0] == b[0]:
                    a[:0] = list(reversed(b))[:-1]
                else:
                    continue
                chains.pop(j)
                changed = True
                break
            if changed:
                break
    return chains


def _clip_chain_to_core(pts):
    """The in-core pieces of one lon/lat polyline.

    Per-segment parametric clip against the core rectangle; every cut point
    sits ON the bbox edge, so a ring closed along the pieces' first and last
    segments ends exactly where the bake ends.
    """
    w, s, e, n = CORE
    pieces, cur = [], []
    for a, b in zip(pts, pts[1:]):
        ax, ay = a
        dx, dy = b[0] - ax, b[1] - ay
        t0, t1 = 0.0, 1.0
        dead = False
        for a0, d, lo, hi in ((ax, dx, w, e), (ay, dy, s, n)):
            if d > 0:
                t0 = max(t0, (lo - a0) / d)
                t1 = min(t1, (hi - a0) / d)
            elif d < 0:
                t0 = max(t0, (hi - a0) / d)
                t1 = min(t1, (lo - a0) / d)
            elif a0 < lo or a0 > hi:
                dead = True
        if dead or t0 > t1:
            if cur:
                pieces.append(cur)
                cur = []
            continue
        pa = (ax + dx * t0, ay + dy * t0)
        pb = (ax + dx * t1, ay + dy * t1)
        if not cur:
            cur.append(pa)
        cur.append(pb)
    if cur:
        pieces.append(cur)
    return pieces


RIVER_BANK_MIN_KM = 1.0   # the reach: a bank piece shorter than this is not the river's course
RIVER_CAP_MAX_M = 250.0   # the two ring caps on the box edge (36 m / 51 m at landing)
RIVER_AREA_HA = (10.0, 22.0)  # the mapped reach's band (14.7 ha at landing)


def build_rivers(nodes, ways, rels):
    """The named rivers (T-236) — a MAPPED BANK POLYGON, never a ribbon.

    The South Skunk River is relation 1782893 (`natural=water` +
    `water=river`): the closed-way lake rule cannot see it (it is a
    relation, and not a lake), so no width is ever estimated — the width is
    the mapped banks'. The extract carries 7 of the relation's 22 outer
    ways: both banks, complete, across the whole in-core reach (the Skunk
    enters and leaves through the core's EAST edge on a 4.9 km westward
    loop). Each bank chain is clipped to core; the two pieces close into one
    ring whose first and last segments are the caps on the box edge.
    """
    out = []
    for rid in sorted(rels):
        t = rels[rid].get("tags") or {}
        name = (t.get("name") or "").strip()
        if t.get("natural") != "water" or t.get("water") != "river" or not name:
            continue
        id_lists = [[n for n in ways[m["ref"]].get("nodes", [])]
                    for m in rels[rid].get("members", [])
                    if m.get("type") == "way" and m.get("role") in ("outer", "")
                    and m["ref"] in ways]
        banks = []
        for chain in _stitch_chains(id_lists):
            pts = [nodes[n] for n in chain if n in nodes]
            for piece in _clip_chain_to_core(pts):
                local = poly_local(piece)
                km = polyline_km_local(local)
                if km >= RIVER_BANK_MIN_KM:
                    banks.append((km, piece))
        if len(banks) != 2:
            raise SystemExit(
                f"{name} (relation {rid}): {len(banks)} in-core banks, need 2 "
                f"— the extract's outer ways no longer chain into both banks")
        (km_a, a), (km_b, b) = banks
        la = poly_local(a)
        lb = poly_local(b)

        def _gap(p, q):
            return math.hypot(p[0] - q[0], p[1] - q[1])

        # Ring = bank A, then bank B running BACK (its start beside A's end).
        if _gap(la[-1], lb[0]) + _gap(lb[-1], la[0]) > _gap(la[-1], lb[-1]) + _gap(lb[0], la[0]):
            b = list(reversed(b))
            lb = list(reversed(lb))
        caps = (_gap(la[-1], lb[0]), _gap(lb[-1], la[0]))
        if max(caps) > RIVER_CAP_MAX_M:
            raise SystemExit(
                f"{name} (relation {rid}): bank ends {max(caps):.0f} m apart — "
                f"the banks do not meet on the core edge")
        ring = list(a) + list(b)
        area = shoelace_m2(ring)
        if not (RIVER_AREA_HA[0] * 1e4 <= area <= RIVER_AREA_HA[1] * 1e4):
            raise SystemExit(
                f"{name} (relation {rid}): in-core area {area / 1e4:.1f} ha "
                f"outside the band {RIVER_AREA_HA}")
        # The mapped waterway line of the same name is the independent
        # cross-check: its in-core length (the census segment rule) must
        # agree with the banks' mean, and it supplies `in_core_km`.
        line_km = 0.0
        for wid in sorted(ways):
            wt = ways[wid].get("tags") or {}
            if wt.get("waterway") != "river" or wt.get("name") != name:
                continue
            line_km += sum(seg_len_m(p, q)
                           for p, q in segs_in_bbox(way_pts(ways[wid], nodes)))
        bank_m = (km_a + km_b) * 500.0  # the banks' mean, in metres
        if line_km <= 0.0:
            raise SystemExit(f"{name}: no named waterway=river line to cross-check")
        if abs(line_km - bank_m) > 0.25 * bank_m:
            raise SystemExit(
                f"{name}: centerline {line_km / 1000.0:.2f} km vs banks "
                f"{bank_m / 1000.0:.2f} km — the mapped line and polygon disagree")
        # Bank-to-bank width samples: every A vertex's nearest B point.
        widths = []
        for p in la:
            best = None
            for q0, q1 in zip(lb, lb[1:]):
                ex, ez = q1[0] - q0[0], q1[1] - q0[1]
                den = ex * ex + ez * ez
                u = 0.0 if den == 0 else max(0.0, min(1.0, ((p[0] - q0[0]) * ex + (p[1] - q0[1]) * ez) / den))
                d = math.hypot(q0[0] + u * ex - p[0], q0[1] + u * ez - p[1])
                if best is None or d < best:
                    best = d
            widths.append(best)
        widths.sort()
        cx, cz = to_local(*bbox_center(ring))
        out.append({
            "kind": "river",
            "name": name,
            "bank": "river",
            "polygon": poly_local(ring),
            "area_m2": round(area),
            "bbox_m": [round(v, 1) for v in bbox_dims_m(ring)],
            "center": [cx, cz],
            "wgs84": [round(bbox_center(ring)[0], 6), round(bbox_center(ring)[1], 6)],
            "in_core_km": round(line_km / 1000.0, 2),
            "width_m": round(widths[len(widths) // 2], 1),
            "width_range_m": [round(widths[0], 1), round(widths[-1], 1)],
            "width_source": f"mapped banks (relation/{rid}); the median is "
                            f"bank-to-bank over {len(widths)} bank vertices",
            "source_relation": rid,
        })
    return out


def build_rail(nodes, ways):
    """UP Clinton Sub main line + every other live rail track (T-232) + every
    vehicular road crossing (census §5b)."""
    main_runs = []
    branch_runs = []
    km = 0.0
    rail_segs = []
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        # census §5b crossing scan covers rail/light_rail/tram/abandoned/disused
        if t.get("railway") not in ("rail", "light_rail", "tram", "abandoned",
                                    "disused"):
            continue
        is_main = (t.get("railway") == "rail"
                   and t.get("usage") == "main"
                   and not t.get("service")
                   and "clinton" in (t.get("name") or t.get("operator") or "").lower())
        segs = segs_in_bbox(way_pts(w, nodes))
        if not segs:
            continue
        rail_segs.extend((a, b, t) for a, b in segs)
        if is_main:
            for a, b in segs:
                km += seg_len_m(a, b)
            for run in runs_from_segments(segs):
                points = poly_local(run)
                if polyline_km_local(points) > 0.005:
                    main_runs.append(points)
        elif t.get("railway") == "rail":
            # (T-232) Every other track that is still RAIL — the Jewell
            # Subdivision branch and the unnamed spurs — distils into its own
            # key, in the main line's run format. The bake draws ballast and
            # ties over BOTH lists, so the branch's seven at-grade crossings
            # get their railroad; the train route and the fences keep reading
            # `centerlines` alone, so the coal drag stays on the Clinton main.
            # Abandoned / disused ways and trams stay out: no track, no signs.
            for run in runs_from_segments(segs):
                points = poly_local(run)
                if polyline_km_local(points) > 0.005:
                    branch_runs.append(points)
    main_runs.sort(key=lambda p: (p[0], p[-1]))
    branch_runs.sort(key=lambda p: (p[0], p[-1]))
    # Vehicular road segments (census VEH set), midpoint-in-core.
    veh = ROAD_CLASSES + ("service",)
    crossings = []
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        if t.get("highway") not in veh:
            continue
        pts = way_pts(w, nodes)
        for a, b in segs_in_bbox(pts):
            for c, d, rt2 in rail_segs:
                p = seg_intersection(a, b, c, d)
                if not p:
                    continue
                # census grade rule: bridge/tunnel or layer != 0 on either side
                gsep = any(x in (t, rt2) for x in ("bridge", "tunnel")) or \
                    t.get("layer") not in (None, "0") or rt2.get("layer") not in (None, "0")
                crossings.append({
                    "pos": [round(p[0], 2), round(p[1], 2)],
                    "wgs84": [round(v, 6) for v in local_to_lonlat(p[0], p[1])],
                    "road_name": (t.get("name") or "").strip(),
                    "road_class": t.get("highway"),
                    "grade": "separated" if gsep else "at_grade",
                    "rail": rt2.get("name") or rt2.get("operator") or "rail",
                    # (T-232) The crossing's own rail way class: the census
                    # counts abandoned / disused lines too, but only live
                    # `rail` track is drawn — the gate reads this to tell a
                    # crossing on drawn track from one on a lifted line.
                    "rail_kind": rt2.get("railway"),
                })
    # census dedup: same road name+class within 20 m
    crossings.sort(key=lambda c: (c["road_name"], c["road_class"],
                                  round(c["wgs84"][0], 4), round(c["wgs84"][1], 4)))
    kept = []
    for cr in crossings:
        dup = False
        for k in kept:
            if (k["road_name"] == cr["road_name"]
                    and k["road_class"] == cr["road_class"]
                    and math.hypot(k["pos"][0] - cr["pos"][0],
                                   k["pos"][1] - cr["pos"][1]) < 20):
                dup = True
                break
        if not dup:
            kept.append(cr)
    kept.sort(key=lambda c: (0 if c["grade"] == "at_grade" else 1,
                             -c["wgs84"][1], c["road_name"]))
    return {
        "name": "UP Clinton Subdivision",
        "centerlines": main_runs,
        "branch_centerlines": branch_runs,  # (T-232) the Jewell branch + spurs
        "in_core_km": round(km / 1000.0, 2),
        "crossings": kept,
    }


def build_parks(nodes, ways, rels, lakes):
    entries = []
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        hit = any(t.get(k) in vals for k, vals in GREEN_TAGS)
        if not hit:
            continue
        pts = way_pts(w, nodes)
        if len(pts) < 4 or not is_closed(pts):
            continue
        c = bbox_center(pts)
        if not in_core(c):
            continue
        name = (t.get("name") or "").strip()
        area = shoelace_m2(ring_of(pts))
        if not name and area < 50000.0:  # unnamed green: only the big set
            continue
        cx, cz = to_local(*c)
        entries.append({
            "name": name if name else None,
            "polygon": poly_local(ring_of(pts)),
            "area_m2": round(area),
            "center": [cx, cz],
            "wgs84": [round(c[0], 6), round(c[1], 6)],
        })
    # Named leisure=park RELATIONS north of the v3 edge (T-205): the north
    # parks' multipolygon law. Ada Hayden Heritage Park (relation 12032468 —
    # one 180-ha outer ring, the city's full 437-acre bought tract; the
    # city's own "~190 acres" figure is the DEVELOPED park inside it),
    # Moore Memorial Park (14721919 — TWO DISJOINT outer rings) and Charles
    # & June Calhoun Park (12463402) are mapped as relations, not tagged
    # ways, so the ways-only census rule above never saw them. One entry per
    # closed outer ring (a disjoint two-ring park lands two entries under
    # one name — chaining disjoint rings would corrupt the shoelace and the
    # bake's ring split); the census's ways-only rule south of the line is
    # untouched (Emma McCarthy Lee Park, already in-core but relation-mapped,
    # stays a recorded data grain of the pre-v4 rule).
    for rid in sorted(rels):
        r = rels[rid]
        t = r.get("tags") or {}
        if t.get("leisure") != "park" or not (t.get("name") or "").strip():
            continue
        member_rings = []
        for m in r.get("members", []):
            if m.get("type") != "way" or m.get("ref") not in ways:
                continue
            pts = way_pts(ways[m["ref"]], nodes)
            if len(pts) >= 4 and is_closed(pts):
                member_rings.append(ring_of(pts))
        if not member_rings:
            continue
        all_pts = [p for ring in member_rings for p in ring]
        c = bbox_center(all_pts)
        if not in_core(c) or c[1] <= CENSUS_V3_NORTH:
            continue
        name = t["name"].strip()
        for ring in member_rings:
            area = shoelace_m2(ring)
            cx, cz = to_local(*bbox_center(ring))
            entries.append({
                "name": name,
                "polygon": poly_local(ring),
                "area_m2": round(area),
                "center": [cx, cz],
                "wgs84": [round(bbox_center(ring)[0], 6),
                          round(bbox_center(ring)[1], 6)],
            })
    # Park-lake holes (T-205): a park ring that strictly contains a named
    # lake lists that lake in `holes` — the bake subtracts the hole from the
    # park's lawn triangulation (the flats stack lawn ABOVE water, so an
    # unmarked polygon would paint mown lawn over the whole lake). The
    # polygon stays the full tract ring (no slit, no bridging — a simple
    # ring the ear clip triangulates cleanly); `area_m2` reports the lawn
    # side: polygon minus holes, asserted positive.
    lake_rings = [(l.get("name") or "", [tuple(p) for p in l["polygon"]])
                  for l in lakes if l.get("kind") == "lake"]
    for e in entries:
        poly = [tuple(p) for p in e["polygon"]]
        holes = [hr for nm, hr in lake_rings
                 if all(_point_in_ring(p, poly) for p in hr)]
        if holes:
            e["holes"] = [[list(p) for p in hr] for hr in holes]
            e["area_m2"] = round(
                _ring_abs_area_local([(p[0], p[1]) for p in poly])
                - sum(_ring_abs_area_local(hr) for hr in holes))
            if e["area_m2"] <= 0.0:
                raise SystemExit(f"park '{e.get('name')}' area goes "
                                 f"non-positive with its holes")
            e["holes_cut"] = [nm for nm, hr in lake_rings if hr in holes]
    entries.sort(key=lambda e: -e["area_m2"])
    return entries


# --- park-lake holes (T-205) -------------------------------------------------
#
# The Ada Hayden park ring CONTAINS its twin-quarry lake (52.1 ha inside the
# 180-ha tract), and the bake's flats stack lawn (y 0.04) ABOVE water
# (y 0.02) — an unmarked park polygon would have its lawn triangulation
# paint mown lawn right over the lake. The pack carries the hole as DATA:
# the entry keeps the full tract ring in `polygon` and lists the strictly-
# contained lake rings in `holes`; the bake subtracts the hole triangles
# from the park triangulation (convex-convex clip, ames_baker). The entry's
# `area_m2` reports the LAWN side of the law: polygon minus holes, asserted
# positive and re-derivable from the stored rings alone.

def _ring_pts_local(ring_lonlat):
    return [to_local_lonlat_free(p) for p in ring_lonlat]


def _ring_area_local(pts):
    s = 0.0
    n = len(pts)
    for i in range(n):
        x1, y1 = pts[i]
        x2, y2 = pts[(i + 1) % n]
        s += x1 * y2 - x2 * y1
    return s / 2.0


def _ring_abs_area_local(pts):
    return abs(_ring_area_local(pts))


def _point_in_ring(pt, ring):
    """Even-odd point-in-ring (planar local meters)."""
    x, y = pt
    inside = False
    n = len(ring)
    j = n - 1
    for i in range(n):
        xi, yi = ring[i]
        xj, yj = ring[j]
        if (yi > y) != (yj > y):
            x_at = xj + (y - yj) / (yi - yj) * (xi - xj)
            if x < x_at:
                inside = not inside
        j = i
    return inside


# --- trails (T-205): the trail parks' mapped runs ----------------------------

TRAIL_KINDS = ("footway", "path", "cycleway", "pedestrian")

# The parks whose mapped trails join the pack (T-205's What list: Ada Hayden
# as the trail-ring hero, Inis Grove + Moore Memorial as green massing +
# trails). Name-matched against the parks section (ways AND relation rings).
# (T-240) The ISU Arboretum joins: OSM maps 1.88 km of footways through it
# (14 runs incl. two College Creek bridges) and the pack carried none — the
# tree groves below keep clear of these stripes, and the player reads them.
TRAIL_PARKS = ("Ada Hayden Heritage Park", "Inis Grove Park",
               "Moore Memorial Park", "ISU Arboretum")


def build_trails(nodes, ways, parks):
    """Trail runs (footway/path/cycleway/pedestrian) whose midpoints sit
    inside a trail-park ring AND in core, stitched per way like streets.
    Park rings are the pack's OWN stored local-meter polygons; a park's
    `holes` (the park-lakes, T-205) are keep-outs — a mapped way crossing
    open water is no park trail."""
    park_rings = []
    for e in parks:
        if e.get("name") not in TRAIL_PARKS:
            continue
        park_rings.append((e["name"],
                           [(float(p[0]), float(p[1])) for p in e["polygon"]],
                           [[(float(p[0]), float(p[1])) for p in hr]
                            for hr in e.get("holes", [])]))
    entries = []
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        kind = t.get("highway")
        if kind not in TRAIL_KINDS:
            continue
        pts = way_pts(w, nodes)
        segs = []
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
            if not in_core((mx, my)):
                continue
            p = to_local(mx, my)
            for _, ring, holes in park_rings:
                if _point_in_ring(p, ring) and not any(
                        _point_in_ring(p, hr) for hr in holes):
                    segs.append((a, b))
                    break
        for run in runs_from_segments(segs):
            points = poly_local(run)
            km = polyline_km_local(points)
            if km < 0.005:  # drop sub-5 m slivers
                continue
            mid = bbox_center(run)
            park_name = None
            for nm, ring, holes in park_rings:
                if _point_in_ring(to_local(*mid), ring) and not any(
                        _point_in_ring(to_local(*mid), hr) for hr in holes):
                    park_name = nm
                    break
            if park_name is None:
                continue
            entries.append({
                "park": park_name,
                "kind": kind,
                "km": round(km, 3),
                "points": points,
            })
    entries.sort(key=lambda e: (e["park"], e["kind"], e["points"][0]))
    return entries


def build_trees(tagged):
    pts = []
    for nid in sorted(tagged):
        lon, lat, t = tagged[nid]
        if t.get("natural") == "tree" and in_core((lon, lat)):
            x, z = to_local(lon, lat)
            pts.append([x, z])
    return pts


# --- trees that stand in a road (T-311) ---------------------------------------
#
# The mapped trees are where OSM has them, but streets are drawn at a class
# width, often wider than the real one, so a verge tree can land in a lane. Each
# goes to the nearest clear spot beside the road. None is dropped: the bake rolls
# a tree's shape from its place in the list, so a gap would reshape every later one.
TREE_VERGE_M = 1.0             # trunk past every street's drawn edge
TREE_MOVE_MAX_M = 40.0
TREE_MOVE_STEP_M = 0.5
TREE_MOVE_BUILDING_M = 1.0
TREE_MOVE_WATER_M = 1.0
TREE_MOVE_SPACING_M = 3.0      # to any other tree; relaxed only if nothing fits
# --- trees that stand in a building (T-356) -----------------------------------
#
# The landmarks in scripts/landmarks/ are drawn from photographs and rarely match
# OSM's outline to the metre, so a tree mapped beside the real wall can stand
# inside ours. Those move too, far enough that the crown clears the wall.
TREE_WALL_M = 4.5              # about a crown's reach: a trunk closer to a landmark moves this far off
LANDMARK_FOOTPRINTS = os.path.join(REPO, "tools", "ames_landmark_footprints.json")


def _building_parts(bl):
    """A building's drawn blocks as (centre x, centre z, width, depth, yaw)."""
    yaw = bl.get("yaw") or 0.0
    return [(*q[:4], yaw) for q in bl.get("parts") or [[*bl["centroid"], *bl["bbox_m"]]]]


def clear_trees(trees, others, streets, buildings, water, parking, rail, landmarks):
    """`trees` with every one that stands on a street's drawn asphalt or in a
    building's walls moved to the nearest clear spot, in the same order. Returns
    (trees, moved, farthest).
    Deterministic: rings outward, sixteen to ninety-six bearings, first fit."""
    cell = 40.0
    roads, wet, boxes, stood = {}, {}, {}, {}

    def lay(table, a, b, limit):
        for ix in range(int((min(a[0], b[0]) - limit) // cell),
                        int((max(a[0], b[0]) + limit) // cell) + 1):
            for iz in range(int((min(a[1], b[1]) - limit) // cell),
                            int((max(a[1], b[1]) + limit) // cell) + 1):
                table.setdefault((ix, iz), []).append((a, b, limit))

    for st in streets:
        for a, b in zip(st["points"], st["points"][1:]):
            lay(roads, a, b, float(st["width_m"]) * 0.5 + TREE_VERGE_M)
    for w in water:
        for run in w.get("centerlines", []):
            for a, b in zip(run, run[1:]):
                lay(wet, a, b, CREEK_RIBBON_M * 0.5 + TREE_MOVE_WATER_M)
        ring = w.get("polygon") or []
        for a, b in zip(ring, ring[1:]):
            lay(wet, a, b, TREE_MOVE_WATER_M)
    for run in rail["centerlines"] + rail["branch_centerlines"]:
        for a, b in zip(run, run[1:]):
            lay(wet, a, b, 5.0)
    redrawn = {i for lm in landmarks for i in lm["replaces"]}
    for bl in buildings:
        c = bl.get("centroid")
        if not c or bl["id"] in redrawn:  # not drawn: its landmark's plan stands instead
            continue
        bw, bd = bl.get("bbox_m") or [8.0, 8.0]
        hx, hz = bw * 0.5 + TREE_MOVE_BUILDING_M, bd * 0.5 + TREE_MOVE_BUILDING_M
        for ix in range(int((c[0] - hx) // cell), int((c[0] + hx) // cell) + 1):
            for iz in range(int((c[1] - hz) // cell), int((c[1] + hz) // cell) + 1):
                boxes.setdefault((ix, iz), []).append(
                    (c[0] - hx, c[1] - hz, c[0] + hx, c[1] + hz))

    def hit(table, p, slack=0.0):
        return any(_pt_seg_dist(p, a, b) < limit - slack for a, b, limit
                   in table.get((int(p[0] // cell), int(p[1] // cell)), ()))

    # Landmark plans by cell, and the blocks of every other building.
    plans, blocks = {}, {}
    for ring in [r for lm in landmarks for r in lm["rings"]]:
        xs, zs = [p[0] for p in ring], [p[1] for p in ring]
        for ix in range(int((min(xs) - TREE_WALL_M) // cell),
                        int((max(xs) + TREE_WALL_M) // cell) + 1):
            for iz in range(int((min(zs) - TREE_WALL_M) // cell),
                            int((max(zs) + TREE_WALL_M) // cell) + 1):
                plans.setdefault((ix, iz), []).append(ring)
    for bl in buildings:
        if bl["id"] in redrawn or not bl.get("centroid") or not bl.get("bbox_m"):
            continue
        for x, z, w, d, yaw in _building_parts(bl):
            reach = math.hypot(w, d) * 0.5
            for ix in range(int((x - reach) // cell), int((x + reach) // cell) + 1):
                for iz in range(int((z - reach) // cell), int((z + reach) // cell) + 1):
                    blocks.setdefault((ix, iz), []).append((x, z, w, d, yaw))

    def by_landmark(p, reach):
        return any(_point_in_ring(p, ring) or _ring_dist(p, ring) < reach for ring
                   in plans.get((int(p[0] // cell), int(p[1] // cell)), ()))

    def in_block(p):
        for x, z, w, d, yaw in blocks.get((int(p[0] // cell), int(p[1] // cell)), ()):
            dx, dz = p[0] - x, p[1] - z
            c, s = math.cos(yaw), math.sin(yaw)
            if abs(dx * c - dz * s) < w * 0.5 and abs(dx * s + dz * c) < d * 0.5:
                return True
        return False

    def crowded(p, reach):
        ix, iz = int(p[0] // cell), int(p[1] // cell)
        return any(math.hypot(p[0] - q[0], p[1] - q[1]) < reach
                   for jx in (ix - 1, ix, ix + 1) for jz in (iz - 1, iz, iz + 1)
                   for q in stood.get((jx, jz), ()))

    def clear(p):
        if hit(roads, p) or hit(wet, p) or by_landmark(p, TREE_WALL_M) or in_block(p):
            return False
        if any(x0 <= p[0] <= x1 and z0 <= p[1] <= z1 for x0, z0, x1, z1
               in boxes.get((int(p[0] // cell), int(p[1] // cell)), ())):
            return False
        return not any(
            ring and _point_in_ring(p, ring) for ring in
            [lot.get("polygon") for lot in parking
             if abs(lot["center"][0] - p[0]) < 200.0
             and abs(lot["center"][1] - p[1]) < 200.0]
            + [w.get("polygon") for w in water])

    # Only a trunk on the asphalt itself moves; one just past the edge stays.
    bad = [i for i, t in enumerate(trees) if hit(roads, t, TREE_VERGE_M)
           or by_landmark(t, TREE_WALL_M) or in_block(t)]
    skip = set(bad)
    for q in [t for i, t in enumerate(trees) if i not in skip] + list(others):
        stood.setdefault((int(q[0] // cell), int(q[1] // cell)), []).append(q)
    out = [list(t) for t in trees]
    farthest = 0.0
    for i in bad:
        x, z = trees[i]
        spot = None
        for spacing in (TREE_MOVE_SPACING_M, 0.5):
            for ring in range(1, int(TREE_MOVE_MAX_M / TREE_MOVE_STEP_M) + 1):
                r = ring * TREE_MOVE_STEP_M
                n = max(16, min(96, int(r * 8.0)))
                for k in range(n):
                    p = (round(x + r * math.cos(math.tau * k / n), 2),
                         round(z + r * math.sin(math.tau * k / n), 2))
                    if clear(p) and not crowded(p, spacing):
                        spot = p
                        break
                if spot:
                    break
            if spot:
                break
        if spot is None:
            raise SystemExit(f"tree {i} at ({x}, {z}) stands in a road or a building and has no "
                             f"clear spot within {TREE_MOVE_MAX_M} m")
        stood.setdefault((int(spot[0] // cell), int(spot[1] // cell)), []).append(spot)
        out[i] = [spot[0], spot[1]]
        farthest = max(farthest, math.hypot(spot[0] - x, spot[1] - z))
    return out, len(bad), farthest


# --- planted trees (T-240): the provenance-tagged overlay -------------------
#
# OSM maps NO natural=tree node in the ISU Arboretum — a tree collection in
# real life — so the mapped-only canopy above left the barest lawn in town.
# These groves are hand-placed discs [x, z, radius, count] in pack-local
# meters, laid out from the Arboretum's OWN mapped geometry: the footways
# that join the trails layer with this ticket, College Creek, the "Seating
# Area" and "Paintball Court" sub-areas and the shed. ISU publishes no map
# of the collection's named beds (looked for one — none found), so the
# layout is geometric: nine groves on the lawn between the paths, 436 trees
# at ≈55 m² each. Expansion is a fixed hash jitter (blake2b over the grove
# index and the attempt number — no RNG, no wall clock, no process hash),
# and every candidate is held to the keep-outs below before it is accepted.
TREES_GROVES = (
    (-700, 250, 30, 51),   # the north-west corner, south of the State Ave walk
    (-640, 240, 26, 37),   # the north strip, west of the shed
    (-590, 250, 24, 32),   # the north strip, east of the shed
    (-635, 335, 30, 45),   # inside the north-west loop
    (-470, 325, 36, 74),   # the north-centre lawn, east of the Seating Area
    (-712, 520, 26, 34),   # the west strip, outside the south loop
    (-632, 520, 32, 52),   # inside the south loop
    (-470, 435, 38, 76),   # the south-east lawn, south of the creek
    (-520, 470, 28, 35),   # the south-east lawn's west shoulder
)
PLANTED_PARK = "ISU Arboretum"
PLANTED_KEEP_OUT_AREAS = ("Seating Area", "Paintball Court")
PLANTED_SPACING_M = 5.5        # trunk to trunk, across every grove
PLANTED_TRAIL_CLEAR_M = 2.0    # past a trail stripe's edge
PLANTED_CREEK_CLEAR_M = 2.5    # past the creek's ribbon
PLANTED_AREA_CLEAR_M = 4.0     # past a named sub-area's edge
PLANTED_BUILDING_CLEAR_M = 4.0
PLANTED_RING_CLEAR_M = 4.0     # inside the park's own ring
# The bake's own stripe widths (AmesBaker.TRAIL_WIDTH_BY_KIND / CREEK_WIDTH),
# restated so the distiller needs no engine: a drift in either is a gate leg.
TRAIL_STRIPE_M = {"cycleway": 3.0, "footway": 2.0, "path": 2.0, "pedestrian": 2.5}
CREEK_RIBBON_M = 6.0


def _pt_seg_dist(p, a, b):
    ax, az = a[0], a[1]
    bx, bz = b[0], b[1]
    dx, dz = bx - ax, bz - az
    l2 = dx * dx + dz * dz
    t = 0.0 if l2 == 0.0 else max(0.0, min(1.0, ((p[0] - ax) * dx + (p[1] - az) * dz) / l2))
    return math.hypot(p[0] - (ax + t * dx), p[1] - (az + t * dz))


def _ring_dist(p, ring):
    return min(_pt_seg_dist(p, ring[i], ring[(i + 1) % len(ring)])
               for i in range(len(ring)))


def build_planted_trees(parks, trails, water, buildings):
    """TREES_GROVES expanded into points, every one held to the keep-outs.
    Returns {"source": ..., "points": [[x, z], ...]} — the pack's
    `trees_planted`, beside the mapped `trees` (whose census claim never
    moves). Deterministic: the jitter is blake2b, the order is the grove
    order and, inside a grove, the acceptance order."""
    park = None
    areas = []
    for e in parks:
        name = e.get("name")
        if name == PLANTED_PARK:
            park = e
        elif name in PLANTED_KEEP_OUT_AREAS:
            areas.append([(float(q[0]), float(q[1])) for q in e["polygon"]])
    if park is None or len(areas) != len(PLANTED_KEEP_OUT_AREAS):
        raise SystemExit(f"{PLANTED_PARK} overlay: the park or its "
                         f"keep-out areas {PLANTED_KEEP_OUT_AREAS} are missing")
    ring = [(float(q[0]), float(q[1])) for q in park["polygon"]]
    x0 = min(q[0] for q in ring)
    x1 = max(q[0] for q in ring)
    z0 = min(q[1] for q in ring)
    z1 = max(q[1] for q in ring)
    segs = []  # (minx, minz, maxx, maxz, a, b, limit)
    for t in trails:
        if t.get("park") != PLANTED_PARK:
            continue
        limit = TRAIL_STRIPE_M.get(t.get("kind"), 2.0) * 0.5 + PLANTED_TRAIL_CLEAR_M
        pts = t["points"]
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            segs.append((min(a[0], b[0]) - limit, min(a[1], b[1]) - limit,
                         max(a[0], b[0]) + limit, max(a[1], b[1]) + limit,
                         a, b, limit))
    for w in water:
        if w.get("kind") != "creek":
            continue
        for run in w.get("centerlines", []):
            for i in range(len(run) - 1):
                a, b = run[i], run[i + 1]
                limit = CREEK_RIBBON_M * 0.5 + PLANTED_CREEK_CLEAR_M
                segs.append((min(a[0], b[0]) - limit, min(a[1], b[1]) - limit,
                             max(a[0], b[0]) + limit, max(a[1], b[1]) + limit,
                             a, b, limit))
    boxes = []
    for b in buildings:
        c = b.get("centroid")
        if not c or not (x0 - 60 <= c[0] <= x1 + 60 and z0 - 60 <= c[1] <= z1 + 60):
            continue
        bw, bd = b.get("bbox_m") or [8.0, 8.0]
        boxes.append((c[0] - bw * 0.5 - PLANTED_BUILDING_CLEAR_M,
                      c[1] - bd * 0.5 - PLANTED_BUILDING_CLEAR_M,
                      c[0] + bw * 0.5 + PLANTED_BUILDING_CLEAR_M,
                      c[1] + bd * 0.5 + PLANTED_BUILDING_CLEAR_M))

    def clear(p):
        x, z = p
        if not (x0 + PLANTED_RING_CLEAR_M <= x <= x1 - PLANTED_RING_CLEAR_M
                and z0 + PLANTED_RING_CLEAR_M <= z <= z1 - PLANTED_RING_CLEAR_M):
            return False
        if not _point_in_ring(p, ring) or _ring_dist(p, ring) < PLANTED_RING_CLEAR_M:
            return False
        for minx, minz, maxx, maxz, a, b, limit in segs:
            if minx <= x <= maxx and minz <= z <= maxz and _pt_seg_dist(p, a, b) < limit:
                return False
        for poly in areas:
            if _point_in_ring(p, poly) or _ring_dist(p, poly) < PLANTED_AREA_CLEAR_M:
                return False
        for minx, minz, maxx, maxz in boxes:
            if minx <= x <= maxx and minz <= z <= maxz:
                return False
        return True

    grid = {}
    points = []
    for gi, (gx, gz, radius, count) in enumerate(TREES_GROVES):
        accepted = 0
        k = 0
        budget = 400 * count
        while accepted < count:
            if k >= budget:
                raise SystemExit(f"{PLANTED_PARK} grove {gi + 1}: only {accepted} "
                                 f"of {count} trees fit its keep-outs")
            h = hashlib.blake2b(f"T-240:{gi}:{k}".encode(), digest_size=8).digest()
            k += 1
            u1 = int.from_bytes(h[:4], "big") / 4294967296.0
            u2 = int.from_bytes(h[4:], "big") / 4294967296.0
            rr = radius * math.sqrt(u1)
            th = 2.0 * math.pi * u2
            pt = (round(gx + rr * math.cos(th), 2), round(gz + rr * math.sin(th), 2))
            if not clear(pt):
                continue
            cx, cz = int(pt[0] // PLANTED_SPACING_M), int(pt[1] // PLANTED_SPACING_M)
            near = False
            for ix in (cx - 1, cx, cx + 1):
                for iz in (cz - 1, cz, cz + 1):
                    if any(math.hypot(pt[0] - q[0], pt[1] - q[1]) < PLANTED_SPACING_M
                           for q in grid.get((ix, iz), ())):
                        near = True
            if near:
                continue
            grid.setdefault((cx, cz), []).append(pt)
            points.append([pt[0], pt[1]])
            accepted += 1
    return {
        "source": "T-240 planted-tree overlay: OSM maps no natural=tree node in "
                  "the ISU Arboretum, so the mapped canopy carried none. Nine "
                  "hand-placed groves (distiller TREES_GROVES), laid out from the "
                  "park's own mapped paths, College Creek and its named sub-areas, "
                  "expanded by a fixed blake2b jitter with keep-outs. Baked through "
                  "the same law as the mapped list.",
        "points": points,
    }


# --- street trees (T-304): the neighborhoods' own canopy ---------------------
#
# OSM maps trees one by one on campus, downtown and in the parks, and almost
# none on the residential blocks, so Ames' most leafy streets drew as the
# barest. This overlay is a stand-in, not a survey: two rows per residential
# block at the parking strip, only where houses front the street, thick around
# the old neighborhoods between campus and downtown and thin at the new edges.
# Same recipe as T-240: a fixed blake2b roll per slot, no RNG, and keep-outs.
STREET_TREE_STEP_M = 13.0      # slot to slot along one side
STREET_TREE_SETBACK_M = 3.4    # trunk past the asphalt edge
STREET_TREE_CORNER_M = 15.0    # clear of junctions: signs, crossings, sight lines
STREET_TREE_ROAD_M = 1.6       # past any other street's edge
STREET_TREE_BUILDING_M = 2.6
STREET_TREE_HOUSE_M = 30.0     # a house must stand this near
STREET_TREE_HOUSE_AREA = (55.0, 320.0)   # m2 of footprint that reads as a house
STREET_TREE_SPACING_M = 8.0    # to any other tree
STREET_TREE_OPEN_M = 3.0       # past a trail, creek, rail or lot
STREET_TREE_OLD_TOWN = ((2700.0, -800.0), (1100.0, 300.0), (-100.0, 500.0))
STREET_TREE_CHANCE = (0.92, 0.3)          # at an old core, and past the far edge
STREET_TREE_FADE_M = (900.0, 2600.0)
# Each map tile that holds a tree costs one draw however many trees it holds,
# and the world has a fixed draw budget, so only the leafiest tiles keep theirs.
STREET_TREE_TILES = 20
STREET_TREE_TILE_M = 256.0     # AmesBaker's chunk size


def build_street_trees(streets, buildings, trees, planted, trails, water, rail,
                       parking):
    """The residential street rows as {"source", "points"}. Deterministic: the
    order is street, segment, slot, side."""
    cell = 40.0
    grid = {}   # (ix, iz) -> [(a, b, limit)]

    def lay(a, b, limit):
        for ix in range(int((min(a[0], b[0]) - limit) // cell),
                        int((max(a[0], b[0]) + limit) // cell) + 1):
            for iz in range(int((min(a[1], b[1]) - limit) // cell),
                            int((max(a[1], b[1]) + limit) // cell) + 1):
                grid.setdefault((ix, iz), []).append((a, b, limit))

    def lay_run(run, limit):
        for a, b in zip(run, run[1:]):
            lay(a, b, limit)

    ends = {}
    for st in streets:
        run = st["points"]
        lay_run(run, float(st["width_m"]) * 0.5 + STREET_TREE_ROAD_M)
        for q in run:
            key = (round(q[0]), round(q[1]))
            ends[key] = ends.get(key, 0) + 1
        for q in (run[0], run[-1]):   # a run's end is a junction or a dead end
            ends[(round(q[0]), round(q[1]))] = 2
    corners = {}
    for (x, z), n in ends.items():
        if n > 1:
            corners.setdefault((x // 40, z // 40), []).append((x, z))
    for t in trails:
        lay_run(t["points"], 1.5 + STREET_TREE_OPEN_M)
    for w in water:
        for run in w.get("centerlines", []):
            lay_run(run, CREEK_RIBBON_M * 0.5 + STREET_TREE_OPEN_M)
        if w.get("polygon"):
            lay_run(w["polygon"], STREET_TREE_OPEN_M + 6.0)
    for run in rail["centerlines"] + rail["branch_centerlines"]:
        lay_run(run, 8.0 + STREET_TREE_OPEN_M)
    for lot in parking:
        if lot.get("polygon"):
            lay_run(lot["polygon"] + lot["polygon"][:1], STREET_TREE_OPEN_M)
    boxes, houses = {}, {}
    for b in buildings:
        c = b.get("centroid")
        if not c:
            continue
        bw, bd = b.get("bbox_m") or [8.0, 8.0]
        hx, hz = bw * 0.5 + STREET_TREE_BUILDING_M, bd * 0.5 + STREET_TREE_BUILDING_M
        for ix in range(int((c[0] - hx) // cell), int((c[0] + hx) // cell) + 1):
            for iz in range(int((c[1] - hz) // cell), int((c[1] + hz) // cell) + 1):
                boxes.setdefault((ix, iz), []).append(
                    (c[0] - hx, c[1] - hz, c[0] + hx, c[1] + hz))
        lo, hi = STREET_TREE_HOUSE_AREA
        if b["class"] == "procedural" and lo <= bw * bd <= hi:
            houses.setdefault((int(c[0] // cell), int(c[1] // cell)), []).append(c)
    stood = {}
    for q in list(trees) + list(planted["points"]):
        stood.setdefault((int(q[0] // cell), int(q[1] // cell)), []).append(q)

    def around(table, ix, iz):
        for jx in (ix - 1, ix, ix + 1):
            for jz in (iz - 1, iz, iz + 1):
                yield from table.get((jx, jz), ())

    def near(table, p, reach):
        return any(math.hypot(p[0] - q[0], p[1] - q[1]) < reach
                   for q in around(table, int(p[0] // cell), int(p[1] // cell)))

    points = []
    for si, st in enumerate(streets):
        if st["class"] != "residential":
            continue
        offset = float(st["width_m"]) * 0.5 + STREET_TREE_SETBACK_M
        for gi, (a, b) in enumerate(zip(st["points"], st["points"][1:])):
            length = math.hypot(b[0] - a[0], b[1] - a[1])
            slots = int(length // STREET_TREE_STEP_M)
            if slots < 1:
                continue
            ux, uz = (b[0] - a[0]) / length, (b[1] - a[1]) / length
            for k in range(slots):
                for side in (-1.0, 1.0):
                    h = hashlib.blake2b(f"T-304:{si}:{gi}:{k}:{side}".encode(),
                                        digest_size=8).digest()
                    roll = int.from_bytes(h[:4], "big") / 4294967296.0
                    drift = int.from_bytes(h[4:], "big") / 4294967296.0 - 0.5
                    along = (k + 0.5 + 0.5 * drift) * length / slots
                    p = (round(a[0] + ux * along - uz * side * offset, 2),
                         round(a[1] + uz * along + ux * side * offset, 2))
                    core = min(math.hypot(p[0] - q[0], p[1] - q[1])
                               for q in STREET_TREE_OLD_TOWN)
                    f0, f1 = STREET_TREE_FADE_M
                    fade = min(1.0, max(0.0, (core - f0) / (f1 - f0)))
                    c0, c1 = STREET_TREE_CHANCE
                    if roll >= c0 + (c1 - c0) * fade:
                        continue
                    ix, iz = int(p[0] // cell), int(p[1] // cell)
                    if near(corners, p, STREET_TREE_CORNER_M) \
                            or not near(houses, p, STREET_TREE_HOUSE_M) \
                            or near(stood, p, STREET_TREE_SPACING_M):
                        continue
                    if any(x0 <= p[0] <= x1 and z0 <= p[1] <= z1
                           for x0, z0, x1, z1 in boxes.get((ix, iz), ())):
                        continue
                    if any(_pt_seg_dist(p, u, v) < limit
                           for u, v, limit in grid.get((ix, iz), ())):
                        continue
                    if any(lot.get("polygon") and _point_in_ring(p, lot["polygon"])
                           for lot in parking
                           if abs(lot["center"][0] - p[0]) < 200.0
                           and abs(lot["center"][1] - p[1]) < 200.0):
                        continue
                    stood.setdefault((ix, iz), []).append(p)
                    points.append([p[0], p[1]])

    def tile(q):
        return (math.floor(q[0] / STREET_TREE_TILE_M),
                math.floor(q[1] / STREET_TREE_TILE_M))

    count = {}
    for q in points:
        count[tile(q)] = count.get(tile(q), 0) + 1
    kept = set(sorted(count, key=lambda t: (-count[t], t))[:STREET_TREE_TILES])
    points = [q for q in points if tile(q) in kept]
    return {
        "source": "T-304 street-tree overlay: OSM maps almost no tree on Ames' "
                  "residential blocks. Generated rows (distiller "
                  "build_street_trees) along streets that houses front, in "
                  "the leafiest old neighborhoods. A stand-in for the real "
                  "canopy, not a survey of it.",
        "points": points,
    }


# --- highway (T-309): US 30 as SCENERY ---------------------------------------
#
# About 4.3 km of divided highway crosses the south of the core box and the
# streets layer never saw it: `build_streets` keeps NAMED drivable ways and
# OSM gives US 30 only a `ref`; the ramps are `motorway_link`, a class
# `ROAD_CLASSES` does not hold. The highway is scenery, not a street: it
# carries no traffic, joins no graph and stays out of `streets` on purpose —
# the traffic graph (2,044 runs), the street census, the car fleet and the
# pedestrians are unchanged by it. Its own layer keeps what the renderer
# needs: the OSM centreline, the class (which says how wide it is), `ref`,
# `bridge` and `layer`.
#
# WIDTHS ARE ESTIMATES: OSM carries none for these ways. A US 30 carriageway
# is two 3.65 m lanes with a 1.8 m inside and a 3.9 m outside shoulder, 13 m
# of pavement (the USGS aerial measures 12-14 m per roadway at x 3400); a
# ramp is one lane with 1.5 m shoulders, 8 m. Both ride
# `width_source: "estimate"` so nothing downstream mistakes them for surveyed
# numbers.
HIGHWAY_CLASSES = ("motorway", "motorway_link", "trunk", "trunk_link")
HIGHWAY_WIDTH_M = {
    "motorway": 13.0, "trunk": 13.0,  # estimate: 2 lanes + shoulders
    "motorway_link": 8.0, "trunk_link": 8.0,  # estimate: 1 lane + shoulders
}
# The highway is clipped by the streets' midpoint rule over the core box grown
# this far (m). US 30 hugs the south edge: its eastbound roadway dips 40 m past
# the box over the Skunk crossing, the Duff interchange's slip ramp merges onto
# the highway 21 m past the east edge, and the diagonal ramp reaches Duff 17 m
# past the south edge. The bare box left a 690 m hole in one roadway and three
# ramps that stopped short of their junctions; the margin keeps the road whole.
# The ground plate runs 250 m past the bake, so every kept segment stands on it.
HIGHWAY_EDGE_MARGIN_M = 50.0


def _osm_flag(value):
    """A yes/no-ish OSM tag as a bool (missing, "no", "false", "0" are False)."""
    if value is None:
        return False
    return str(value).strip().lower() not in ("", "no", "false", "0")


def build_highway(nodes, ways):
    """(T-309) The highway layer: every motorway / trunk way (links included,
    named or not) by the census §4 midpoint rule the streets use, over the
    core box grown by HIGHWAY_EDGE_MARGIN_M, one entry per contiguous run.
    The line, its class, `ref`, `bridge`, `layer`, `oneway` and `lanes` come
    off the way's own tags; nothing is snapped, re-named or widened here."""
    margin = HIGHWAY_EDGE_MARGIN_M
    bbox = (CORE[0] - margin / M_PER_DEG_LON, CORE[1] - margin / M_PER_DEG_LAT,
            CORE[2] + margin / M_PER_DEG_LON, CORE[3] + margin / M_PER_DEG_LAT)
    entries = []
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        hw = t.get("highway")
        if hw not in HIGHWAY_CLASSES:
            continue
        runs = runs_from_segments(segs_in_bbox(way_pts(w, nodes), bbox))
        lanes = flt(t.get("lanes"))
        for k, run in enumerate(runs):
            points = poly_local(run)
            entry = {
                "id": "way/%d" % wid,
                "class": hw,
                "ref": (t.get("ref") or "").strip() or None,
                "oneway": _osm_flag(t.get("oneway")),
                "lanes": int(lanes) if lanes is not None else None,
                "bridge": _osm_flag(t.get("bridge")),
                "layer": int(flt(t.get("layer")) or 0.0),
                "width_m": HIGHWAY_WIDTH_M[hw],
                "width_source": "estimate: OSM carries no width; two lanes and "
                                "shoulders (13 m), one lane and shoulders (8 m) "
                                "on a link",
                "km": round(polyline_km_local(points), 3),
                "points": points,
            }
            if len(runs) > 1:
                entry["run"] = k
            entries.append(entry)
    entries.sort(key=lambda e: (e["class"], e["ref"] or "", e["id"],
                                e.get("run", 0), e["points"][0]))
    return entries


# The interchange's canopy, from the USGS aerial (public domain): groves as
# hand-placed discs [x, z, radius, count] in pack metres, expanded by the
# T-240 recipe (a fixed blake2b jitter, no RNG) under the keep-outs below.
# OSM maps the NW quadrant's grove and seven trees on the loop's island
# already; these fill what the aerial shows and the map lacks: the island's
# northern grove, the sparse row along the diagonal ramp's north side (the
# wedge between it and the highway is OPEN field in the aerial — never
# filled), and the wood between the south-east slip ramp and the core edge.
HIGHWAY_TREES_GROVES = (
    (3208, 2038, 12, 4),  # the loop island's grove, north half
    (3268, 2136, 16, 4),  # between the loop and the diagonal ramp, east
    (3128, 2122, 16, 4),  # between the loop and the diagonal ramp, west
    (3072, 2078, 18, 3),  # along the diagonal ramp, mid
    (3425, 2098, 24, 18),  # the SE wood, west lobe
    (3485, 2100, 46, 50),  # the SE wood, between the slip ramp and the edge
)
HW_TREE_SPACING_M = 6.0         # trunk to trunk, and to every tree already mapped
HW_TREE_ROAD_CLEAR_M = 4.0      # past a highway line's paved edge
HW_TREE_STREET_CLEAR_M = 1.6    # past a street's baked edge (T-304's rule)
HW_TREE_BUILDING_CLEAR_M = 2.6
HW_TREE_OPEN_M = 3.0            # past a trail, creek, rail or lot


def build_highway_trees(highway, streets, buildings, trees, planted, street_trees,
                        parking, trails, water, rail):
    """HIGHWAY_TREES_GROVES expanded into points, every one held to the
    keep-outs: off the highway's own pavement and every street, out of the
    buildings and the lots, apart from each other and from every tree the
    pack already carries. Deterministic (T-240's recipe). Returns
    {"source": ..., "points": [[x, z], ...]}."""
    cell = 40.0
    segs = {}  # (ix, iz) -> [(a, b, limit)]

    def lay_run(run, limit):
        for a, b in zip(run, run[1:]):
            a, b = tuple(a), tuple(b)
            for ix in range(int((min(a[0], b[0]) - limit) // cell),
                            int((max(a[0], b[0]) + limit) // cell) + 1):
                for iz in range(int((min(a[1], b[1]) - limit) // cell),
                                int((max(a[1], b[1]) + limit) // cell) + 1):
                    segs.setdefault((ix, iz), []).append((a, b, limit))

    for e in highway:
        lay_run(e["points"], float(e["width_m"]) * 0.5 + HW_TREE_ROAD_CLEAR_M)
    for st in streets:
        lay_run(st["points"], float(st["width_m"]) * 0.5 + HW_TREE_STREET_CLEAR_M)
    for t in trails:
        lay_run(t["points"], 1.5 + HW_TREE_OPEN_M)
    for w in water:
        for run in w.get("centerlines", []):
            lay_run(run, CREEK_RIBBON_M * 0.5 + HW_TREE_OPEN_M)
        if w.get("polygon"):
            lay_run(w["polygon"] + w["polygon"][:1], HW_TREE_OPEN_M + 6.0)
    for run in rail["centerlines"] + rail["branch_centerlines"]:
        lay_run(run, 8.0 + HW_TREE_OPEN_M)
    for lot in parking:
        if lot.get("polygon"):
            lay_run(lot["polygon"] + lot["polygon"][:1], HW_TREE_OPEN_M)
    boxes = {}
    for b in buildings:
        c = b.get("centroid")
        if not c:
            continue
        bw, bd = b.get("bbox_m") or [8.0, 8.0]
        hx = bw * 0.5 + HW_TREE_BUILDING_CLEAR_M
        hz = bd * 0.5 + HW_TREE_BUILDING_CLEAR_M
        for ix in range(int((c[0] - hx) // cell), int((c[0] + hx) // cell) + 1):
            for iz in range(int((c[1] - hz) // cell), int((c[1] + hz) // cell) + 1):
                boxes.setdefault((ix, iz), []).append(
                    (c[0] - hx, c[1] - hz, c[0] + hx, c[1] + hz))
    stood = {}
    for q in list(trees) + list(planted["points"]) + list(street_trees["points"]):
        stood.setdefault((int(q[0] // cell), int(q[1] // cell)), []).append(tuple(q))

    def around(table, p):
        for jx in (int(p[0] // cell) - 1, int(p[0] // cell), int(p[0] // cell) + 1):
            for jz in (int(p[1] // cell) - 1, int(p[1] // cell), int(p[1] // cell) + 1):
                yield from table.get((jx, jz), ())

    def clear(p):
        for u, v, limit in segs.get((int(p[0] // cell), int(p[1] // cell)), ()):
            if _pt_seg_dist(p, u, v) < limit:
                return False
        for x0, z0, x1, z1 in boxes.get((int(p[0] // cell), int(p[1] // cell)), ()):
            if x0 <= p[0] <= x1 and z0 <= p[1] <= z1:
                return False
        if any(math.hypot(p[0] - q[0], p[1] - q[1]) < HW_TREE_SPACING_M for q in around(stood, p)):
            return False
        for lot in parking:
            if lot.get("polygon") and abs(lot["center"][0] - p[0]) < 150.0 \
                    and abs(lot["center"][1] - p[1]) < 150.0 \
                    and _point_in_ring(p, lot["polygon"]):
                return False
        return True

    points = []
    for gi, (gx, gz, radius, count) in enumerate(HIGHWAY_TREES_GROVES):
        accepted = 0
        k = 0
        budget = 400 * count
        while accepted < count:
            if k >= budget:
                raise SystemExit(f"T-309 grove {gi + 1} at ({gx}, {gz}): only {accepted} "
                                 f"of {count} trees fit its keep-outs")
            h = hashlib.blake2b(f"T-309:{gi}:{k}".encode(), digest_size=8).digest()
            k += 1
            u1 = int.from_bytes(h[:4], "big") / 4294967296.0
            u2 = int.from_bytes(h[4:], "big") / 4294967296.0
            rr = radius * math.sqrt(u1)
            th = 2.0 * math.pi * u2
            pt = (round(gx + rr * math.cos(th), 2), round(gz + rr * math.sin(th), 2))
            if not in_core(local_to_lonlat(pt[0], pt[1])) or not clear(pt):
                continue
            stood.setdefault((int(pt[0] // cell), int(pt[1] // cell)), []).append(pt)
            points.append([pt[0], pt[1]])
            accepted += 1
    return {
        "source": "T-309 interchange canopy: groves the USGS aerial shows and OSM "
                  "does not map (distiller HIGHWAY_TREES_GROVES) — the loop "
                  "island's northern grove, the sparse row along the diagonal "
                  "ramp, and the wood between the slip ramp and the core edge. "
                  "A fixed blake2b jitter under keep-outs; planted at runtime "
                  "through the bake's own tree law.",
        "points": points,
    }


# --- landcover (T-312): woods, prairie and farm fields where they are mapped --
#
# The extract maps the ground the town sits in — `natural` = wood, scrub,
# grassland and wetland, `landuse` = farmland, meadow and forest — as closed
# ways and as multipolygon relations, and the pack carried none of it, so
# Brookside Park and the Skunk valley drew as one mown lawn. This layer carries
# what the runtime builder reads (`scripts/ames_landcover.gd`):
#
#   polygons  every mapped patch after clipping, as the record of what the
#             layer claims: `id` (the OSM way or relation), `kind`, `name`,
#             `ring` and `holes` in pack metres, `area_m2`. Clipped to the
#             core box (Sutherland–Hodgman), simplified to
#             LANDCOVER_SIMPLIFY_M (Douglas–Peucker), holes kept.
#   ground    the ground under them, cut per 256 m tile into trapezoids
#             (`v`: one int32 blob, each quad's four corners as x, z in
#             decimetres from the tile's corner) with the kind `k` and a
#             swatch index `c` (a blake2b roll over the kind and the swatch
#             cell, so a field keeps one colour over a half-kilometre and a
#             wood varies subtly per tile). The soft kinds — wood, scrub,
#             wetland — wear a ragged outline (`_lc_ragged`): teeth pushed in
#             under the crowns, so no wood ends on the mapper's ruler line.
#             Where patches overlap the later kind in LANDCOVER_KINDS is drawn
#             and the earlier one's ground is cut away beneath it. Every
#             piece is also cut away under the pack's water polygons, under
#             every mapped parking area and pitch and under every higher
#             patch: nothing the game already paints lower in the stack can
#             be covered. Ada Hayden Heritage Park's own polygon joins as
#             prairie (its lake is the hole the pack carries) and Brookside
#             Park's four baseball pitches as tan infields at their dirt's
#             hand-read centres (INFIELD_DIRT).
#   clumps    where a WOOD stands: [x, z, e, k] per clump — the clump's centre,
#             its edge factor `e` (1 deep inside a wood, shrinking toward the
#             edge and on the fringe past it, so no wood ends on a ruler line)
#             and `k` (0 wood, 1 scrub). The centres come off a hex lattice
#             over the whole map with a fixed blake2b jitter (no RNG, no
#             clock), so neighbouring woods share one lattice and never
#             double up; scrub rides a wider lattice at half density and
#             keeps out of the woods. Every centre stands clear of the
#             streets, the highway, the trails, the creeks and the river, the
#             rail, every building, every parking area and pitch, and every
#             tree the pack already carries. The clump's crowns, scale, turn
#             and tint are the runtime's.
#
# The trapezoids come from a scanline decomposition, exact for any rings: the
# z of every vertex in the tile is a scanline, and between two neighbouring
# scanlines every boundary is a straight line, so the patch minus everything
# above it is a set of trapezoids. Collinear neighbours are merged back into
# one, so a field cut by forty scanlines is still four corners. Every numeric
# array goes into the pack as one base64 blob (`_lc_f32`, `_lc_i32`): the pack
# is written one value per line, so a blob is a third of the bytes and the
# engine decodes it in one call.
LANDCOVER_TAGS = (
    ("natural", "wood", "wood"),
    ("natural", "scrub", "scrub"),
    ("natural", "grassland", "prairie"),
    ("natural", "wetland", "wetland"),
    ("landuse", "forest", "wood"),
    ("landuse", "meadow", "prairie"),
    ("landuse", "farmland", "farmland"),
)
## The kinds as the pack indexes them, lowest ground priority first (a later
## kind's ground is drawn over an earlier one's where the mapped patches
## overlap). Must agree with AmesLandcover.KINDS.
LANDCOVER_KINDS = ("farmland", "prairie", "scrub", "wood", "wetland", "infield",
                   "infield_grass")
## Swatches per kind — the runtime palette's size (AmesLandcover.SWATCHES).
## Farmland carries nine: four greens, three straw tans, two furrow browns.
LANDCOVER_SWATCHES = {"farmland": 9, "prairie": 3, "scrub": 2, "wood": 3,
                      "wetland": 2, "infield": 1, "infield_grass": 1}
LANDCOVER_TILE_M = 256.0      ## the ground mesh and the tint cell (the bake's chunk)
LANDCOVER_FIELD_CELL_M = 512.0  ## farmland changes swatch every half kilometre
LANDCOVER_SIMPLIFY_M = 2.0    ## outline tolerance (Douglas–Peucker)
LANDCOVER_PITCH_SIMPLIFY_M = 0.5
LANDCOVER_MIN_M2 = 20.0       ## a patch smaller than this after clipping is noise
## The soft kinds — woods, scrub, wetland — get a ragged outline: no wood ends
## on a ruler line.
LANDCOVER_SOFT = ("wood", "scrub", "wetland")
LANDCOVER_RAGGED_STEP_M = 14.0  ## one tooth every this far along the outline
LANDCOVER_RAGGED_DEPTH_M = 9.0  ## pushed in by up to this much (under the crowns)
INF_REACH = 1e9
PRAIRIE_PARK = "Ada Hayden Heritage Park"
INFIELD_PARK = "Brookside Park"
INFIELD_R = 12.5             ## the dirt circle round the bases (estimate: the aerial's rings are 12-13 m)
INFIELD_GRASS_R = 5.0        ## the grass diamond inside it
## The centre of each of Brookside's four dirt infields, x and z in pack
## metres, read off a true-projection USGS aerial (public domain; the survey's
## `_tools/aerial_true.py`, 0.25 m/px, 2026-12-26) to about ±2 m: ESTIMATES.
## No rule off the pitch polygons fits — on three diamonds the dirt sits
## 10-20 m north of the pitch's centre of area, on the fourth well into its
## wide outfield — so the four are placed by hand, like the highway's groves.
INFIELD_DIRT = {
    "way/188287513": (1407.4, -742.2),
    "way/188287514": (1318.9, -865.6),
    "way/188287515": (1330.7, -951.7),
    "way/847010445": (1304.0, -780.0),
}
WOOD_PITCH_M = 24.0           ## the wood lattice: clump centre to clump centre
WOOD_EDGE_M = 30.0            ## the clumps shrink over this band inside a wood's edge
WOOD_FRINGE_M = 22.0          ## and scatter this far past it
WOOD_FRINGE_CHANCE = 0.75
SCRUB_PITCH_M = 32.0          ## scrub is thinner...
SCRUB_CHANCE = 0.5            ## ...and half as dense
CLUMP_CLEAR_M = 10.0          ## centre to any pavement edge, wall, shore or lot line
CLUMP_TREE_CLEAR_M = 11.0     ## centre to a tree the pack already carries
LC_CELL = 40.0                ## the keep-out index's cell
## (T-302) Ames High's stadium in game metres, as scripts/landmarks/ames_high.gd
## builds it: the centre of the football pitch OSM maps (way 199421736), the
## turn of its long axis from east toward south in degrees, half the straights'
## length and the outer radius of the eight lanes round it; then how far the
## stands and their roof reach past that ring. OSM holds the pitch alone, so
## without this the woods stand on the track and through the stands.
AMES_HIGH_STADIUM = (1289.6, -1781.9, 19.75, 46.0, 45.5)
AMES_HIGH_STAND_M = 13.5


def _core_box_local():
    """The core box in planar pack metres: (x0, z0, x1, z1), z0 north."""
    return ((CORE[0] - ORIGIN_LON) * M_PER_DEG_LON,
            -(CORE[3] - ORIGIN_LAT) * M_PER_DEG_LAT,
            (CORE[2] - ORIGIN_LON) * M_PER_DEG_LON,
            -(CORE[1] - ORIGIN_LAT) * M_PER_DEG_LAT)


def _ames_high_ring(segments=24):
    """(T-302) The outer edge of Ames High's track: two straights joined by
    semicircles, as the landmark draws it, in game metres."""
    cx, cz, turn, half, radius = AMES_HIGH_STADIUM
    a = math.radians(turn)
    dx, dz = math.cos(a), math.sin(a)    ## down the pitch's axis, toward its east end
    nx, nz = -math.sin(a), math.cos(a)   ## across it, toward the south-east straight
    pts = []
    for end, start in ((1.0, -90.0), (-1.0, 90.0)):
        for i in range(segments + 1):
            t = math.radians(start + 180.0 * i / segments)
            along = end * half + math.cos(t) * radius
            across = math.sin(t) * radius
            pts.append((cx + dx * along + nx * across, cz + dz * along + nz * across))
    return pts


def _lc_dedup(ring):
    """Consecutive duplicates dropped, the closing point removed."""
    out = []
    for p in ring:
        if not out or math.hypot(p[0] - out[-1][0], p[1] - out[-1][1]) > 1e-7:
            out.append((float(p[0]), float(p[1])))
    while len(out) > 1 and math.hypot(out[0][0] - out[-1][0],
                                     out[0][1] - out[-1][1]) <= 1e-7:
        out.pop()
    return out


def _lc_clip(ring, box):
    """A closed ring clipped to `box`; [] when nothing is left."""
    if len(ring) < 3:
        return []
    return _lc_dedup(_clip_rect(list(ring), box[0], box[1], box[2], box[3]))


def _dp_open(pts, eps):
    """Douglas–Peucker on an open polyline (iterative; the first and the last
    point stay)."""
    keep = [False] * len(pts)
    keep[0] = keep[-1] = True
    stack = [(0, len(pts) - 1)]
    while stack:
        a, b = stack.pop()
        if b <= a + 1:
            continue
        ax, az = pts[a]
        dx, dz = pts[b][0] - ax, pts[b][1] - az
        l2 = dx * dx + dz * dz
        worst, at = -1.0, -1
        for i in range(a + 1, b):
            px, pz = pts[i]
            if l2 <= 1e-12:
                d2 = (px - ax) ** 2 + (pz - az) ** 2
            else:
                t = max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / l2))
                d2 = (px - (ax + t * dx)) ** 2 + (pz - (az + t * dz)) ** 2
            if d2 > worst:
                worst, at = d2, i
        if worst > eps * eps:
            keep[at] = True
            stack.append((a, at))
            stack.append((at, b))
    return [p for p, k in zip(pts, keep) if k]


def _lc_simplify(ring, eps):
    """A closed ring simplified to `eps`, starting at the vertex farthest from
    vertex 0 so the split is never a corner. A ring that would lose half its
    area keeps every vertex."""
    n = len(ring)
    if n <= 4:
        return list(ring)
    far = max(range(n), key=lambda i: (ring[i][0] - ring[0][0]) ** 2
              + (ring[i][1] - ring[0][1]) ** 2)
    out = _lc_dedup(_dp_open(ring[far:] + ring[:far + 1], eps))
    if len(out) < 3 or abs(_ring_area(out)) < 0.5 * abs(_ring_area(ring)):
        return list(ring)
    return out


def _lc_round(ring):
    """Pack metres at two decimals (the pack's own `poly_local` precision)."""
    out = _lc_dedup([(round(p[0], 2), round(p[1], 2)) for p in ring])
    return out if len(out) >= 3 else []


def _lc_ragged(pid, ring):
    """A soft kind's outline (LANDCOVER_SOFT), resampled every
    LANDCOVER_RAGGED_STEP_M and pushed IN by a hashed 0..LANDCOVER_RAGGED_DEPTH_M
    (the roll keyed by the patch's id and the vertex's place), so a wood's
    floor ends under its crowns instead of on the mapper's line. Only in: the
    floor never leaves the mapped patch. A push never takes more than 45 % of
    the way to the ring's farther side, so a narrow strip keeps its width and
    nothing folds over it. Fields and prairie keep their mapped outlines: a
    field edge IS a ruler line."""
    n = len(ring)
    cum = [0.0]
    for i in range(n):
        a, b = ring[i], ring[(i + 1) % n]
        cum.append(cum[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    per = cum[-1]
    count = max(n, int(per // LANDCOVER_RAGGED_STEP_M))
    out = []
    for k in range(count):
        s = per * k / count
        i = min(n - 1, max(0, bisect.bisect_right(cum, s) - 1))
        a, b = ring[i], ring[(i + 1) % n]
        seg = cum[i + 1] - cum[i]
        t = 0.0 if seg <= 1e-9 else (s - cum[i]) / seg
        px, pz = a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])
        length = math.hypot(b[0] - a[0], b[1] - a[1])
        if length <= 1e-9:
            continue
        nx, nz = (b[1] - a[1]) / length, -(b[0] - a[0]) / length
        if _outline_has(px + nx, pz + nz, ring):
            nx, nz = -nx, -nz  ## That way was inward.
        reach = INF_REACH
        p_out = (px + nx * 0.05, pz + nz * 0.05)
        for j in range(n):
            c, d = ring[j], ring[(j + 1) % n]
            if math.hypot(c[0] - px, c[1] - pz) < 1.5 * LANDCOVER_RAGGED_STEP_M \
                    and math.hypot(d[0] - px, d[1] - pz) < 1.5 * LANDCOVER_RAGGED_STEP_M:
                continue  ## The edge the point sits on, and its neighbours.
            reach = min(reach, _pt_seg_dist(p_out, c, d))
        amp = min(LANDCOVER_RAGGED_DEPTH_M, 0.45 * reach)
        push = -amp * _lc_roll("rag", pid, k)
        out.append((px + nx * push, pz + nz * push))
    out = _lc_round(out)
    return out if len(out) >= 3 and abs(_ring_area(out)) > 0.5 * abs(_ring_area(ring)) else ring


def _lc_bbox(ring):
    return (min(p[0] for p in ring), min(p[1] for p in ring),
            max(p[0] for p in ring), max(p[1] for p in ring))


def _lc_grow(bb, m):
    return (bb[0] - m, bb[1] - m, bb[2] + m, bb[3] + m)


def _lc_roll(*parts):
    """A blake2b roll in [0, 1): fixed input, fixed output (the T-304 recipe)."""
    h = hashlib.blake2b(("T-312:" + ":".join(str(p) for p in parts)).encode(),
                        digest_size=8).digest()
    return int.from_bytes(h, "big") / 18446744073709551616.0


def _lc_f32(values):
    """Floats as little-endian float32 in base64. The pack is written one value
    per line, so a numeric array of thousands of numbers costs a line each;
    one blob costs one line, a third of the bytes, and the engine decodes it
    in one call (AmesDataPack.landcover_*)."""
    return base64.b64encode(struct.pack("<%df" % len(values), *values)).decode("ascii")


def _lc_i32(values):
    """Integers the same way, four bytes each: a ground quad's corners in
    decimetres from its tile's north-west corner (0..2560), exact to 10 cm."""
    return base64.b64encode(struct.pack("<%di" % len(values), *values)).decode("ascii")


def _lc_pack(landcover):
    """The layer as the pack carries it: every numeric array one blob. A
    ground part is its quads' four corners as x, z in decimetres from the
    tile's corner (the height is the runtime's, AmesLandcover.GROUND_Y); a
    clump is [x, z, edge factor, kind] as float32."""
    polygons = []
    for e in landcover["polygons"]:
        rec = {"id": e["id"], "kind": e["kind"], "name": e["name"], "area_m2": e["area_m2"],
               "ring": _lc_f32([c for p in e["ring"] for c in p])}
        if e.get("holes"):
            rec["holes"] = [_lc_f32([c for p in h for c in p]) for h in e["holes"]]
        polygons.append(rec)
    tiles = []
    for t in landcover["ground"]["tiles"]:
        ox, oz = t["tile"][0] * LANDCOVER_TILE_M, t["tile"][1] * LANDCOVER_TILE_M
        parts = []
        for p in t["parts"]:
            q = p["q"]
            v = []
            for i in range(0, len(q), 8):
                for k in range(4):
                    v.append(int(round((q[i + 2 * k] - ox) * 10.0)))
                    v.append(int(round((q[i + 2 * k + 1] - oz) * 10.0)))
            parts.append({"k": p["k"], "c": p["c"], "v": _lc_i32(v)})
        tiles.append({"tile": t["tile"], "parts": parts})
    return polygons, {"source": landcover["ground"]["source"], "tiles": tiles}, {
        "source": landcover["clumps"]["source"],
        "v": _lc_f32([c for p in landcover["clumps"]["points"] for c in p]),
    }


class _LcKeep:
    """Everything a clump must stand clear of, in LC_CELL cells: line keep-outs
    (streets, the highway, trails, creeks, rail) by their reach, ring keep-outs
    (lakes, the river, lots, pitches) by their reach and an inside test,
    building boxes grown by their margin, and every tree the pack carries."""

    def __init__(self):
        self.segs = {}      ## cell -> [(a, b, limit)]
        self.rings = {}     ## cell -> [slabs]: the inside test of every ring filed here
        self.boxes = {}     ## cell -> [(x0, z0, x1, z1)]
        self.stood = {}     ## cell -> [(x, z)]

    def _cells(self, lo, hi):
        for ix in range(int(lo[0] // LC_CELL), int(hi[0] // LC_CELL) + 1):
            for iz in range(int(lo[1] // LC_CELL), int(hi[1] // LC_CELL) + 1):
                yield ix, iz

    def lay(self, a, b, limit):
        a, b = tuple(a), tuple(b)
        for cell in self._cells((min(a[0], b[0]) - limit, min(a[1], b[1]) - limit),
                                (max(a[0], b[0]) + limit, max(a[1], b[1]) + limit)):
            self.segs.setdefault(cell, []).append((a, b, limit))

    def lay_run(self, run, limit):
        for a, b in zip(run, run[1:]):
            self.lay(a, b, limit)

    def ring(self, ring, limit, slab=8.0):
        """A ring as a keep-out: nothing within `limit` of its edge, nothing
        inside it (even-odd over the edges that straddle the point's z-slab)."""
        if len(ring) < 3:
            return
        closed = list(ring) + [ring[0]]
        self.lay_run(closed, limit)
        slabs = {}
        for a, b in zip(closed, closed[1:]):
            for s in range(int(min(a[1], b[1]) // slab), int(max(a[1], b[1]) // slab) + 1):
                slabs.setdefault(s, []).append((a, b))
        bb = _lc_bbox(ring)
        for cell in self._cells((bb[0], bb[1]), (bb[2], bb[3])):
            self.rings.setdefault(cell, []).append(slabs)

    def box(self, x0, z0, x1, z1):
        for cell in self._cells((x0, z0), (x1, z1)):
            self.boxes.setdefault(cell, []).append((x0, z0, x1, z1))

    def tree(self, p):
        self.stood.setdefault((int(p[0] // LC_CELL), int(p[1] // LC_CELL)), []).append(tuple(p))

    @staticmethod
    def _inside(x, z, slabs, slab=8.0):
        inside = False
        for a, b in slabs.get(int(z // slab), ()):
            if (a[1] > z) != (b[1] > z) and x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) + a[0]:
                inside = not inside
        return inside

    def clear(self, p, tree_reach=CLUMP_TREE_CLEAR_M):
        """TRUE when a clump centred at `p` stands clear of everything."""
        x, z = p
        cell = (int(x // LC_CELL), int(z // LC_CELL))
        for a, b, limit in self.segs.get(cell, ()):
            if _pt_seg_dist(p, a, b) < limit:
                return False
        for x0, z0, x1, z1 in self.boxes.get(cell, ()):
            if x0 <= x <= x1 and z0 <= z <= z1:
                return False
        for slabs in self.rings.get(cell, ()):
            if self._inside(x, z, slabs):
                return False
        cx, cz = cell
        for ix in (cx - 1, cx, cx + 1):
            for iz in (cz - 1, cz, cz + 1):
                for q in self.stood.get((ix, iz), ()):
                    if math.hypot(x - q[0], z - q[1]) < tree_reach:
                        return False
        return True


def landcover_polygons(nodes, ways, rels, parks):
    """The mapped patches, clipped and simplified, highest ground priority
    first (the order the ground pass reads them in): Ada Hayden's park polygon
    as prairie and Brookside's four infields join the OSM stock."""
    box = _core_box_local()
    out = []

    def add(pid, kind, name, ring, holes):
        ring = _lc_round(_lc_simplify(_lc_clip(ring, box), LANDCOVER_SIMPLIFY_M))
        if len(ring) < 3:
            return None
        if kind in LANDCOVER_SOFT:
            ring = _lc_ragged(pid, ring)
        kept = []
        for h in holes:
            h2 = _lc_round(_lc_simplify(_lc_clip(h, box), LANDCOVER_SIMPLIFY_M))
            if len(h2) >= 3:
                kept.append(h2)
        area = abs(_ring_area(ring)) - sum(abs(_ring_area(h)) for h in kept)
        if area < LANDCOVER_MIN_M2:
            return None
        rec = {"id": pid, "kind": kind, "name": name or None, "ring": [[p[0], p[1]] for p in ring],
               "area_m2": round(area), "priority": LANDCOVER_KINDS.index(kind)}
        if kept:
            rec["holes"] = [[[p[0], p[1]] for p in h] for h in kept]
        out.append(rec)
        return rec

    # Brookside's diamonds, so the woods keep off them: every closed pitch.
    pitches = []
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        if t.get("leisure") != "pitch":
            continue
        pts = way_pts(w, nodes)
        if len(pts) < 4 or not is_closed(pts):
            continue
        ring = _lc_round(_lc_simplify(_lc_clip(_local_ring(w.get("nodes", []), nodes), box),
                                       LANDCOVER_PITCH_SIMPLIFY_M))
        if len(ring) >= 3:
            pitches.append({"id": "way/%d" % wid, "tags": t, "ring": ring})
    brookside = None
    for e in parks:
        if e.get("name") == INFIELD_PARK:
            brookside = [tuple(p) for p in e["polygon"]]
            break
    if brookside is None:
        raise SystemExit(f"landcover: the pack carries no park named {INFIELD_PARK}")
    hayden = None
    for e in parks:
        if e.get("name") == PRAIRIE_PARK:
            hayden = e
    if hayden is None:
        raise SystemExit(f"landcover: the pack carries no park named {PRAIRIE_PARK}")
    hayden_ring = [tuple(p) for p in hayden["polygon"]]

    # The mapped stock. Ways first, then every relation ring; the order only
    # decides the stable sort below, priority first, then id.
    stock = []
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        for key, value, kind in LANDCOVER_TAGS:
            if t.get(key) != value:
                continue
            pts = way_pts(w, nodes)
            if len(pts) >= 4 and is_closed(pts):
                stock.append(("way/%d" % wid, kind, (t.get("name") or "").strip(),
                              _local_ring(w.get("nodes", []), nodes), []))
            break
    for rid in sorted(rels):
        r = rels[rid]
        t = r.get("tags") or {}
        for key, value, kind in LANDCOVER_TAGS:
            if t.get(key) != value:
                continue
            outers, inners = [], []
            for role, dest in (("outer", outers), ("inner", inners)):
                id_lists = [[n for n in ways[m["ref"]].get("nodes", [])]
                            for m in r.get("members", [])
                            if m.get("type") == "way" and m.get("ref") in ways
                            and (m.get("role") or "outer") == role]
                for chain in _stitch_chains(id_lists):
                    ring = _local_ring(chain, nodes)
                    if len(ring) >= 3:
                        dest.append(ring)
            for k, ring in enumerate(outers):
                stock.append(("relation/%d%s" % (rid, "" if len(outers) == 1 else "/%d" % k), kind,
                              (t.get("name") or "").strip(), ring, inners))
            break

    prairie_in_park = 0
    for pid, kind, name, ring, holes in stock:
        c = (sum(p[0] for p in ring) / len(ring), sum(p[1] for p in ring) / len(ring))
        if kind == "prairie" and _outline_has(c[0], c[1], hayden_ring):
            prairie_in_park += 1  # the park polygon already paints it.
            continue
        add(pid, kind, name, ring, holes)
    # Ada Hayden as prairie, its lake the hole the pack carries.
    add("park/ada_hayden", "prairie", PRAIRIE_PARK, hayden_ring,
        [[tuple(p) for p in h] for h in hayden.get("holes", [])])
    infields = []
    for pitch in pitches:
        pid = pitch["id"]
        if pitch["tags"].get("sport") != "baseball" or pid not in INFIELD_DIRT:
            continue
        ring = pitch["ring"]
        cx, cz = INFIELD_DIRT[pid]
        if not _outline_has(cx, cz, ring) or not _outline_has(cx, cz, brookside):
            raise SystemExit(f"landcover: the infield of {pid} at ({cx}, {cz}) is not on its "
                             f"pitch inside {INFIELD_PARK} — the outline or the estimate moved")
        for kind, radius in (("infield", INFIELD_R), ("infield_grass", INFIELD_GRASS_R)):
            disc = [(cx + radius * math.cos(math.tau * k / 16.0),
                     cz + radius * math.sin(math.tau * k / 16.0)) for k in range(16)]
            add("pitch/%s:%s" % (pid.split("/")[1], kind), kind, None, disc, [])
        infields.append([round(cx, 2), round(cz, 2), pid])
    if len(infields) != len(INFIELD_DIRT) or len(infields) != 4:
        raise SystemExit(f"landcover: {len(infields)} of {len(INFIELD_DIRT)} baseball infields "
                         f"placed in {INFIELD_PARK}, want 4")
    ## Highest ground priority first, then id.
    out.sort(key=lambda e: (-e["priority"], e["id"]))
    return out, pitches, infields, prairie_in_park


def _slab_edges(ring, z0, z1, zm):
    """The edges of `ring` that span the slab [z0, z1] (they cross its midline
    and no vertex lies inside it): (xa, xb), the x of each at z0 and at z1."""
    out = []
    n = len(ring)
    for i in range(n):
        ax, az = ring[i]
        bx, bz = ring[(i + 1) % n]
        if (az > zm) == (bz > zm) or az == bz:
            continue
        lo, hi = (ax, bx) if ax <= bx else (bx, ax)
        out.append((min(max(ax + (z0 - az) * (bx - ax) / (bz - az), lo), hi),
                    min(max(ax + (z1 - az) * (bx - ax) / (bz - az), lo), hi)))
    return out


def _beams(edges):
    """Spanning edges sorted by x, paired: the beams inside the ring."""
    xs = sorted(edges)
    return [(xs[i][0], xs[i + 1][0], xs[i][1], xs[i + 1][1])
            for i in range(0, len(xs) - 1, 2)]


def _cut_beams(pieces, hole, z0, z1):
    """Beams minus the beams of ONE other ring (both disjoint and sorted; every
    side keeps its order across the slab, so each remainder is one beam)."""
    out = []
    for sa0, sb0, sa1, sb1 in pieces:
        left0, left1 = sa0, sa1
        for ha0, hb0, ha1, hb1 in hole:
            if hb0 <= left0 and hb1 <= left1:
                continue  ## the hole ends before what is left of the piece begins.
            if ha0 >= sb0 and ha1 >= sb1:
                break     ## the hole begins past the piece's right side: so do the rest.
            if ha0 - left0 + ha1 - left1 > 1e-7:
                out.append((left0, ha0, left1, ha1))
            left0, left1 = hb0, hb1
        if sb0 - left0 + sb1 - left1 > 1e-7:
            out.append((left0, sb0, left1, sb1))
    return out


def _lc_ground(ring, holes, box):
    """`ring` minus `holes` inside `box`, as trapezoids (P0, P1 at the north
    edge, P2, P3 at the south one), collinear neighbours merged.
    A scanline decomposition: between two neighbouring scanlines every edge is
    a straight line, so the patch minus everything above it is a set of beams.
    The z of every vertex is a scanline, and so is the z where two spanning
    edges cross inside a vertex-free slab — there the order of the sides
    changes, so a beam would end or begin between scanlines."""
    rings = [r for r in [ring] + list(holes) if len(r) >= 3]
    zs = sorted({round(p[1], 7) for r in rings for p in r} | {box[1], box[3]})
    traps = []
    for za, zb in zip(zs, zs[1:]):
        if zb - za < 1e-7:
            continue
        zm = (za + zb) * 0.5
        lines = [e for r in rings for e in _slab_edges(r, za, zb, zm)]
        cuts = []
        for i in range(len(lines)):
            for j in range(i + 1, len(lines)):
                d0 = lines[j][0] - lines[i][0]
                d1 = lines[j][1] - lines[i][1]
                if d0 * d1 < 0.0:
                    cuts.append(za + (zb - za) * d0 / (d0 - d1))
        slab_zs = sorted({za, zb} | {round(c, 7) for c in cuts})
        for z0, z1 in zip(slab_zs, slab_zs[1:]):
            if z1 - z0 < 1e-7:
                continue
            zm = (z0 + z1) * 0.5
            pieces = _beams(_slab_edges(ring, z0, z1, zm))
            for h in holes:
                if not pieces:
                    break
                beams = _beams(_slab_edges(h, z0, z1, zm))
                if beams:
                    pieces = _cut_beams(pieces, beams, z0, z1)
            for xa0, xb0, xa1, xb1 in pieces:
                traps.append((xa0, z0, xb0, z0, xb1, z1, xa1, z1))
    groups = {}
    for t in traps:
        dz = t[5] - t[1]
        sl, sr = (t[6] - t[0]) / dz, (t[4] - t[2]) / dz
        key = (round(t[0] - sl * t[1], 2), round(sl, 4), round(t[2] - sr * t[1], 2), round(sr, 4))
        groups.setdefault(key, []).append(t)
    out = []
    for ts in groups.values():
        ts.sort(key=lambda t: t[1])
        cur = list(ts[0])
        for t in ts[1:]:
            if abs(t[1] - cur[5]) < 1e-6 and abs(t[0] - cur[6]) < 0.02 and abs(t[2] - cur[4]) < 0.02:
                cur[4], cur[5], cur[6], cur[7] = t[4], t[5], t[6], t[7]
            else:
                out.append(tuple(cur))
                cur = list(t)
        out.append(tuple(cur))
    return out


def landcover_ground(polygons, pitches, water, parking):
    """The ground per 256 m tile: {"tile": [tx, tz], "parts": [{"k", "c", "q"}]}.
    Every part is cut away under the pack's water and every mapped parking
    area; the ground kinds are cut away under every mapped pitch (a mown
    field stays lawn — the infields alone are painted back on their own
    pitches) and under every higher patch in the tile (its outer ring: a
    clearing mapped inside a wood stays the lawn under it)."""
    T = LANDCOVER_TILE_M

    def table_of(rings):
        """Tile -> the rings whose bounding box touches it."""
        table = {}
        for ring in rings:
            x0, z0, x1, z1 = _lc_bbox(ring)
            for tx in range(int(math.floor(x0 / T)), int(math.floor(x1 / T)) + 1):
                for tz in range(int(math.floor(z0 / T)), int(math.floor(z1 / T)) + 1):
                    table.setdefault((tx, tz), []).append(ring)
        return table

    paved = []
    for w in water:
        if w.get("polygon"):
            paved.append([tuple(p) for p in w["polygon"]])
    for lot in parking:
        if lot.get("polygon") and lot["area_m2"] > 0.0:
            paved.append([tuple(p) for p in lot["polygon"]])
    paved_table = table_of(paved)
    mown = LANDCOVER_KINDS.index("infield")
    pitch_table = table_of([p["ring"] for p in pitches])
    patches = [{"ring": [tuple(p) for p in e["ring"]],
                "holes": [[tuple(p) for p in h] for h in e.get("holes", [])],
                "k": e["priority"]} for e in polygons]
    ## Highest priority first: `polygons` comes sorted, so every tile's list is.
    poly_table = {}
    for p in patches:
        for tile in table_of([p["ring"]]):
            poly_table.setdefault(tile, []).append(p)
    tiles = []
    quads = 0
    for (tx, tz) in sorted(poly_table):
        tb = (tx * T, tz * T, (tx + 1) * T, (tz + 1) * T)
        paved_here = [h for h in (_lc_clip(c, tb) for c in paved_table.get((tx, tz), ()))
                      if len(h) >= 3]
        mown_here = [h for h in (_lc_clip(c, tb) for c in pitch_table.get((tx, tz), ()))
                     if len(h) >= 3]
        parts = []
        ## A patch is cut by every patch ABOVE it in the tile, never by its own
        ## kind: two overlapping woods are one wood.
        for i, poly in enumerate(poly_table[(tx, tz)]):
            ring = _lc_clip(poly["ring"], tb)
            if len(ring) < 3:
                continue
            holes = [h for h in (_lc_clip(h, tb) for h in poly["holes"]) if len(h) >= 3]
            for higher in poly_table[(tx, tz)][:i]:
                if higher["k"] > poly["k"]:
                    holes.append(_lc_clip(higher["ring"], tb))
            traps = _lc_ground(ring, holes + paved_here + (mown_here if poly["k"] < mown else []), tb)
            if not traps:
                continue
            q = []
            for t in traps:
                if ((t[2] - t[0]) + (t[4] - t[6])) * (t[5] - t[1]) < 0.01:
                    continue  ## a sliver: thinner than a centimetre
                for v in t:
                    q.append(round(v, 2))
            if q:
                parts.append({"k": poly["k"], "c": _lc_tint(poly["k"], tx, tz), "q": q})
                quads += len(q) // 8
        if parts:
            tiles.append({"tile": [tx, tz], "parts": parts})
    return tiles, quads


def _lc_tint(kind_index, tx, tz):
    """The swatch of the kind's palette for the tile's swatch cell (farmland
    changes every half kilometre, everything else per tile)."""
    kind = LANDCOVER_KINDS[kind_index]
    if LANDCOVER_SWATCHES[kind] <= 1:
        return 0
    if kind == "farmland":
        tx, tz = int(math.floor(tx * LANDCOVER_TILE_M / LANDCOVER_FIELD_CELL_M)), \
            int(math.floor(tz * LANDCOVER_TILE_M / LANDCOVER_FIELD_CELL_M))
    return int(_lc_roll("tint", kind, tx, tz) * LANDCOVER_SWATCHES[kind])


def _lc_lattice(box, pitch):
    """A hex lattice over the box: (i, j, x, z), unjittered, origin-anchored."""
    h = pitch * math.sqrt(3.0) * 0.5
    for j in range(int(math.floor(box[1] / h)), int(math.ceil(box[3] / h)) + 1):
        z = j * h
        for i in range(int(math.floor(box[0] / pitch)) - 1, int(math.ceil(box[2] / pitch)) + 1):
            yield i, j, (i + 0.5 * (j & 1)) * pitch, z


def landcover_clumps(polygons, keep, box):
    """Where the woods stand: [x, z, e, k] per clump off the lattice, every one
    held to the keep-outs. Wood first, then scrub on its own lattice, kept out
    of the woods."""
    T = LANDCOVER_TILE_M
    kinds = {name: [] for name in ("wood", "scrub", "wetland")}
    for e in polygons:
        if e["kind"] in kinds:
            r = [tuple(p) for p in e["ring"]]
            kinds[e["kind"]].append({"ring": r, "holes": [[tuple(p) for p in h] for h in e.get("holes", [])],
                                     "bb": _lc_bbox(r)})
    table = {}
    for name, polys in kinds.items():
        for poly in polys:
            bb = _lc_grow(poly["bb"], WOOD_FRINGE_M)
            for tx in range(int(math.floor(bb[0] / T)), int(math.floor(bb[2] / T)) + 1):
                for tz in range(int(math.floor(bb[1] / T)), int(math.floor(bb[3] / T)) + 1):
                    table.setdefault((name, tx, tz), []).append(poly)

    def lookup(name, x, z):
        return table.get((name, int(math.floor(x / T)), int(math.floor(z / T))), ())

    def inside_any(polys, p):
        return any(_outline_has(p[0], p[1], q["ring"]) and not any(
            _outline_has(p[0], p[1], h) for h in q["holes"]) for q in polys)

    def edge_dist(polys, p):
        return min(_ring_gap(p[0], p[1], q["ring"]) for q in polys)

    def jittered(i, j, x, z, pitch):
        h = hashlib.blake2b(("T-312:jitter:%d:%d" % (i, j)).encode(), digest_size=8).digest()
        return (x + (int.from_bytes(h[:4], "big") / 4294967296.0 - 0.5) * 0.6 * pitch,
                z + (int.from_bytes(h[4:], "big") / 4294967296.0 - 0.5) * 0.6 * pitch * 0.866)

    points = []
    fringe = 0
    for i, j, x, z in _lc_lattice(box, WOOD_PITCH_M):
        p = jittered(i, j, x, z, WOOD_PITCH_M)
        near = lookup("wood", p[0], p[1])
        if not near:
            continue
        dist = edge_dist(near, p)
        if inside_any(near, p):
            e = 0.68 + 0.32 * min(1.0, dist / WOOD_EDGE_M)
            chance = 1.0
        elif dist <= WOOD_FRINGE_M:
            ## The fringe: scattered outliers past the mapped edge, thinning
            ## with distance, and never into a wetland.
            if inside_any(lookup("wetland", p[0], p[1]), p):
                continue
            e = 0.62 - 0.15 * dist / WOOD_FRINGE_M
            chance = WOOD_FRINGE_CHANCE * (1.0 - dist / WOOD_FRINGE_M)
        else:
            continue
        if chance < 1.0 and _lc_roll("fringe", i, j) >= chance:
            continue
        if not keep.clear(p):
            continue
        points.append([round(p[0], 2), round(p[1], 2), round(e, 2), 0])
        keep.tree(p)
        fringe += 0 if chance == 1.0 else 1
    scrub_n = 0
    for i, j, x, z in _lc_lattice(box, SCRUB_PITCH_M):
        p = jittered(i, j, x, z, SCRUB_PITCH_M)
        near = lookup("scrub", p[0], p[1])
        if not near or not inside_any(near, p):
            continue
        if inside_any(lookup("wood", p[0], p[1]), p) or inside_any(lookup("wetland", p[0], p[1]), p):
            continue
        if _lc_roll("scrub", i, j) >= SCRUB_CHANCE:
            continue
        if not keep.clear(p):
            continue
        e = 0.6 + 0.4 * min(1.0, edge_dist(near, p) / WOOD_EDGE_M)
        points.append([round(p[0], 2), round(p[1], 2), round(e, 2), 1])
        keep.tree(p)
        scrub_n += 1
    return points, fringe, scrub_n


def build_landcover(nodes, ways, rels, parks, water, streets, buildings, trees,
                    planted, street_trees, parking, trails, rail, highway, highway_trees):
    """(T-312) The landcover layer: {polygons, ground, clumps, infields}."""
    box = _core_box_local()
    polygons, pitches, infields, prairie_in_park = landcover_polygons(nodes, ways, rels, parks)
    tiles, quads = landcover_ground(polygons, pitches, water, parking)
    keep = _LcKeep()
    for st in streets:
        keep.lay_run(st["points"], float(st["width_m"]) * 0.5 + CLUMP_CLEAR_M)
    for e in highway:
        keep.lay_run(e["points"], float(e["width_m"]) * 0.5 + CLUMP_CLEAR_M)
    for t in trails:
        keep.lay_run(t["points"], TRAIL_STRIPE_M.get(t.get("kind"), 2.0) * 0.5 + CLUMP_CLEAR_M)
    for w in water:
        for run in w.get("centerlines", []):
            keep.lay_run(run, CREEK_RIBBON_M * 0.5 + CLUMP_CLEAR_M)
        if w.get("polygon"):
            keep.ring([tuple(p) for p in w["polygon"]], CLUMP_CLEAR_M)
    for run in rail["centerlines"] + rail["branch_centerlines"]:
        keep.lay_run(run, 8.0 + CLUMP_CLEAR_M)
    for lot in parking:
        if lot.get("polygon") and lot["area_m2"] > 0.0:
            keep.ring([tuple(p) for p in lot["polygon"]], CLUMP_CLEAR_M)
    for pitch in pitches:
        keep.ring(pitch["ring"], CLUMP_CLEAR_M)
    ## (T-302) The ring of Ames High's track, turned with its pitch: nothing
    ## inside it, and nothing within the stands' reach and the clearance of it.
    keep.ring(_ames_high_ring(), CLUMP_CLEAR_M + AMES_HIGH_STAND_M)
    for b in buildings:
        c = b.get("centroid")
        if not c:
            continue
        bw, bd = b.get("bbox_m") or [8.0, 8.0]
        keep.box(c[0] - bw * 0.5 - CLUMP_CLEAR_M, c[1] - bd * 0.5 - CLUMP_CLEAR_M,
                 c[0] + bw * 0.5 + CLUMP_CLEAR_M, c[1] + bd * 0.5 + CLUMP_CLEAR_M)
    for q in list(trees) + list(planted["points"]) + list(street_trees["points"]) \
            + list(highway_trees["points"]):
        keep.tree(q)
    points, fringe, scrub_n = landcover_clumps(polygons, keep, box)
    return {
        "polygons": polygons,
        "quads": quads,
        "fringe": fringe,
        "scrub": scrub_n,
        "ground": {
            "source": "T-312 landcover ground: every mapped natural = wood / scrub / "
                      "grassland / wetland and landuse = farmland / meadow / forest "
                      "polygon, clipped to the core box and simplified to 2 m with its "
                      "multipolygon holes (distiller landcover_polygons), cut per 256 m "
                      "tile into trapezoids by a scanline decomposition and cut away "
                      "under the pack's water, every mapped parking area and pitch and "
                      "every higher patch. Ada Hayden Heritage Park's polygon joins as "
                      "prairie and Brookside Park's four baseball pitches as tan "
                      "infields. Colours are the runtime palette's (AmesLandcover); `c` "
                      "is a blake2b roll over the kind and the swatch cell.",
            "tiles": tiles,
        },
        "clumps": {
            "source": "T-312 woods: OSM maps woods as areas, not trees, so the "
                      "areas become crown clumps. Centres off a hex lattice with a "
                      "fixed blake2b jitter (distiller landcover_clumps) under "
                      "keep-outs; the edge factor `e` shrinks them toward a wood's "
                      "edge and scatters a fringe past it. A stand-in for the real "
                      "canopy, not a survey of it. Crowns, scale, turn and tint are "
                      "the runtime's.",
            "points": points,
        },
        "infields": infields,
        "prairie_in_park": prairie_in_park,
    }


# --- parking lots (T-182): the census §3 amenity=parking stock, verbatim ----
#
# Census rule (ames_census.py mode "campus", the parking census block): every
# amenity=parking WAY with a bbox center in core (polygon areas by shoelace;
# non-closed ways area 0) PLUS every cached tagged NODE with amenity=parking
# in core (area 0 — unmapped-position lot). That exact rule reproduces the
# census §3 record: 480 areas / 73.6 ha, 19 lots / 8.9 ha in the Iowa State
# Center tailgate zone (lat < 42.0225, lon −93.6445…−93.6260 — the game's
# tailgate stock). The `kind` field carries the OSM `parking` subtype —
# `street_side` / `lane` are the CURB bay stock the T-182 curb re-target
# marks the graph runs from; `surface` / `multi-storey` are the lot stock.

TAILGATE_LON_W = -93.6445  # census §3 tailgate window (lon W..E, lat < N)
TAILGATE_LON_E = -93.6260
TAILGATE_LAT_N = 42.0225


# OSM has none of the lots round Hilton and between Center Drive and Jack Trice
# Way. These are traced from the USGS National Map aerial (public domain), as
# x0, z0, x1, z1 in world metres. Since 2024 a building site covers part of the
# middle block; the lots are drawn as they were before it.
TRACED_LOTS = [
    ("hilton-north", 1183, 52, 1334, 132),
    ("hilton-south", 1192, 302, 1341, 332),
    ("center-1b", 1075, 377, 1170, 399), ("center-1c", 1192, 373, 1427, 402),
    ("center-2a", 976, 423, 1054, 502), ("center-2b", 1068, 418, 1170, 502),
    ("center-2c", 1192, 414, 1444, 500),
    ("center-3a", 976, 516, 1054, 604), ("center-3b", 1069, 516, 1170, 604),
    ("center-3c", 1192, 517, 1445, 601),
    ("center-4a", 946, 628, 1024, 682), ("center-4b", 1082, 625, 1170, 706),
    ("center-4c", 1198, 624, 1447, 706),
]


def traced_lots():
    out = []
    for name, x0, z0, x1, z1 in TRACED_LOTS:
        cx, cz = (x0 + x1) / 2.0, (z0 + z1) / 2.0
        out.append({
            "id": "traced/" + name, "kind": "surface", "name": None,
            "polygon": [[x0, z0], [x1, z0], [x1, z1], [x0, z1]],
            "area_m2": round((x1 - x0) * (z1 - z0)),
            "center": [cx, cz],
            "wgs84": [round(ORIGIN_LON + cx / M_PER_DEG_LON, 6),
                      round(ORIGIN_LAT - cz / M_PER_DEG_LAT, 6)],
        })
    return out


def build_parking(nodes, ways, tagged):
    entries = traced_lots()
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        if t.get("amenity") != "parking":
            continue
        pts = way_pts(w, nodes)
        if len(pts) < 3:
            continue
        c = bbox_center(pts)
        if not in_core(c):
            continue
        area = shoelace_m2(ring_of(pts)) if is_closed(pts) else 0.0
        cx, cz = to_local(*c)
        entries.append({
            "id": "way/" + str(wid),
            "kind": (t.get("parking") or "").strip() or None,
            "name": (t.get("name") or "").strip() or None,
            "polygon": poly_local(ring_of(pts)) if is_closed(pts) else [],
            "area_m2": round(area),
            "center": [cx, cz],
            "wgs84": [round(c[0], 6), round(c[1], 6)],
        })
    node_entries = []
    for nid in sorted(tagged):
        lon, lat, t = tagged[nid]
        if not isinstance(t, dict) or t.get("amenity") != "parking":
            continue
        if not in_core((lon, lat)):
            continue
        x, z = to_local(lon, lat)
        node_entries.append({
            "id": "node/" + str(nid),
            "kind": (t.get("parking") or "").strip() or None,
            "name": (t.get("name") or "").strip() or None,
            "polygon": [],
            "area_m2": 0,
            "center": [x, z],
            "wgs84": [round(lon, 6), round(lat, 6)],
        })
    entries.sort(key=lambda e: (-e["area_m2"], e["id"]))
    entries.extend(node_entries)
    return entries


def parking_tailgate(lots):
    """The census §3 tailgate-zone slice (the game's tailgate stock)."""
    return [e for e in lots
            if e["wgs84"][1] < TAILGATE_LAT_N
            and TAILGATE_LON_W < e["wgs84"][0] < TAILGATE_LON_E]


# --- POIs: the 48 venues (VENUES.md) + the landmark list (LANDMARKS §5) ----
#
# Anchors resolve at distill time from the COMMITTED data:
#   ("way", id)      -> footprint bbox center from ames_merged.json
#   ("relation", id) -> bbox center over member ways (ames_merged.json)
#   ("node", id)     -> position from census/tagged-nodes-core.json
#   ("lit", (lon,lat)) -> literal coordinate recorded in a committed survey doc
#   None             -> unplaced (the survey records no position; addr kept)
# Every row names the committed doc it came from. T-171 is data plumbing over
# the survey — no new research, no invented coordinates.

CAMPUS_ANCHOR_TRIAD_LAT = 42.02278  # Lincoln Way (verification §1)
WELCH_LON = -93.65015               # Welch centerline (verification §1)


def _venue(slug, name, tier, address, anchor, src, note=None):
    return {"slug": slug, "name": name, "kind": "venue", "tier": tier,
            "address": address, "anchor": anchor, "src": src, "note": note}


def venue_table():
    v = []
    # --- Tier 1 (14; anchors per BUILD-CENSUS.md §2 table)
    v.append(_venue("welch_ave_station", "Welch Ave Station", 1, "207 Welch Ave",
                    ("node", 2531586094),
                    "census §2: addr node (named Pizza Pit — same building)"))
    v.append(_venue("paddys_irish_pub", "Paddy's Irish Pub", 1, "124 Welch Ave",
                    ("node", 1941751171), "census §2: amenity=bar node"))
    v.append(_venue("cys_roost", "Cy's Roost", 1, "121 Welch Ave",
                    ("way", 241365820), "census §2: way anchor (exact)"))
    v.append(_venue("sips", "Sips", 1, "126 Welch Ave",
                    ("node", 8530394477), "census §2: node (Paddy's basement)"))
    v.append(_venue("mickeys_irish_pub", "Mickey's Irish Pub", 1, "109 Welch Ave",
                    ("node", 2531586091), "census §2: amenity=pub node + addr"))
    v.append(_venue("ajs_ultra_lounge", "AJ's Ultra Lounge", 1, "2401 Chamberlain St",
                    ("way", 246079558), "census §2: way anchor (exact)"))
    v.append(_venue("outlaws", "Outlaws", 1, "2522 Chamberlain St",
                    ("way", 272522425), "census §2: way anchor (exact)"))
    v.append(_venue("cafe_beaudelaire", "Café Beaudelaire", 1, "2504 Lincoln Way",
                    ("node", 2400994656), "census §2: amenity=cafe node + addr"))
    v.append(_venue("jeffs_pizza_shop", "Jeff's Pizza Shop", 1, "2402 Lincoln Way",
                    ("node", 2447728161), "census §2: amenity=restaurant node + addr"))
    v.append(_venue("mr_burrito", "Mr. Burrito", 1, "2508 Lincoln Way",
                    ("node", 2531586092), "census §2: addr node"))
    v.append(_venue("superdog", "Superdog", 1, "208 Welch Ave (cart)",
                    ("curb_rule", None),
                    "census §2: cart prop at the 200-block east curb across "
                    "Kum & Go — Welch centerline + half the residential width, "
                    "at the Kum & Go frontage lat",
                    "hand-placed prop, not an OSM feature"))
    v.append(_venue("hickory_park", "Hickory Park", 1, "1404 S Duff Ave",
                    ("way", 196541966),
                    "census §2: way anchor (exact); out of core, 220 m south"))
    v.append(_venue("the_cafe", "The Cafe", 1, "2616 Northridge Pkwy",
                    ("node", 1292348200),
                    "census §2: node anchor; ~1.5 km north of the core"))
    v.append(_venue("great_plains_sauce_dough", "Great Plains Sauce & Dough Co.",
                    1, "129 Main St", ("way", 237834149),
                    "census §2: way anchor (exact)"))
    # --- Tier 2 (17)
    v.append(_venue("mothers_pub_coffee", "Mother's Pub & Coffee", 2, "2900 West St",
                    ("way", 251728629), "census §2: way anchor (exact)"))
    v.append(_venue("thumbs", "Thumbs", 2, "2816 West St",
                    ("way", 251728624), "census §2: way anchor (exact)"))
    v.append(_venue("west_street_deli", "West Street Deli", 2, "2810 West St",
                    ("way", 251728626), "census §2: way anchor (exact)"))
    v.append(_venue("bnc_field_house", "BNC Field House", 2, "206 Welch Ave",
                    ("way", 241365816), "census §2: way anchor (exact)"))
    v.append(_venue("blue_owl_bar", "Blue Owl Bar", 2, "223 Welch Ave",
                    ("node", 2445161035), "census §2: named node"))
    v.append(_venue("cornbred_barbecue", "Cornbred Barbecue", 2, "526 Main St",
                    ("node", 8395552560), "census §2: depot node + addr"))
    v.append(_venue("whiskey_river", "Whiskey River", 2, "134 Main St",
                    ("way", 269752175), "census §2: way anchor (exact)"))
    v.append(_venue("london_underground", "London Underground", 2, "212 Main St",
                    ("way", 269752154), "census §2: way anchor (exact)"))
    v.append(_venue("time_out", "Time Out", 2, "120 Kellogg Ave",
                    ("way", 236565187), "census §2: way anchor (exact)"))
    v.append(_venue("mucky_duck_pub", "The Mucky Duck Pub", 2, "3100 S Duff Ave",
                    None, "census §2: NO OSM anchor anywhere in the extract"))
    v.append(_venue("torrent_brewing", "Torrent Brewing Company", 2, "504 Burnett Ave",
                    ("way", 931902030), "census §2: way anchor (exact)"))
    v.append(_venue("aunt_maudes", "Aunt Maude's", 2, "547 Main St",
                    ("node", 5064244865), "census §2: node + addr"))
    v.append(_venue("grove_cafe", "The Grove Cafe", 2, "124 Main St",
                    ("way", 269752153), "census §2: way anchor (exact)"))
    v.append(_venue("provisions_lot_f", "Provisions Lot F", 2, "2400 N Loop Dr",
                    ("way", 846310912),
                    "census §2: way anchor (exact); out of core, S research park"))
    v.append(_venue("the_stan_tap", "The Stan Tap", 2, "216 Stanton Ave",
                    ("way", 273536249),
                    "census §2: addr way (unnamed ex-Es Tas building); "
                    "centroid from ames_merged.json"))
    v.append(_venue("sams_place", "Sam's Place", 2, "125 Main St",
                    ("way", 237834143), "census §2: way anchor (exact)"))
    v.append(_venue("lost_and_found_lounge", "Lost and Found Lounge", 2,
                    "121 Welch Ave (upper)", ("way", 241365820),
                    "census §2: shares the Cy's Roost way"))
    # --- Tier 3 (17)
    v.append(_venue("stomping_grounds", "Stomping Grounds Cafe", 3, "303 Welch Ave",
                    ("node", 1933284322),
                    "tagged-nodes-core.json: named addr node (Bar La Tosca room)"))
    v.append(_venue("clouds", "Clouds", 3, "119 Stanton Ave (Legacy Tower, 7th floor)",
                    ("way", 236800162),
                    "census appendix: Legacy Tower way (V-16: 7th floor)"))
    v.append(_venue("labyrinth_coffee", "Labyrinth Coffee", 3, "159 Sheldon Ave",
                    None, "VENUES §3.3/§7: UNVERIFIED exact suite — unplaced"))
    v.append(_venue("ichiban", "Ichiban Japanese Restaurant", 3, "117 Welch Ave",
                    ("way", 231767126), "census appendix: way"))
    v.append(_venue("blue_fish_poke", "Blue Fish Poke Bowl", 3, "127 Welch Ave",
                    ("node", 8530394479), "tagged-nodes-core.json: named addr node"))
    v.append(_venue("macubana", "Macubana", 3, "116 Welch Ave",
                    ("way", 241365821), "census appendix: way"))
    v.append(_venue("dogtown_university", "Dogtown University", 3,
                    "217 Welch Ave (Welch Crown Center)",
                    ("way", 377558129), "census appendix: Welch Crown Center way"))
    v.append(_venue("thai_kitchen", "Thai Kitchen", 3, "2410 Chamberlain St",
                    ("node", 2533115029), "tagged-nodes-core.json: named addr node"))
    v.append(_venue("szechuan_house", "Szechuan House", 3, "3605 Lincoln Way",
                    ("lit", (WELCH_LON - 1440.0 / M_PER_DEG_LON, CAMPUS_ANCHOR_TRIAD_LAT + 8.0 / M_PER_DEG_LAT)),
                    "VENUES §3.9 (QA fix): north side, ~1.4 km west of Welch — "
                    "doc-interpolated on the Lincoln Way line"))
    v.append(_venue("restaurant_888", "888 Restaurant", 3, "809 Wheeler St Ste 106",
                    None, "VENUES §3.10: north Ames; no committed position"))
    v.append(_venue("el_azteca", "El Azteca", 3, "2727 Stange Rd / 2120 Isaac Newton Dr",
                    None, "VENUES §3.11: two locations; no committed position"))
    # (T-233) The gameday stand, not the pitch: OSM has no truck node, and
    # the SUMMARY §9 stadium-center fallback stood the truck ON the Jack
    # Trice field. The literal is the one cleared asphalt in the pack lot
    # east of the bowl (way/180650158) — a 0.5 m grid search found a single
    # spot with >= 1 m to every T-208 prop and every T-182 stall / fleet
    # gap: game (1423.0, 1048.0). The venue_signs_tiers gate re-derives the
    # clearance, so a dressing change that crowds the truck fails by name.
    v.append(_venue("carlos_quesadilla", "Carlos Quesadilla", 3, "food truck",
                    ("lit", (-93.632945, 42.013345)),
                    "VENUES §3.12: truck — gameday stand in the pack lot east of "
                    "the bowl (way/180650158; T-233 moved it off the pitch the "
                    "SUMMARY §9 stadium-center fallback chose)",
                    "truck prop; gameday position"))
    v.append(_venue("isu_creamery", "Iowa State Creamery", 3,
                    "536 Farm House Lane (Food Sciences Bldg 2953)",
                    ("relation", 2507887), "census appendix: Food Sciences relation"))
    v.append(_venue("perfect_games", "Perfect Games", 3, "1320 Dickinson Ave",
                    None, "VENUES §3.14: north Ames; no committed position"))
    v.append(_venue("whatcha_smokin", "Whatcha Smokin' BBQ", 3,
                    "403 Iowa Ave, Luther IA", None,
                    "VENUES §3.15: out of Ames entirely — unplaced"))
    v.append(_venue("morning_bell", "Morning Bell Coffee Roasters", 3,
                    "111 Main St Ste 101", ("name", "Morning Bell Coffee Roasters"),
                    "census appendix row; resolved by unique building name"))
    v.append(_venue("cafe_diem", "Cafe Diem", 3, "229 Main St",
                    ("name", "Cafe Diem"),
                    "census appendix row; resolved by unique building name"))
    return v


def _landmark(slug, name, rank, anchor, src, note=None):
    return {"slug": slug, "name": name, "kind": "landmark", "tier": rank,
            "address": None, "anchor": anchor, "src": src, "note": note}


def landmark_table():
    l = []
    # LANDMARKS.md §5 "Top 15 from the air" (rank = tier); coordinates from
    # the committed census/SUMMARY/verification docs.
    l.append(_landmark("jack_trice_stadium", "Jack Trice Stadium", 1,
                       ("way", 613735866), "census appendix: bowl way 183x208 m"))
    l.append(_landmark("hilton_coliseum", "Hilton Coliseum", 2,
                       ("way", 180651868), "census appendix: way 138x105 m"))
    l.append(_landmark("lake_laverne", "Lake LaVerne", 3,
                       ("lit", (-93.64792, 42.02354)),
                       "verification V-12 settled center"))
    l.append(_landmark("campanile", "Campanile", 4,
                       ("way", 183041212),
                       "census §3: way 183041212 — SENTINEL (−93.64604, 42.02543)"))
    l.append(_landmark("central_campus", "Central Campus lawn", 5,
                       ("way", 486943973), "census §5: the quad lawn way"))
    l.append(_landmark("marston_water_tower", "Marston Water Tower", 6,
                       ("way", 861201396), "census appendix: way (51.2 m)"))
    l.append(_landmark("beardshear_hall", "Beardshear Hall", 7,
                       ("way", 33725619), "census appendix: way (green dome)"))
    l.append(_landmark("memorial_union", "Memorial Union", 8,
                       ("way", 183224150),
                       "census §3: way 183224150 — SENTINEL (2229 Lincoln Way, "
                       "NORTH of it)"))
    l.append(_landmark("parks_library", "Parks Library", 9,
                       ("way", 33725897), "census appendix: way"))
    l.append(_landmark("reiman_gardens", "Reiman Gardens", 10,
                       ("lit", (-93.63832, 42.01057)),
                       "SUMMARY §9; out of core, 1 km south"))
    l.append(_landmark("ada_hayden", "Ada Hayden Heritage Park", 11,
                       ("lit", (-93.63095, 42.06808)),
                       "SUMMARY §9; out of core, north Ames"))
    l.append(_landmark("up_main_line", "UP Clinton Subdivision main line", 12,
                       ("rail_duff_crossing", None),
                       "census §5: the downtown at-grade set; positioned at the "
                       "Duff Ave crossing (the busiest)"))
    l.append(_landmark("downtown_bandshell", "Downtown grid + Bandshell Park", 13,
                       ("lit", (-93.60960, 42.02649)),
                       "census §5: Bandshell Park center (just east of the core "
                       "edge; R5 bbox-east ticket lands it)"))
    l.append(_landmark("grain_elevators", "Grain elevator cluster (SE)", 14,
                       None,
                       "LANDMARKS T7 / V-30: heights AND positions unmapped/"
                       "unknowable — unplaced"))
    l.append(_landmark("ames_airport", "Ames Municipal Airport (KAMW)", 15,
                       ("lit", (-93.62188, 41.99047)),
                       "SUMMARY §9; out of core, south"))
    return l


def resolve_anchor(anchor, nodes, ways, rels, tagged, rail):
    """Anchor tuple -> (lon, lat) or None (unplaced)."""
    if anchor is None:
        return None
    kind, ref = anchor
    if kind == "way":
        w = ways.get(int(ref))
        if w is None:
            raise SystemExit(f"anchor way {ref} not in ames_merged.json")
        return bbox_center(way_pts(w, nodes))
    if kind == "relation":
        r = rels.get(int(ref))
        if r is None:
            raise SystemExit(f"anchor relation {ref} not in ames_merged.json")
        pts = []
        for m in r.get("members", []):
            if m.get("type") == "way" and m.get("ref") in ways:
                pts.extend(way_pts(ways[m["ref"]], nodes))
        if not pts:
            raise SystemExit(f"anchor relation {ref} has no resolvable member ways")
        return bbox_center(pts)
    if kind == "node":
        if int(ref) not in tagged:
            raise SystemExit(f"anchor node {ref} not in tagged-nodes-core.json")
        lon, lat, _ = tagged[int(ref)]
        return (lon, lat)
    if kind == "lit":
        return (ref[0], ref[1])
    if kind == "name":
        hits = []
        for wid in sorted(ways):
            w = ways[wid]
            t = w.get("tags") or {}
            if t.get("building") and (t.get("name") or "").strip() == ref:
                pts = way_pts(w, nodes)
                if len(pts) >= 2 and in_core(bbox_center(pts)):
                    hits.append(bbox_center(pts))
        if len(hits) != 1:
            raise SystemExit(f"anchor name '{ref}' resolved to {len(hits)} "
                             f"in-core buildings (need exactly 1)")
        return hits[0]
    if kind == "curb_rule":
        # Superdog cart: 200-block EAST curb across Kum & Go (census §2).
        kum_lonlat = (-93.650558, 42.021245)  # census appendix, Kum & Go way
        curb_lon = WELCH_LON + (WIDTH_BY_CLASS["residential"] / 2.0) / m_per_deg_lon_at(CAMPUS_ANCHOR_TRIAD_LAT)
        return (curb_lon, kum_lonlat[1])
    if kind == "rail_duff_crossing":
        for cr in rail["crossings"]:
            if cr["road_name"] == "Duff Avenue" and cr["grade"] == "at_grade":
                return (cr["wgs84"][0], cr["wgs84"][1])
        raise SystemExit("rail_duff_crossing anchor: no Duff Avenue at-grade crossing")
    raise SystemExit(f"unknown anchor kind {kind}")


# A POI whose facing follows its SURVEY FRONTAGE street rather than the
# nearest street of all (T-238). Hickory Park's address is 1404 S Duff Ave:
# the landed building's west wall fronts S Duff Avenue (the 20 m primary),
# but the nearest centerline of any name is Meadow Lane Court behind it
# (facing 37°) — which pointed the venue at its own back lot and, with it,
# the sign table's T-204 mount into a slot the QA pass could not find.
POI_FRONTAGE = {
    "hickory_park": "South Duff Avenue",
}


def build_pois(nodes, ways, rels, tagged, rail, streets):
    entries = []
    for table in (venue_table(), landmark_table()):
        for row in table:
            lonlat = resolve_anchor(row["anchor"], nodes, ways, rels, tagged, rail)
            placed = lonlat is not None
            facing = 0.0
            facing_src = "unplaced" if not placed else None
            if placed:
                x, z = to_local(*lonlat)
                frontage = POI_FRONTAGE.get(row["slug"])
                if frontage:
                    # The facing aims at the nearest point of the NAMED
                    # frontage street (a missing name is a distiller stop).
                    facing, hit_name, _ = nearest_street_local(
                        streets, x, z, only=frontage)
                    if hit_name != f"nearest_street:{frontage}":
                        raise SystemExit(
                            f"{row['slug']}: frontage street '{frontage}' is "
                            f"not in the distilled street graph")
                    facing_src = f"frontage_street:{frontage}"
                else:
                    facing, facing_src, _ = nearest_street_local(streets, x, z)
                entries.append({
                    "id": row["slug"],
                    "name": row["name"],
                    "kind": row["kind"],
                    "tier": row["tier"],
                    "address": row["address"],
                    "position": [x, z],
                    "wgs84": [round(lonlat[0], 6), round(lonlat[1], 6)],
                    "facing_deg": facing,
                    "facing_src": facing_src,
                    "in_core": in_core(lonlat),
                    "placed": True,
                    "src": row["src"],
                    "note": row["note"],
                })
            else:
                entries.append({
                    "id": row["slug"],
                    "name": row["name"],
                    "kind": row["kind"],
                    "tier": row["tier"],
                    "address": row["address"],
                    "position": None,
                    "wgs84": None,
                    "facing_deg": None,
                    "facing_src": "unplaced",
                    "in_core": False,
                    "placed": False,
                    "src": row["src"],
                    "note": row["note"],
                })
    entries.sort(key=lambda e: (e["kind"], e["tier"], e["id"]))
    return entries


def nearest_street_local(streets, x, z, only=None):
    """Compass facing (0=N/−Z, 90=E/+X) toward the nearest centerline point.

    `only` restricts the walk to the streets of that one name (a POI's
    survey frontage street — POI_FRONTAGE).
    """
    best = (None, None, None, None)  # dist2, name, px, pz
    for e in streets:
        if only is not None and e["name"] != only:
            continue
        pts = e["points"]
        for i in range(len(pts) - 1):
            ax, az = pts[i]
            bx, bz = pts[i + 1]
            dx, dz = bx - ax, bz - az
            l2 = dx * dx + dz * dz
            if l2 < 1e-12:
                px, pz = ax, az
            else:
                t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / l2))
                px, pz = ax + t * dx, az + t * dz
            d2 = (x - px) * (x - px) + (z - pz) * (z - pz)
            if best[0] is None or d2 < best[0]:
                best = (d2, e["name"], px, pz)
    if best[0] is None:
        return 0.0, "none", None
    facing = math.degrees(math.atan2(best[2] - x, -(best[3] - z)))
    facing = (facing + 360.0) % 360.0
    return round(facing, 1), f"nearest_street:{best[1]}", math.sqrt(best[0])


# --- pack assembly ----------------------------------------------------------

CENSUS_PINNED = {
    # v4 counts — the T-205 bbox north (N 42.0355 → 42.0780) grew the box
    # past the census's own window like the east/south strips did; each entry
    # records the v3 pin and the strip deltas. The census-window rules are
    # untouched; the strips' buildings classify by the census §6 rule
    # (build_buildings — the east guard fires first, so the box's NE-corner
    # growth rides the EAST strip bucket, and the north strip is the
    # CSV-less set west of the v1 east edge).
    "buildings": 10785,         # v4 10783 (v3 4960 + north strip 5622 + the
                                # east strip's NE-corner growth 201) + Target
                                # and Walmart, kept by T-310's east-edge rule
    "named_buildings": 684,     # v4 682 (v3 616 + 65 north named + 1 east
                                # NE-growth) + the two stores' OSM names
    "east_strip_buildings": 713,    # v4 711 (v3 510 + 201 NE-corner
                                    # buildings) + the two stores: their
                                    # centres lie east of the v1 edge, so
                                    # they ride the east strip's §6 rule
    "east_strip_named": 60,     # v4 58 (v3 57 + 1) + the two stores
    "east_strip_semi_tagged": 3,    # unchanged
    "east_strip_procedural": 650,   # unchanged (v3 450 + 200)
    "south_strip_buildings": 713,   # v3 0 — unchanged: the north widening
                                    # cannot touch the south strip (the
                                    # guards are disjoint per building)
    "south_strip_named": 47,
    "south_strip_semi_tagged": 9,
    "south_strip_procedural": 657,
    "north_strip_buildings": 5622,  # v3 0 — the CSV-less set, all north of
                                    # CENSUS_V3_NORTH AND west of the v1
                                    # east edge (guarded per-building; the
                                    # north-Ames residential fabric the
                                    # ticket's What names)
    "north_strip_named": 65,    # §6 rule split of the 5622
    "north_strip_semi_tagged": 27,
    "north_strip_procedural": 5530,
    "lakes": 2,                 # v3 1 — the named-water rule joins Ada
                                # Hayden Lake (way/44802137, 52.1 ha, the
                                # twin-quarry-lobed ring, bank=quarry);
                                # LaVerne predates the rule (relation
                                # 3329428) and its ways are unnamed, so
                                # the rules are disjoint. Arnold Lake
                                # (2.0 ha, named) sits EAST of the core
                                # edge — bbox center −93.6014 > −93.607 —
                                # and stays out.
    "rivers": 1,                # v4 0 until T-236 — the South Skunk River
                                # (relation 1782893, a mapped bank polygon
                                # clipped to core: 14.7 ha over a 4.9 km
                                # reach that enters and leaves through the
                                # core's east edge)
    "trail_runs": 83,           # v3 0 — the north parks' trails (T-205):
                                # Ada Hayden 5.29 km (cycleway 4.27 + path
                                # 0.84 + footway 0.18), Moore Memorial 2.44,
                                # Inis Grove 1.62; longest single run 1.76
                                # km (the survey's "outside loop 1.9 km"
                                # through the park-ring clip)
    "trail_km": 11.24,          # T-240: + the ISU Arboretum's 14 runs / 1.88 km
    "trees_planted": 436,       # T-240's overlay — its OWN pin; "trees" above
                                # stays the mapped census claim
    "trees": 6753,              # v3 6106 + 647 north strip tree nodes
    "rail_at_grade_vehicular": 14,  # §5/§7.11's 9 (Grand, Clark, Kellogg,
                                    #  Duff, Hazel, Brookridge, 9th, 13th,
                                    #  1 service) + the north strip's 5 the
                                    # v3 box never saw: West 190th Street,
                                    #  Bloomington Road, 24th, 20th, 16th
                                    #  (the UP line exits town at grade)
    "venues": 48,               # VENUES.md (14 + 17 + 17) — unchanged
    "venue_tiers": {1: 14, 2: 17, 3: 17},
    "landmarks": 15,            # LANDMARKS §5 top-15 — unchanged
    "parking_lots": 652,        # 13 traced lots (T-302) + v3 571 + 68 north strip lots (bbox center
                                # in core); bays stay 31
    "parking_ha": 127.03,       # 13.06 traced (T-302) + v3 94.43 + 19.54 north strip ha
    "parking_tailgate_lots": 46,    # 13 traced (T-302) + §3 Iowa State Center tailgate zone —
                                    # the zone rule is the lat/lon window, not
                                    # the box: the census §3 record (and the
                                    # v1/v2 pack) saw its northern part only;
                                    # the south widening reveals the rest
                                    # (19 → 33)
    "parking_tailgate_ha": 25.0,    # 13.1 traced (T-302) + §3 tailgate total, same reveal
                                    # (8.9 → 11.9; the game's stock)
    "highway_ways": 29,          # T-309: US 30's two roadways + every ramp over
                                 # the box grown by HIGHWAY_EDGE_MARGIN_M, one
                                 # entry per run (no way splits); 13.62 km
    "highway_bridges": 6,        # two decks over Duff Avenue, two over the creek
                                 # and two over the Skunk on the south edge
    "trees_highway": 83,         # T-309's interchange canopy — HIGHWAY_TREES_GROVES
                                 # expanded under its keep-outs (6 groves)
    "landcover_patches": 218,    # T-312: every mapped landcover patch clipped
                                 # in-core — 121 wood / 33 prairie / 30 scrub /
                                 # 23 farmland / 3 wetland + Ada Hayden's park
                                 # as prairie + Brookside's 4 infields × 2 discs
                                 # (landcover_polygons)
    "landcover_clumps": 7646,    # T-312: the woods' clump centres off the
                                 # 24 m lattice under the keep-outs (1,090 on
                                 # the fringe, 31 scrub) — a keep-out moved if so.
                                 # T-302: 7657 - 11; Ames High's track and
                                 # stands are a keep-out now (AMES_HIGH_STADIUM)
}


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--distill-commit", default="e486d72",
                    help="provenance stamp only (default: the survey commit "
                         "whose dataset this pack distills); NOT part of the "
                         "byte-identity contract")
    args = ap.parse_args()

    nodes, ways, rels, authored_csv, tagged = load_inputs()

    streets, street_km_census = build_streets(nodes, ways)
    street_km_stored = round(sum(e["km"] for e in streets), 2)

    drivable_km = 0.0
    for wid in sorted(ways):
        w = ways[wid]
        t = w.get("tags") or {}
        if t.get("highway") not in ROAD_CLASSES:
            continue
        for a, b in segs_in_bbox(way_pts(w, nodes)):
            drivable_km += seg_len_m(a, b)

    extra3_km_raw, extra3_by_class = named_highway_extra3_km(nodes, ways)
    extra3_km = round(extra3_km_raw / 1000.0, 1)
    # The extra3 rule re-run over the v4 box (T-205): the v1 census figure
    # was 99.6 km (SUMMARY §3); the east strip added 6.1 (v2 105.7); the
    # south strip added the rest (v3 134.7 — University Boulevard, Mortensen
    # Parkway, South 16th Street, the Vet Med loops); the north strip adds
    # the rest (275.9 — the north residential grid's named ways, whose
    # node-filter rule rejoins its own gaps, folding cycleway/service/
    # pedestrian names in). Band guards against rule drift, not history.
    if not (275.4 <= extra3_km <= 276.4):
        raise SystemExit(f"extra3-rule named-road km {extra3_km} outside the "
                         f"v4 band [275.4, 276.4] (v3 figure 134.7; rule "
                         f"drift — check named_highway_extra3_km)")

    blds = collect_building_set(nodes, ways, rels)
    facts = load_facts()
    buildings, missing_csv, strip_n, south_n, north_n, outlines = \
        build_buildings(blds, authored_csv, nodes, facts)
    named = [b for b in buildings if b["name"]]
    authored_n = sum(1 for b in buildings if b["class"] == "authored")

    water = build_water(nodes, ways, rels)
    rail = build_rail(nodes, ways)
    parks = build_parks(nodes, ways, rels, water)
    trails = build_trails(nodes, ways, parks)
    trees = build_trees(tagged)
    planted = build_planted_trees(parks, trails, water, buildings)
    parking = build_parking(nodes, ways, tagged)
    street_trees = build_street_trees(streets, buildings, trees, planted, trails,
                                      water, rail, parking)
    highway = build_highway(nodes, ways)
    highway_trees = build_highway_trees(highway, streets, buildings, trees, planted,
                                        street_trees, parking, trails, water, rail)
    landcover = build_landcover(nodes, ways, rels, parks, water, streets, buildings, trees,
                                planted, street_trees, parking, trails, rail, highway, highway_trees)
    lc_ha = {kind: round(sum(e["area_m2"] for e in landcover["polygons"]
                             if e["kind"] == kind) / 1e4, 1) for kind in LANDCOVER_KINDS}
    lc_pack = _lc_pack(landcover)
    # Last, so the overlays above still keep clear of where OSM has each tree.
    with open(LANDMARK_FOOTPRINTS, encoding="utf-8") as f:
        landmarks = json.load(f)
    trees, trees_moved, trees_farthest = clear_trees(
        trees, planted["points"] + street_trees["points"] + highway_trees["points"],
        streets, buildings, water, parking, rail, landmarks)
    print(f"trees moved off a street or out of a building: {trees_moved}, dropped: 0, "
          f"farthest {trees_farthest:.1f} m")
    pois = build_pois(nodes, ways, rels, tagged, rail, streets)

    # The highway is scenery: nothing of it may leak into the street graph the
    # traffic, the census and the car fleet read.
    for s in streets:
        if s["class"] in HIGHWAY_CLASSES:
            raise SystemExit(f"street '{s['name']}' carries a highway class ({s['class']})")

    # --- pinned-count guards (the pack IS the census, made load-bearing) ---
    if len(buildings) != CENSUS_PINNED["buildings"]:
        raise SystemExit(f"buildings {len(buildings)} != pinned "
                         f"{CENSUS_PINNED['buildings']}")
    if len(named) != CENSUS_PINNED["named_buildings"]:
        raise SystemExit(f"named buildings {len(named)} != pinned "
                         f"{CENSUS_PINNED['named_buildings']}")
    strip_total = sum(strip_n.values())
    if strip_total != CENSUS_PINNED["east_strip_buildings"] \
            or strip_n.get("authored-named") != CENSUS_PINNED["east_strip_named"] \
            or strip_n.get("semi-tagged") != CENSUS_PINNED["east_strip_semi_tagged"] \
            or strip_n.get("procedural") != CENSUS_PINNED["east_strip_procedural"]:
        raise SystemExit(f"east strip split {strip_n} != pinned "
                         f"{CENSUS_PINNED['east_strip_buildings']} "
                         f"({CENSUS_PINNED['east_strip_named']}/"
                         f"{CENSUS_PINNED['east_strip_semi_tagged']}/"
                         f"{CENSUS_PINNED['east_strip_procedural']})")
    south_total = sum(south_n.values())
    if south_total != CENSUS_PINNED["south_strip_buildings"] \
            or south_n.get("authored-named") != CENSUS_PINNED["south_strip_named"] \
            or south_n.get("semi-tagged") != CENSUS_PINNED["south_strip_semi_tagged"] \
            or south_n.get("procedural") != CENSUS_PINNED["south_strip_procedural"]:
        raise SystemExit(f"south strip split {south_n} != pinned "
                         f"{CENSUS_PINNED['south_strip_buildings']} "
                         f"({CENSUS_PINNED['south_strip_named']}/"
                         f"{CENSUS_PINNED['south_strip_semi_tagged']}/"
                         f"{CENSUS_PINNED['south_strip_procedural']})")
    north_total = sum(north_n.values())
    if north_total != CENSUS_PINNED["north_strip_buildings"] \
            or north_n.get("authored-named") != CENSUS_PINNED["north_strip_named"] \
            or north_n.get("semi-tagged") != CENSUS_PINNED["north_strip_semi_tagged"] \
            or north_n.get("procedural") != CENSUS_PINNED["north_strip_procedural"]:
        raise SystemExit(f"north strip split {north_n} != pinned "
                         f"{CENSUS_PINNED['north_strip_buildings']} "
                         f"({CENSUS_PINNED['north_strip_named']}/"
                         f"{CENSUS_PINNED['north_strip_semi_tagged']}/"
                         f"{CENSUS_PINNED['north_strip_procedural']})")
    lakes = [w for w in water if w.get("kind") == "lake"]
    if len(lakes) != CENSUS_PINNED["lakes"]:
        raise SystemExit(f"lakes {len(lakes)} != pinned "
                         f"{CENSUS_PINNED['lakes']}: "
                         + str([l["name"] for l in lakes]))
    rivers = [w for w in water if w.get("kind") == "river"]
    if len(rivers) != CENSUS_PINNED["rivers"]:
        raise SystemExit(f"rivers {len(rivers)} != pinned "
                         f"{CENSUS_PINNED['rivers']}: "
                         + str([r["name"] for r in rivers]))
    trail_km = round(sum(t["km"] for t in trails), 2)
    if len(trails) != CENSUS_PINNED["trail_runs"] \
            or abs(trail_km - CENSUS_PINNED["trail_km"]) > 0.05:
        raise SystemExit(f"trails {len(trails)} runs / {trail_km} km != pinned "
                         f"{CENSUS_PINNED['trail_runs']} / "
                         f"{CENSUS_PINNED['trail_km']}")
    if len(trees) != CENSUS_PINNED["trees"]:
        raise SystemExit(f"trees {len(trees)} != census {CENSUS_PINNED['trees']}")
    if len(planted["points"]) != CENSUS_PINNED["trees_planted"]:
        raise SystemExit(f"planted trees {len(planted['points'])} != pinned "
                         f"{CENSUS_PINNED['trees_planted']}")
    if len(highway_trees["points"]) != CENSUS_PINNED["trees_highway"]:
        raise SystemExit(f"highway trees {len(highway_trees['points'])} != pinned "
                         f"{CENSUS_PINNED['trees_highway']} — a grove's keep-outs moved")
    if len(landcover["polygons"]) != CENSUS_PINNED["landcover_patches"]:
        raise SystemExit(f"landcover patches {len(landcover['polygons'])} != pinned "
                         f"{CENSUS_PINNED['landcover_patches']} — the mapped stock, the "
                         f"clip or the simplification moved")
    if len(landcover["clumps"]["points"]) != CENSUS_PINNED["landcover_clumps"]:
        raise SystemExit(f"landcover clumps {len(landcover['clumps']['points'])} != pinned "
                         f"{CENSUS_PINNED['landcover_clumps']} — the lattice or a keep-out moved")
    wood_ha = lc_ha["wood"] + lc_ha["scrub"]
    if not (365.0 <= wood_ha <= 380.0):
        raise SystemExit(f"wooded area {wood_ha} ha outside the band [365, 380] — "
                         f"the mapped woods or their outlines moved")
    at_grade = [c for c in rail["crossings"] if c["grade"] == "at_grade"]
    if len(at_grade) != CENSUS_PINNED["rail_at_grade_vehicular"]:
        raise SystemExit(f"at-grade vehicular crossings {len(at_grade)} != "
                         f"census {CENSUS_PINNED['rail_at_grade_vehicular']}: "
                         + str([c['road_name'] or c['road_class'] for c in at_grade]))
    tailgate = parking_tailgate(parking)
    if len(parking) != CENSUS_PINNED["parking_lots"]:
        raise SystemExit(f"parking areas {len(parking)} != census "
                         f"{CENSUS_PINNED['parking_lots']}")
    highway_km = round(sum(e["km"] for e in highway), 2)
    highway_bridges = sum(1 for e in highway if e["bridge"])
    if len(highway) != CENSUS_PINNED["highway_ways"] \
            or highway_bridges != CENSUS_PINNED["highway_bridges"]:
        raise SystemExit(f"highway {len(highway)} ways / {highway_bridges} bridges "
                         f"!= pinned {CENSUS_PINNED['highway_ways']} / "
                         f"{CENSUS_PINNED['highway_bridges']}")
    if len(tailgate) != CENSUS_PINNED["parking_tailgate_lots"]:
        raise SystemExit(f"tailgate lots {len(tailgate)} != census "
                         f"{CENSUS_PINNED['parking_tailgate_lots']}")
    parking_ha = sum(e["area_m2"] for e in parking) / 10000.0
    if abs(parking_ha - CENSUS_PINNED["parking_ha"]) > 0.05:
        raise SystemExit(f"parking total {parking_ha:.2f} ha != census "
                         f"{CENSUS_PINNED['parking_ha']} ha")
    venues = [p for p in pois if p["kind"] == "venue"]
    landmarks = [p for p in pois if p["kind"] == "landmark"]
    if len(venues) != CENSUS_PINNED["venues"]:
        raise SystemExit(f"venues {len(venues)} != {CENSUS_PINNED['venues']}")
    for tier, want in CENSUS_PINNED["venue_tiers"].items():
        got = sum(1 for v in venues if v["tier"] == tier)
        if got != want:
            raise SystemExit(f"tier-{tier} venues {got} != {want}")
    if len(landmarks) != CENSUS_PINNED["landmarks"]:
        raise SystemExit(f"landmarks {len(landmarks)} != {CENSUS_PINNED['landmarks']}")
    if missing_csv:
        raise SystemExit(f"buildings missing from authored-buildings.csv: "
                         f"{missing_csv[:5]} ({len(missing_csv)} total)")
    # duplicate building ids would silently corrupt the census join
    ids = [b["id"] for b in buildings]
    if len(set(ids)) != len(ids):
        raise SystemExit("duplicate building ids in pack")

    # --- T-303 self-checks: the yaw sign, the outline fit, the facts join ----
    notes = []
    faulty = []
    for proof_notes, proof_bad in (prove_yaw_sign(outlines), outline_report(outlines),
                                   facts_selfcheck(facts, buildings)):
        notes.extend(proof_notes)
        faulty.extend(proof_bad)
    for line in notes:  # the report prints whole, pass or fail
        print(line)
    if faulty:
        for line in faulty:
            print("OUTLINE/FACTS FAIL: " + line)
        raise SystemExit(f"{len(faulty)} outline/facts self-check(s) failed — nothing written")
    all_err = sorted(o["err"] for o in outlines)

    pack = {
        "meta": {
            "pack": "ames_core",
            "version": 5,
            "schema": "ames_core/v5",
            "attribution": "Map data © OpenStreetMap contributors",
            "license": "ODbL — see docs/references/ames-survey/ODBL-NOTE.md",
            "source_date": "2026-11-08",
            "survey_commits": ["aa73840", "e486d72"],
            "distill_commit": args.distill_commit,
            "distilled_by": "tools/ames_distill.py",
            "core_bbox_wsen": [CORE[0], CORE[1], CORE[2], CORE[3]],
            "core_bbox_east_v1": CENSUS_V1_EAST,
            "core_bbox_south_v2": CENSUS_V2_SOUTH,
            "core_bbox_north_v3": CENSUS_V3_NORTH,
            "bbox_east_note": "v2 (T-203): east edge widened +248 m for "
                              "Bandshell Park + the S Duff corridor context; "
                              "buildings east of core_bbox_east_v1 classify "
                              "by the census §6 rule (build_buildings)",
            "bbox_south_note": "v3 (T-204): south edge widened +1.0 km to "
                               "42.0030 (SUMMARY §3's planned window) for "
                               "Reiman Gardens + the ISU Vet Med campus + "
                               "the south blocks; buildings south of "
                               "core_bbox_south_v2 classify by the census "
                               "§6 rule (build_buildings)",
            "bbox_north_note": "v4 (T-205): north edge widened to 42.0780 "
                               "past the whole Ada Hayden Heritage Park "
                               "(relation 12032468, bbox lat 42.05999.."
                               "42.07618 — the ticket's twin-lakes/trail-"
                               "ring criteria need the park at data "
                               "geometry and walkable; SUMMARY §3's own "
                               "+1.6 km north window (42.0500) stops ~2 km "
                               "short of it), landing the park + Moore "
                               "Memorial + Inis Grove + The Cafe (2616 "
                               "Northridge Pkwy) + the north blocks; "
                               "buildings north of core_bbox_north_v3 "
                               "classify by the census §6 rule. v4 also "
                               "joins named water bodies (>= 1 ha) and the "
                               "north parks' trails (build_water / "
                               "build_trails).",
            "east_edge_note": "T-310 (no version bump — the census grew by "
                              "two): a footprint the centre rule leaves out "
                              "is kept when it straddles the core's EAST edge "
                              "and no other, is 2,000 m² or more, and part of "
                              "its outline lies inside the core. It lands the "
                              "two biggest stores on South Duff; "
                              "east_edge_kept names them.",
            "east_edge_kept": sorted(b["id"] for b in blds if not in_core(b["c"])),
            "water_river_note": "T-236 (no version bump — an array grows, "
                                "the schema does not): the South Skunk "
                                "River joins water[] as kind=river, LAST, "
                                "after the creeks — a mapped bank polygon "
                                "(relation 1782893) clipped to the core "
                                "edge, with no centerlines (so no T-176 "
                                "crumb ring rides it); width is the mapped "
                                "banks', never an estimate (build_rivers).",
            "poi_facing_note": "T-238 (no version bump): hickory_park's "
                              "facing_deg follows its survey frontage street "
                              "(South Duff Avenue) through POI_FRONTAGE — the "
                              "nearest street of any name was Meadow Lane "
                              "Court behind the building (37°).",
            "highway_note": "T-309 (no version bump — one key joins, the T-236/"
                            "T-240/T-304 law): `highway` is US 30 as SCENERY — "
                            "{ways, trees}. Every motorway / trunk way over the "
                            "core box grown 50 m (links and nameless ways "
                            "included) by the streets' own midpoint rule, one "
                            "entry per run: the OSM centreline with class, ref, "
                            "oneway, lanes, bridge and layer. Its widths are "
                            "ESTIMATES (width_source says so). The highway "
                            "carries no traffic: it is not in `streets`, "
                            "ROAD_CLASSES is unchanged, and the traffic graph, "
                            "the street census, the car fleet and the "
                            "pedestrians do not move. `trees` is the "
                            "interchange's canopy (the loop island's grove, the "
                            "row along the diagonal ramp, the wood beside the "
                            "slip ramp), planted from the USGS aerial and drawn "
                            "at runtime.",
            "landcover_note": "T-312 (no version bump — one key joins, the T-236/"
                              "T-240/T-304 law): `landcover` is the ground the town "
                              "sits in, off the OSM natural = wood / scrub / "
                              "grassland / wetland and landuse = farmland / meadow / "
                              "forest polygons — `polygons` (the record: every patch "
                              "clipped to the core box, simplified to 2 m, holes "
                              "kept), `ground` (the patch minus the water, the lots, "
                              "the pitches and every higher patch, cut per 256 m tile "
                              "into trapezoids with a blake2b swatch roll), `clumps` "
                              "(the woods' crown-clump centres off a jittered hex "
                              "lattice under keep-outs, with an edge factor) and "
                              "`infields` (Brookside Park's four baseball diamonds). "
                              "Ada Hayden Heritage Park's own polygon joins as prairie. "
                              "Built at runtime by scripts/ames_landcover.gd; the "
                              "colours are the runtime palette's.",
            "trees_planted_note": "T-240 (no version bump — one list joins): "
                                 "trees_planted {source, points} is the "
                                 "provenance-tagged planted-tree overlay — OSM "
                                 "maps no tree node in the ISU Arboretum. The "
                                 "mapped trees list and its census count never "
                                 "move; counts.trees_mapped / counts.trees_planted "
                                 "pin the two lists beside each other. The "
                                 "Arboretum's mapped footways join trails[] the "
                                 "same ticket (14 runs).",
            "origin": {
                "lon": ORIGIN_LON,
                "lat": ORIGIN_LAT,
                "place": "Lincoln Way x Welch",
                "axes": "+X east, -Z north, Y up (master plan §2)",
            },
            "outlines_note": "T-303 (v5): every building with a readable "
                             "outline carries its walls. `yaw` (radians, "
                             "omitted when 0) is Godot's rotation about +Y of "
                             "the building's local frame; `parts` is a list "
                             "of disjoint [cx, cz, w, d] rectangles in world "
                             "metres, w along the yawed local x and d along "
                             "its local z. `parts` is omitted when the "
                             "building IS its bounding box (one axis-aligned "
                             "rectangle of bbox_m at centroid) - that is "
                             "most of the town. A height of exactly 10 m per "
                             "tagged level was a bad import: those buildings "
                             "carry height_m null and height_src 'levels' "
                             "(or 'facts', from tools/ames_building_facts.csv, "
                             "when that optional file overrides them). "
                             "centroid and bbox_m are unchanged.",
            "outlines": {
                "buildings": len(outlines),
                "median_err": round(all_err[len(all_err) // 2], 4),
                "rotated": sum(1 for o in outlines if o["yaw"] != 0.0),
                "multi_part": sum(1 for o in outlines if o["n"] > 1),
                "bbox_only": sum(1 for o in outlines if o["implicit"]),
                "levels_only": sum(1 for b in buildings
                                   if b.get("height_src") == "levels"),
                "facts_joined": sum(1 for b in buildings if b.get("height_src") == "facts"
                                    or any(k in b for k in ("wall", "trim", "roof", "windows"))),
            },
            "scale": {
                "equirect_lat": SCALE_LAT,
                "m_per_deg_lat": M_PER_DEG_LAT,
                "m_per_deg_lon": round(M_PER_DEG_LON, 4),
            },
            "facing_convention": "compass degrees, 0 = north (-Z), 90 = east "
                                 "(+X); Godot yaw = -deg_to_rad(facing_deg)",
            "counts": {
                "buildings": len(buildings),
                "named_buildings": len(named),
                "authored_buildings": authored_n,
                "procedural_buildings": len(buildings) - authored_n,
                "buildings_east_strip": sum(strip_n.values()),
                "buildings_east_strip_named": strip_n.get("authored-named", 0),
                "buildings_east_strip_semi_tagged": strip_n.get("semi-tagged", 0),
                "buildings_east_strip_procedural": strip_n.get("procedural", 0),
                "buildings_south_strip": sum(south_n.values()),
                "buildings_south_strip_named": south_n.get("authored-named", 0),
                "buildings_south_strip_semi_tagged": south_n.get("semi-tagged", 0),
                "buildings_south_strip_procedural": south_n.get("procedural", 0),
                "buildings_north_strip": sum(north_n.values()),
                "buildings_north_strip_named": north_n.get("authored-named", 0),
                "buildings_north_strip_semi_tagged": north_n.get("semi-tagged", 0),
                "buildings_north_strip_procedural": north_n.get("procedural", 0),
                "lakes": len(lakes),
                "rivers": len(rivers),
                "trail_runs": len(trails),
                "trail_km": trail_km,
                "trees": len(trees),
                "trees_mapped": len(trees),      # the census claim, 1:1 (== trees)
                "trees_planted": len(planted["points"]),  # T-240's overlay
                "trees_street": len(street_trees["points"]),  # T-304's overlay
                "street_entries": len(streets),
                "venues": len(venues),
                "venues_placed": sum(1 for v in venues if v["placed"]),
                "landmarks": len(landmarks),
                "pois": len(pois),
                "rail_crossings_vehicular": len(rail["crossings"]),
                "rail_crossings_at_grade": len(at_grade),
                "parks": len(parks),
                "parking_lots": len(parking),
                "parking_ha": round(parking_ha, 1),
                "parking_tailgate_lots": len(tailgate),
                "parking_tailgate_ha": round(
                    sum(e["area_m2"] for e in tailgate) / 10000.0, 1),
                "parking_bays": sum(1 for e in parking
                                    if e["kind"] in ("street_side", "lane")),
                "highway_ways": len(highway),
                "highway_km": highway_km,
                "highway_bridges": highway_bridges,
                "trees_highway": len(highway_trees["points"]),  # T-309's interchange canopy
                "landcover_patches": len(landcover["polygons"]),  # T-312's mapped stock, clipped
                "landcover_clumps": len(landcover["clumps"]["points"]),  # T-312's woods
                "landcover_ground_tiles": len(landcover["ground"]["tiles"]),
                "landcover_infields": len(landcover["infields"]),
            },
            "street_km": {
                "named_drivable_in_core": street_km_stored,
                "named_drivable_in_core_census_rule": round(street_km_census / 1000.0, 2),
                "drivable_in_core_all": round(drivable_km / 1000.0, 2),
                "method": "census §4: segment midpoints inside the core bbox; "
                          "named drivable classes only. This is the rule the "
                          "streets[] graph pins (clean per-way polyline runs "
                          "with class/width semantics).",
                "named_highway_in_core_extra3_km": extra3_km,
                "named_km_by_class_extra3": {
                    k: round(v / 1000.0, 2)
                    for k, v in sorted(extra3_by_class.items(), key=lambda kv: -kv[1])
                },
                "method_extra3": "SUMMARY §3's '99.6 km of named street': "
                                 "extra3.py §5 — every way with a highway tag "
                                 "and a name, NODES filtered to the core bbox, "
                                 "haversine over the consecutive survivors (a "
                                 "survey statistic, not the streets[] graph). "
                                 "Re-runnable: python -I "
                                 "docs/references/ames-survey/osm/scripts/extra3.py "
                                 "docs/references/ames-survey/osm/ames_merged.json "
                                 "docs/references/ames-survey/osm/raw",
            },
            "unplaced_pois": [p["id"] for p in pois if not p["placed"]],
        },
        "streets": streets,
        "buildings": buildings,
        "pois": pois,
        "water": water,
        "rail": rail,
        "parks": parks,
        "trails": trails,
        "parking": parking,
        "trees": trees,
        "trees_planted": planted,
        "trees_street": street_trees,
        "highway": {
            "source": "T-309: US 30 and its ramps as scenery, off the OSM "
                      "motorway / trunk / motorway_link / trunk_link ways over "
                      "the core box grown 50 m (build_highway). Scenery only — "
                      "no traffic.",
            "ways": highway,
            "trees": highway_trees,
        },
        "landcover": {
            "source": "T-312: the ground the town sits in, off the OSM natural "
                      "= wood / scrub / grassland / wetland and landuse = "
                      "farmland / meadow / forest polygons (ways and multipolygon "
                      "relations), clipped to the core box and simplified to 2 m "
                      "with their holes (distiller build_landcover). Built at "
                      "runtime by scripts/ames_landcover.gd: the ground per 256 m "
                      "tile, the woods' crown clumps, Brookside's infields.",
            "polygons": lc_pack[0],
            "ground": lc_pack[1],
            "clumps": lc_pack[2],
            "infields": landcover["infields"],
        },
    }

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        json.dump(pack, f, ensure_ascii=False, indent=1)
        f.write("\n")

    print(f"wrote {OUT} ({os.path.getsize(OUT) / 1e6:.2f} MB)")
    print(f"buildings {len(buildings)} (named {len(named)}, authored "
          f"{authored_n}; east strip {sum(strip_n.values())} = "
          f"{strip_n.get('authored-named', 0)} named / "
          f"{strip_n.get('semi-tagged', 0)} semi / "
          f"{strip_n.get('procedural', 0)} procedural; south strip "
          f"{sum(south_n.values())} = "
          f"{south_n.get('authored-named', 0)} named / "
          f"{south_n.get('semi-tagged', 0)} semi / "
          f"{south_n.get('procedural', 0)} procedural; north strip "
          f"{sum(north_n.values())} = "
          f"{north_n.get('authored-named', 0)} named / "
          f"{north_n.get('semi-tagged', 0)} semi / "
          f"{north_n.get('procedural', 0)} procedural)")
    print(f"trees {len(trees)}; street entries {len(streets)} "
          f"(named drivable in-core {street_km_stored} km, census rule "
          f"{street_km_census / 1000.0:.2f} km, all drivable "
          f"{drivable_km / 1000.0:.2f} km; extra3 rule {extra3_km} km)")
    print(f"extra3 per-class km: " + ", ".join(
        f"{k} {v / 1000.0:.2f}" for k, v in sorted(extra3_by_class.items(),
                                                   key=lambda kv: -kv[1])))
    print(f"rail: main line {rail['in_core_km']} km in core, crossings "
          f"{len(rail['crossings'])} vehicular "
          f"({len(at_grade)} at-grade: "
          f"{', '.join(c['road_name'] or c['road_class'] for c in at_grade)})")
    print(f"pois {len(pois)} (venues {len(venues)} "
          f"[placed {sum(1 for v in venues if v['placed'])}], landmarks "
          f"{len(landmarks)} [placed {sum(1 for l in landmarks if l['placed'])}]); "
          f"unplaced: {', '.join(pack['meta']['unplaced_pois'])}")
    print(f"water {len(water)} (lakes {len(lakes)}: "
          f"{', '.join(l['name'] for l in lakes)}); parks {len(parks)}; "
          f"trails {len(trails)} runs / {trail_km} km; planted trees "
          f"{len(planted['points'])} (the T-240 overlay); street trees "
          f"{len(street_trees['points'])} (the T-304 overlay)")
    print(f"highway (T-309, scenery): {len(highway)} ways / {highway_km} km, "
          f"{highway_bridges} bridges; interchange trees "
          f"{len(highway_trees['points'])}")
    print("landcover (T-312): %d patches, ha by kind %s; %d ground tiles / %d quads; "
          "%d clumps (%d on the fringe, %d scrub)"
          % (len(landcover["polygons"]), lc_ha, len(landcover["ground"]["tiles"]),
             landcover["quads"], len(landcover["clumps"]["points"]),
             landcover["fringe"], landcover["scrub"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
