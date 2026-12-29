"""Build the player pigeon from nothing (T-270): mesh, texture, rig and clips.

The whole bird is this file. It reads no input asset, so the result is the
project's own work and may sit in a public repository. Run it with Blender 5.2+
headless (no window opens):

  blender -b --factory-startup --python-exit-code 1 -P tools/build_pigeon.py -- \
      --out assets/models/pigeon/pigeon.glb [--blend pigeon.blend] [--preview DIR]

  --out      the game asset (mesh + texture + rig + six clips in one .glb)
  --blend    also save an editable .blend (keep it OUTSIDE the Godot project)
  --preview  also render pose stills there, to judge the look without the game

How it is put together
  * Blender space, metres, real size: +Y is the beak, +Z is up, the feet stand on
    z = 0. The exporter turns that into the game's own convention (-Z forward), so
    the scene needs neither a scale nor a flip.
  * The BODY is a smooth union of ellipsoids sampled along hand-placed rings: the
    field gives the soft shape, the rings give clean loops for the neck to bend on.
  * The WINGS and TAIL are real feathers: thin separate blades under a covert pad,
    fanned by bones, so spread and folded are the same geometry.
  * The TEXTURE is painted per part in that part's own (u, v) grid.
  * POSES are written in the bird's rest axes, right side only; the left mirrors.
"""

import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

FPS = 60
ATLAS = 1024
RNG = np.random.default_rng(270)
SEAT = 0.014  # how far forward of the origin the bird rides: centres it on the player's collider
PLUMAGE_DIM = 0.43  # how far pale plumage is held down for the game's sun; retune if the lighting changes


def V(*a):
    return np.array(a, dtype=float)


def smooth(a, b, x):
    t = np.clip((np.asarray(x, dtype=float) - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


# --- the body field --------------------------------------------------------------

def _ellipsoid(p, c, r, pitch=0.0):
    q = p - c
    ca, sa = math.cos(math.radians(pitch)), math.sin(math.radians(pitch))
    q = np.stack([q[..., 0], q[..., 1] * ca + q[..., 2] * sa,
                  -q[..., 1] * sa + q[..., 2] * ca], -1)
    k0 = np.linalg.norm(q / r, axis=-1)
    k1 = np.linalg.norm(q / (r * r), axis=-1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)


def _cone(p, a, b, ra, rb):
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0.0, 1.0)
    return np.linalg.norm(p - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)


def _smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def body_field(p):
    d = _ellipsoid(p, V(0, -0.008, 0.153), V(0.079, 0.114, 0.071), 2)
    d = _smin(d, _ellipsoid(p, V(0, 0.048, 0.148), V(0.075, 0.070, 0.072), 20), 0.03)
    d = _smin(d, _ellipsoid(p, V(0, -0.105, 0.168), V(0.037, 0.062, 0.027), -4), 0.030)
    d = _smin(d, _cone(p, V(0, 0.062, 0.178), V(0, 0.112, 0.245), 0.050, 0.029), 0.030)
    d = _smin(d, _ellipsoid(p, V(0, 0.124, 0.264), V(0.0325, 0.0400, 0.0345), -6), 0.016)
    return d


# Ring guides in the mirror plane: (top y, top z, bottom y, bottom z).
RINGS = [
    (-0.158, 0.180, -0.158, 0.160), (-0.145, 0.188, -0.145, 0.148),
    (-0.120, 0.197, -0.120, 0.130), (-0.090, 0.207, -0.088, 0.110),
    (-0.060, 0.216, -0.055, 0.093), (-0.030, 0.222, -0.020, 0.082),
    (-0.004, 0.226, 0.017, 0.076), (0.016, 0.229, 0.050, 0.081),
    (0.032, 0.232, 0.079, 0.094), (0.046, 0.237, 0.101, 0.114),
    (0.057, 0.243, 0.114, 0.139), (0.066, 0.251, 0.121, 0.165),
    (0.073, 0.260, 0.124, 0.190), (0.079, 0.270, 0.127, 0.210),
    (0.085, 0.280, 0.131, 0.225), (0.093, 0.289, 0.137, 0.233),
    (0.104, 0.296, 0.143, 0.236), (0.118, 0.299, 0.148, 0.238),
    (0.132, 0.297, 0.153, 0.241), (0.145, 0.290, 0.157, 0.245),
    (0.154, 0.280, 0.160, 0.250),
]
BODY_SEGS = 11  # points from spine to keel, one side


def _cast(origin, dirs, far=0.16):
    """Outermost crossing of the body field along each direction."""
    ts = np.linspace(0.0, far, 400)
    pts = origin + dirs[:, None, :] * ts[None, :, None]
    inside = body_field(pts) < 0.0
    last = np.where(inside.any(1), inside.shape[1] - 1 - inside[:, ::-1].argmax(1), 0)
    # First exit from the centre: the fan never has to jump a concavity.
    first_out = np.where(inside.all(1), inside.shape[1] - 1, (~inside).argmax(1))
    lo = ts[np.maximum(np.minimum(last, first_out) - 1, 0)]
    hi = ts[np.minimum(first_out, len(ts) - 1)]
    for _ in range(24):
        mid = (lo + hi) / 2
        ins = body_field(origin + dirs * mid[:, None]) < 0.0
        lo, hi = np.where(ins, mid, lo), np.where(ins, hi, mid)
    return origin + dirs * lo[:, None]


def body_grid():
    """Right half: rings x segments x 3, spine (x = 0) first, keel (x = 0) last."""
    rows = []
    for ty, tz, by, bz in RINGS:
        top, bot = V(0, ty, tz), V(0, by, bz)
        c = (top + bot) / 2
        up = (top - bot) / np.linalg.norm(top - bot)
        th = np.linspace(0, math.pi, BODY_SEGS)
        dirs = np.stack([np.sin(th), up[1] * np.cos(th), up[2] * np.cos(th)], -1)
        ring = _cast(c, dirs)
        ring[0, 0] = ring[-1, 0] = 0.0
        rows.append(ring)
    tail = np.repeat(V(0, -0.166, 0.171)[None], BODY_SEGS, 0)
    face = np.repeat(V(0, 0.1645, 0.2625)[None], BODY_SEGS, 0)
    return np.array([tail] + rows + [face])


# --- mesh assembly ---------------------------------------------------------------

class Mesh:
    """Accumulates grids: vertices with weights, faces with corner uvs."""

    def __init__(self):
        self.v, self.w, self.f, self.uv = [], [], [], []

    def grid(self, pts, uvs, weights, out, rect):
        """pts R x C x 3; uvs R x C x 2 in 0..1 of `rect`; weights(i, j, p) -> dict;
        out(face centre, i, j) -> the direction the face must look."""
        r, c = pts.shape[:2]
        x0, y0, w, h = rect
        pad = 3.0
        base = len(self.v)
        for i in range(r):
            for j in range(c):
                self.v.append(pts[i, j])
                self.w.append(weights(i, j, pts[i, j]))
        px = (x0 + pad + uvs[..., 0] * (w - 2 * pad)) / ATLAS
        py = 1.0 - (y0 + pad + uvs[..., 1] * (h - 2 * pad)) / ATLAS
        for i in range(r - 1):
            for j in range(c - 1):
                idx = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
                keep = []
                for q in idx:  # collapsed corners (poles) drop out
                    if all(np.linalg.norm(pts[q] - pts[k]) > 1e-6 for k in keep):
                        keep.append(q)
                if len(keep) < 3:
                    continue
                p = np.array([pts[q] for q in keep])
                n = np.cross(p[1] - p[0], p[2] - p[0])
                if len(p) == 4:
                    n = n + np.cross(p[2] - p[0], p[3] - p[0])
                if n @ out(p.mean(0), i, j) < 0:
                    keep.reverse()
                self.f.append([base + a * c + b for a, b in keep])
                self.uv.append([(px[q], py[q]) for q in keep])

    def build(self, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(p) for p in self.v], [], self.f)
        layer = me.uv_layers.new(name="UVMap")
        flat = [c for face in self.uv for c in face]
        layer.data.foreach_set("uv", np.array(flat, dtype=np.float32).ravel())
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        groups = {}
        for i, w in enumerate(self.w):
            total = sum(w.values())
            for bone, x in w.items():
                if x / total > 1e-3:
                    if bone not in groups:
                        groups[bone] = ob.vertex_groups.new(name=bone)
                    groups[bone].add([i], x / total, "REPLACE")
        # Weld the grid seams (body mirror line, poles) without crossing parts.
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(me)
        seam = [v for v in bm.verts if v.is_boundary]
        bmesh.ops.remove_doubles(bm, verts=seam, dist=1e-6)
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        bm.to_mesh(me)
        bm.free()
        me.update()
        return ob


RECTS = {
    "body": (0, 0, 1024, 448),
    "arm": (0, 448, 512, 256), "hand": (512, 448, 256, 256),
    "eye": (768, 448, 128, 128), "beak": (896, 448, 64, 128), "cere": (960, 448, 64, 128),
    # The pink leg patch keeps grey neighbours: mipmaps bleed across patch borders.
    "tibia": (768, 576, 64, 128), "leg": (832, 576, 64, 128),
    "prim_top": (0, 704, 128, 320), "prim_bot": (128, 704, 128, 320),
    "sec_top": (256, 704, 128, 320), "sec_bot": (384, 704, 128, 320),
    "tail_top": (512, 704, 128, 320), "tail_bot": (640, 704, 128, 320),
}

MIRROR = V(-1, 1, 1)


def side_name(bone, s):
    return bone + ("R" if s > 0 else "L")


# --- anatomy numbers shared by mesh and rig (right side, x > 0) ---------------------

SHOULDER = V(0.056, 0.046, 0.190)
WRIST = V(0.156, 0.052, 0.193)
ELBOW = V(0.110, 0.030, 0.193)
FAN_ANGLES = (14.0, 40.0, 70.0)  # inner, mid, outer primary, degrees out from straight back
N_PRIM, N_SEC, N_TAIL = 9, 7, 11
HIP, HOCK, ANKLE = V(0.034, -0.012, 0.108), V(0.036, -0.030, 0.053), V(0.036, -0.012, 0.007)
TAIL_ROOT = V(0, -0.128, 0.171)


def prim_base(t):
    """Where primary t (0 inner .. 1 outer) leaves the hand."""
    return V(0.150 + 0.068 * t, 0.018 + 0.030 * t, 0.190 - 0.0012 * t)


def prim_angle(t):
    return float(np.interp(t, [0, 0.5, 1], FAN_ANGLES))


# --- part builders -----------------------------------------------------------------

def add_body(m):
    g = body_grid()
    r, c = g.shape[:2]
    u, v = np.meshgrid(np.linspace(0, 1, r), np.linspace(0, 1, c), indexing="ij")
    uv = np.stack([u, v], -1)
    centre = g.mean(1) * V(0, 1, 1)

    def weights(i, j, p):
        # Along the ring index: the neck chain takes over smoothly.
        neck = float(smooth(8.0, 12.0, i))
        upper = float(smooth(11.0, 14.5, i))
        head = float(smooth(14.0, 17.0, i))
        tail = float(1.0 - smooth(0.0, 3.0, i))
        w = {"Body": (1 - neck) * (1 - tail), "Tail": tail, "Neck": neck * (1 - upper),
             "NeckUp": neck * upper * (1 - head), "Head": neck * upper * head}
        return {k: x for k, x in w.items() if x > 0}

    for s in (1, -1):
        pts = g * V(s, 1, 1)
        m.grid(pts, uv, weights,
               lambda p, i, j: p - (centre[i] + centre[min(i + 1, r - 1)]) / 2, RECTS["body"])
    return g


CHORD = [0.0, 0.05, 0.16, 0.34, 0.56, 0.78, 1.0]


def arm_weights(x):
    """The arm pad and the secondaries bend together at the elbow."""
    t = float(smooth(0.092, 0.128, x))
    return {"Wing": 1.0 - t, "WingFore": t}


def add_pad(m, stations, rect, weigh, thick, camber, lift):
    """A covert pad: a lens section swept along the span. stations: (x, lead y, trail y,
    thickness factor). v runs trailing edge (under) 0 -> leading edge .5 -> trailing (top) 1."""
    loop = [(-c, c) for c in reversed(CHORD)] + [(c, c) for c in CHORD[1:]]
    pts, uvs = [], []
    x0, x1 = stations[0][0], stations[-1][0]
    for x, le, te, tf in stations:
        row, ruv = [], []
        for sgn, c in loop:
            half = thick * tf * (2.6 * math.sqrt(c) * (1 - c) ** 0.9 + 0.10 * c)
            mid = camber * 4 * c * (1 - c) * (0.35 + 0.65 * tf) - 0.004 * c * c
            z = SHOULDER[2] + lift + mid + (half if sgn > 0 else (-0.55 * half if sgn < 0 else 0))
            row.append(V(x, le + (te - le) * c, z))
            ruv.append(((x - x0) / (x1 - x0), 0.5 + 0.5 * sgn))
        pts.append(row)
        uvs.append(ruv)
    pts, uvs = np.array(pts), np.array(uvs)
    n = len(CHORD) - 1
    for s in (1, -1):
        m.grid(pts * V(s, 1, 1), uvs,
               lambda i, j, p, s=s: {side_name(b, s): x for b, x in weigh(abs(p[0])).items() if x > 0},
               lambda p, i, j: V(0, 0.25 if j in (n - 1, n) else 0, 1 if j >= n else -1), rect)


def add_feather(m, base, angle, length, width, kind, weights, roll=0.0, droop=0.05,
                tip=0.45, sides=(1, -1), pitch=0.0):
    """One blade: a raised shaft between two vanes, a top and an under sheet."""
    a = math.radians(angle)
    d = V(math.sin(a), -math.cos(a), 0)
    side = V(math.cos(a), math.sin(a), 0)
    rc, rs = math.cos(math.radians(roll)), math.sin(math.radians(roll))
    ts = np.array([0.0, 0.3, 0.58, 0.80, 0.93, 1.0])
    ws = np.array([0.55, 0.86, 1.0, 0.94, 0.72, tip * 0.62])
    top, bot, uv = [], [], []
    for t, w in zip(ts, ws):
        c = base + d * length * t + V(0, 0, -droop * length * t * t + math.tan(math.radians(pitch)) * length * t)
        row_t, row_b, row_u = [], [], []
        for q in (-1, 0, 1):
            off = side * (q * w * width / 2 * rc)
            z = q * w * width / 2 * rs + (0.0011 if q == 0 else 0.0)
            back = -0.035 * length * abs(q) * (t ** 3)  # rounds the tip
            p = c + off + d * back + V(0, 0, z)
            row_t.append(p)
            row_b.append(p - V(0, 0, 0.0006 + (0.0009 if q == 0 else 0)))
            row_u.append((0.5 + 0.5 * q * w, t))
        top.append(row_t)
        bot.append(row_b)
        uv.append(row_u)
    top, bot, uv = np.array(top), np.array(bot), np.array(uv)
    for s in sides:
        w = {(b if b in ("Tail", "TailL", "TailR") else side_name(b, s)): x
             for b, x in weights.items() if x > 0}
        if kind == "tail" and s < 0:
            w = {{"TailR": "TailL"}.get(b, b): x for b, x in w.items()}
        m.grid(top * V(s, 1, 1), uv, lambda i, j, p: w, lambda p, i, j: V(0, 0, 1), RECTS[kind + "_top"])
        m.grid(bot * V(s, 1, 1), uv, lambda i, j, p: w, lambda p, i, j: V(0, 0, -1), RECTS[kind + "_bot"])


def add_wings(m):
    # Arm pad: broad, closed by a rounded outer end — the "shoulder shield" when folded.
    add_pad(m, [(0.040, 0.058, -0.022, 0.8), (0.062, 0.070, -0.026, 1.0), (0.090, 0.078, -0.027, 1.0),
                (0.120, 0.083, -0.024, 0.95), (0.145, 0.083, -0.016, 0.80), (0.163, 0.076, -0.004, 0.55),
                (0.173, 0.062, 0.012, 0.12)], RECTS["arm"], arm_weights, 0.0085, 0.010, 0.0)
    # Hand pad: tucks under the arm pad, covers the primary roots.
    add_pad(m, [(0.138, 0.074, 0.010, 0.8), (0.165, 0.080, 0.006, 1.0), (0.195, 0.076, 0.010, 0.9),
                (0.222, 0.064, 0.022, 0.65), (0.240, 0.050, 0.034, 0.15)],
            RECTS["hand"], lambda x: {"WingHand": 1.0}, 0.0058, 0.005, -0.0015)
    for i in range(N_SEC):
        t = i / (N_SEC - 1)
        base = V(0.066 + 0.090 * t, 0.010 + 0.004 * t, 0.1905 - 0.0009 * i)
        add_feather(m, base, 2 + 11 * t, 0.088 - 0.006 * t, 0.029, "sec", arm_weights(base[0]),
                    roll=5, droop=0.10, tip=0.75)
    for i in range(N_PRIM):
        t = i / (N_PRIM - 1)
        if t <= 0.5:
            w = {"WingFanB": 1 - 2 * t, "WingFanA": 2 * t}
        else:
            w = {"WingFanA": 2 - 2 * t, "WingHand": 2 * t - 1}
        length = 0.098 + 0.040 * math.sin(math.pi * min(t, 0.86) / 1.72)
        add_feather(m, prim_base(t), prim_angle(t), length, 0.0245 - 0.004 * t, "prim", w,
                    roll=5, droop=0.06, tip=0.42)


def add_tail(m):
    for i in range(N_TAIL):
        k = i - (N_TAIL - 1) / 2
        t = abs(k) / ((N_TAIL - 1) / 2)
        base = V(0.0032 * abs(k), -0.128, 0.1735 - 0.0011 * abs(k))
        add_feather(m, base, 27 * t, 0.098 - 0.006 * t, 0.029, "tail",
                    {"Tail": 1 - t, "TailR": t}, roll=-4 if k else 0, droop=0.03, tip=0.85,
                    sides=(1,) if k >= 0 else (-1,))


def tube(path, radii, segs, up=V(0, 0, 1), squash=1.0):
    """Rings around a polyline, closed at both ends by collapsed rings."""
    path = np.array(path)
    rows = []
    for i, p in enumerate(path):
        d = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
        d = d / np.linalg.norm(d)
        ref = up if abs(d @ up) < 0.95 else V(0, 1, 0)
        a = np.cross(d, ref)
        a /= np.linalg.norm(a)
        b = np.cross(a, d)
        th = np.linspace(0, 2 * math.pi, segs + 1)
        rows.append(p + radii[i] * (np.cos(th)[:, None] * a + squash * np.sin(th)[:, None] * b))
    return np.array(rows), path


def add_tube(m, path, radii, segs, rect, weights, squash=1.0, v0=0.0, v1=1.0, sides=(1, -1)):
    pts, axis = tube(path, radii, segs, squash=squash)
    r, c = pts.shape[:2]
    u, v = np.meshgrid(np.linspace(0, 1, c), np.linspace(v0, v1, r))
    uv = np.stack([u, v], -1)
    for s in sides:
        f = V(s, 1, 1)
        def w(i, j, p, s=s):
            got = weights(i / (r - 1))
            return {(b[:-1] + ("R" if s > 0 else "L") if b.endswith("*") else b): x for b, x in got.items()}
        m.grid(pts * f, uv, w, lambda p, i, j, f=f: p - (axis[i] + axis[i + 1]) / 2 * f, rect)


def add_head_bits(m):
    head = lambda t: {"Head": 1.0}
    e = 1e-5
    # Upper bill hooks over the lower one.
    add_tube(m, [(0, 0.150, 0.2585), (0, 0.158, 0.2580), (0, 0.168, 0.2560), (0, 0.1775, 0.2520),
                 (0, 0.1840, 0.2465), (0, 0.1855, 0.2430)],
             [0.0115, 0.0098, 0.0072, 0.0052, 0.0030, e], 10, RECTS["beak"], head, 0.78, 0, 1, (1,))
    add_tube(m, [(0, 0.150, 0.2525), (0, 0.160, 0.2515), (0, 0.170, 0.2492), (0, 0.1785, 0.2465), (0, 0.1800, 0.2460)],
             [0.0096, 0.0076, 0.0054, 0.0028, e], 8, RECTS["beak"], head, 0.52, 0.0, 0.8, (1,))
    # The white cere: two soft lobes over the nostrils.
    lobe = [(0.0, 0.0), (0.12, 0.52), (0.32, 0.86), (0.55, 1.0), (0.78, 0.80), (0.92, 0.48), (1.0, 0.0)]
    a, b = V(0.0034, 0.1545, 0.2655), V(0.0034, 0.1715, 0.2590)
    add_tube(m, [a + (b - a) * t + V(0, 0, 0.0012 * math.sin(math.pi * t)) for t, _ in lobe],
             [max(0.0053 * q, e) for _, q in lobe], 10, RECTS["cere"], head, 0.85)
    # Eyes: shallow domes, uv = disc.
    c, n = V(0.0292, 0.1375, 0.2690), V(0.955, 0.27, 0.12)
    n /= np.linalg.norm(n)
    a = np.cross(V(0, 0, 1), n)
    a /= np.linalg.norm(a)
    b = np.cross(n, a)
    rad, rows, uvs = 0.0092, [], []
    for q in (0.0, 0.3, 0.6, 0.85, 1.0):
        th = np.linspace(0, 2 * math.pi, 15)
        h = 0.0044 * math.sqrt(max(0.0, 1 - (q * 0.97) ** 2))
        rows.append(c + n * h + rad * q * (np.cos(th)[:, None] * a + np.sin(th)[:, None] * b))
        uvs.append(np.stack([0.5 + 0.5 * q * np.cos(th), 0.5 - 0.5 * q * np.sin(th)], -1))
    for s in (1, -1):
        f = V(s, 1, 1)
        m.grid(np.array(rows) * f, np.array(uvs), lambda i, j, p: {"Head": 1.0},
               lambda p, i, j, f=f: n * f, RECTS["eye"])


def add_legs(m):
    e = 1e-5
    add_tube(m, [HIP + V(0, 0.004, 0.012), HIP + V(0, 0.002, -0.006), HIP + (HOCK - HIP) * 0.45,
                 HIP + (HOCK - HIP) * 0.80, HOCK + V(0, 0.001, -0.001)],
             [0.020, 0.0225, 0.0165, 0.0095, 0.0062], 9, RECTS["tibia"],
             lambda t: {"Leg*": float(smooth(0.05, 0.35, t)) + 0.02, "Body": 1.0 - float(smooth(0.05, 0.35, t))})
    add_tube(m, [HOCK + V(0, -0.001, 0.008), HOCK, HOCK + (ANKLE - HOCK) * 0.5, ANKLE],
             [0.0050, 0.0062, 0.0050, 0.0060], 7, RECTS["leg"], lambda t: {"Shin*": 1.0}, 1.0, 0.0, 0.6)
    for ang, ln, z in ((-27, 0.031, 0), (2, 0.036, 0), (30, 0.030, 0), (183, 0.020, 0)):
        a = math.radians(ang)
        d = V(math.sin(a), math.cos(a), 0)
        p = ANKLE * V(1, 1, 0)
        add_tube(m, [p + V(0, 0, 0.0070), p + d * 0.35 * ln + V(0, 0, 0.0058), p + d * 0.72 * ln + V(0, 0, 0.0042),
                     p + d * 0.86 * ln + V(0, 0, 0.0036), p + d * 1.08 * ln + V(0, 0, 0.0008)],
                 [0.0056, 0.0046, 0.0040, 0.0026, e], 6, RECTS["leg"], lambda t: {"Foot*": 1.0}, 0.85, 0.35, 1.0)


# --- paint -------------------------------------------------------------------------

def rgb(h):
    return V(*[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


C = {k: rgb(h) for k, h in {
    "slate": "8790A0", "belly": "A3AAB6", "back": "9CA5B3", "rump": "D9DFE6", "head": "566073",
    "green": "2F8C78", "teal": "3E7F93", "purple": "7A5486", "breast": "8A7F95", "shield": "AEB6C2",
    "bar": "2A2D36", "flight": "4A505D", "tip": "363A45", "under": "D9DDE3", "tailg": "7C8596",
    "bill": "3B3D45", "cere": "F3F0EA", "pink": "D9604F", "claw": "3A3035", "iris": "F0782A",
}.items()}


def mix(a, b, t):
    return a + (b - a) * np.asarray(t)[..., None]


def scales(a, b, size_a, size_b, strength=0.10):
    """Overlapping feather scallops: brightness multiplier over metric coords."""
    best = np.ones_like(a)
    row = np.floor(a / size_a)
    for k in (0, 1):
        r0 = row - k
        cb = b / size_b + 0.5 * np.mod(r0, 2)
        fb = cb - np.floor(cb) - 0.5
        fa = a / size_a - r0
        edge = np.sqrt((fb * 1.55) ** 2 + (np.clip(fa - 0.75, 0, None) * 1.35) ** 2)
        inside = edge < 0.80
        shade = 1.0 + strength * 0.5 - strength * 2.0 * smooth(0.52, 0.80, edge)
        best = np.where(inside & (k == 1), shade, best) if k == 1 else shade
    return best


def paint_atlas(body):
    img = np.ones((ATLAS, ATLAS, 3)) * C["slate"]

    def region(name):
        x, y, w, h = RECTS[name]
        u, v = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
        return (slice(y, y + h), slice(x, x + w)), u, v

    # Body: back-project every texel onto the ring grid, then colour by position.
    sl, u, v = region("body")
    r, c = body.shape[:2]
    fi, fj = u * (r - 1), v * (c - 1)
    i0, j0 = np.minimum(fi.astype(int), r - 2), np.minimum(fj.astype(int), c - 2)
    ti, tj = (fi - i0)[..., None], (fj - j0)[..., None]
    p = ((body[i0, j0] * (1 - tj) + body[i0, j0 + 1] * tj) * (1 - ti)
         + (body[i0 + 1, j0] * (1 - tj) + body[i0 + 1, j0 + 1] * tj) * ti)
    y, z = p[..., 1], p[..., 2]
    col = np.broadcast_to(C["slate"], p.shape).copy()
    col = mix(col, C["back"], smooth(0.35, 0.15, v) * smooth(0.06, 0.02, y))
    col = mix(col, C["belly"], smooth(0.62, 0.95, v) * smooth(0.07, 0.0, y))
    col = mix(col, C["rump"], smooth(0.62, 0.42, v) * smooth(-0.066, -0.088, y) * smooth(-0.156, -0.136, y))
    # The neck: a violet collar under a green one, both dissolving at the edges.
    ring = u * (r - 1) + 0.9 * np.sin(v * math.pi * 2) * 0.35
    col = mix(col, C["breast"], smooth(7.0, 9.5, ring) * smooth(0.1, 0.5, v))
    col = mix(col, C["purple"], smooth(9.6, 11.2, ring) * smooth(13.4, 12.2, ring) * 0.9)
    col = mix(col, C["green"], smooth(11.4, 12.8, ring))
    col = mix(col, C["teal"], smooth(12.8, 14.2, ring) * 0.6)
    col = mix(col, C["head"], smooth(13.9, 15.3, ring))
    seg = np.linalg.norm(np.diff(body.mean(1), axis=0), axis=1)
    along = np.interp(fi, np.arange(r), np.concatenate([[0], np.cumsum(seg)]))
    girth = np.interp(fi, np.arange(r), np.linalg.norm(np.diff(body, axis=1), axis=2).sum(1))
    gq = np.interp(along, along[0, ::8], girth[0, ::8])
    fade = smooth(15.5, 13.5, ring)
    s = scales(along.max() - along, v * np.round(gq / 0.012) * 0.012, 0.0125, 0.012, 0.12)
    col *= (1 + (s - 1) * (0.25 + 0.75 * fade))[..., None]
    col *= (1.0 - 0.10 * smooth(0.55, 1.0, v))[..., None]
    img[sl] = col

    # Wing pads. v: 0 trailing under, .5 leading edge, 1 trailing on top.
    for name, span, chord in (("arm", 0.133, 0.100), ("hand", 0.10, 0.066)):
        sl, u, v = region(name)
        ch = np.abs(v - 0.5) * 2
        top = mix(np.broadcast_to(C["shield"], u.shape + (3,)), C["slate"], 0.35 * smooth(0.5, 1.0, u))
        if name == "hand":
            top = mix(top, C["flight"], smooth(0.25, 1.0, u) * 0.75)
        top = top * scales(ch * chord, u * span, 0.0155, 0.0150, 0.16)[..., None]
        if name == "arm":  # the first of the two wing bars
            wob = 0.018 * np.abs(np.sin(u * math.pi * 8))
            top = mix(top, C["bar"], smooth(0.735, 0.755, ch - wob) * smooth(0.985, 0.965, ch - wob * 0.4)
                      * smooth(0.10, 0.16, u))
        under = np.broadcast_to(C["under"], u.shape + (3,)) * scales(ch * chord, u * span, 0.017, 0.017, 0.08)[..., None]
        img[sl] = np.where((v > 0.47)[..., None], top, under)

    # Flight and tail feathers. u across (shaft at .5), v root -> tip.
    def blade(name, colour):
        sl, u, v = region(name)
        col = colour(u, v)
        barbs = 1.0 + 0.035 * np.sin((v * 46 + np.abs(u - 0.5) * 22) * 2 * math.pi)
        col = col * barbs[..., None]
        col = mix(col, col * 0.72, smooth(0.030, 0.012, np.abs(u - 0.5)))
        rim = np.abs(u - 0.5) * 2
        col = mix(col, np.clip(col * 1.32 + 0.03, 0, 1), smooth(0.80, 0.93, rim) * smooth(0.25, 0.5, v) * 0.8)
        img[sl] = col

    full = lambda c, u: np.broadcast_to(C[c], u.shape + (3,))
    blade("prim_top", lambda u, v: mix(mix(full("slate", u), C["flight"], smooth(0.15, 0.55, v)), C["tip"], smooth(0.55, 0.95, v)))
    blade("prim_bot", lambda u, v: mix(full("under", u), C["slate"], smooth(0.35, 0.95, v)))
    blade("sec_top", lambda u, v: mix(mix(full("shield", u), C["bar"], smooth(0.66, 0.69, v) * smooth(0.90, 0.87, v)),
                                      C["tailg"], smooth(0.88, 0.91, v)))
    blade("sec_bot", lambda u, v: mix(full("under", u), C["slate"], smooth(0.62, 0.80, v)))
    blade("tail_top", lambda u, v: mix(mix(full("tailg", u), C["bar"], smooth(0.66, 0.71, v)), C["tailg"], smooth(0.945, 0.965, v)))
    blade("tail_bot", lambda u, v: mix(full("belly", u), C["bar"], smooth(0.62, 0.74, v)))

    sl, u, v = region("eye")
    d = np.hypot(u - 0.5, v - 0.5) * 2
    eye = mix(full("iris", u) * (0.80 + 0.35 * smooth(0.35, 0.80, d))[..., None], V(0.03, 0.03, 0.04), smooth(0.47, 0.42, d))
    eye = mix(eye, C["bill"] * 0.6, smooth(0.80, 0.85, d))
    eye = mix(eye, C["head"] * 1.25, smooth(0.93, 0.97, d))
    img[sl] = mix(eye, V(1, 1, 1), smooth(0.17, 0.12, np.hypot(u - 0.60, v - 0.36) * 2))
    sl, u, v = region("beak")
    img[sl] = mix(full("bill", u) * 1.25, C["bill"] * 0.75, smooth(0.2, 0.9, v))
    sl, u, v = region("cere")
    img[sl] = full("cere", u) * (1 - 0.10 * smooth(0.6, 1, v))[..., None]
    sl, u, v = region("leg")
    img[sl] = mix(full("pink", u) * (1.0 + 0.07 * np.sin(v * 2 * math.pi * 16))[..., None], C["claw"], smooth(0.875, 0.895, v))
    sl, u, v = region("tibia")
    img[sl] = mix(full("belly", u) * 0.92, C["slate"], smooth(0.4, 0.9, v))

    grain = RNG.normal(0, 1, (ATLAS // 8, ATLAS // 8)).repeat(8, 0).repeat(8, 1)
    for ax in (0, 1):  # soft plumage mottling
        for _ in range(3):
            grain = (np.roll(grain, 3, ax) + grain + np.roll(grain, -3, ax)) / 3
    mask = np.ones((ATLAS, ATLAS))
    ex, ey, ew, eh = RECTS["eye"]
    mask[ey:ey + eh, ex:ex + 256] = 0
    img *= (1 + 0.04 * grain * mask)[..., None]
    img = np.clip(img, 0, 1)
    # The game's sun over an ACES curve whites out anything pale: hold the light
    # plumage down to about a third of its reflectance and leave the darks alone.
    lum = img.mean(-1)
    dim = np.where(mask > 0, PLUMAGE_DIM, 0.14) * smooth(0.20, 0.66, lum)
    img *= (1 - dim)[..., None]
    out = np.ones((ATLAS, ATLAS, 4), dtype=np.float32)
    out[..., :3] = np.round(img[::-1] * 255) / 255
    tex = bpy.data.images.new("plumage", ATLAS, ATLAS, alpha=False)
    tex.pixels.foreach_set(out.ravel())
    tex.file_format = "PNG"
    tex.pack()
    return tex


# --- rig ---------------------------------------------------------------------------

def rig_spec():
    """name -> (parent, head, tail). Right side only; '*' expands to both sides."""
    fan = lambda t: prim_base(t)
    out = lambda b, t, l=0.05: b + l * V(math.sin(math.radians(prim_angle(t))), -math.cos(math.radians(prim_angle(t))), 0)
    return {
        "Root": (None, V(0, 0, 0), V(0, 0.05, 0)),
        "Body": ("Root", V(0, -0.012, 0.120), V(0, 0.040, 0.120)),
        "Neck": ("Body", V(0, 0.062, 0.180), V(0, 0.088, 0.212)),
        "NeckUp": ("Neck", V(0, 0.088, 0.212), V(0, 0.108, 0.244)),
        "Head": ("NeckUp", V(0, 0.108, 0.244), V(0, 0.150, 0.262)),
        "Tail": ("Body", TAIL_ROOT, TAIL_ROOT + V(0, -0.06, 0)),
        "Tail*": ("Tail", TAIL_ROOT + V(0.006, 0, 0), TAIL_ROOT + V(0.030, -0.05, 0)),
        "Wing*": ("Body", SHOULDER, ELBOW),
        "WingFore*": ("Wing*", ELBOW, WRIST),
        "WingHand*": ("WingFore*", WRIST, prim_base(1.0) + V(0, 0.006, 0)),
        "WingFanA*": ("WingHand*", fan(0.5), out(fan(0.5), 0.5)),
        "WingFanB*": ("WingHand*", fan(0.0), out(fan(0.0), 0.0)),
        "Leg*": ("Body", HIP, HOCK),
        "Shin*": ("Leg*", HOCK, ANKLE),
        "Foot*": ("Shin*", ANKLE, ANKLE + V(0, 0.03, 0)),
    }


def build_rig():
    arm = bpy.data.armatures.new("PigeonRig")
    ob = bpy.data.objects.new("PigeonRig", arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (parent, h, t) in rig_spec().items():
        for s in ((1, -1) if name.endswith("*") else (1,)):
            suffix = "R" if s > 0 else "L"
            b = arm.edit_bones.new(name.replace("*", suffix))
            b.head, b.tail = Vector(h * V(s, 1, 1)), Vector(t * V(s, 1, 1))
            if parent:
                b.parent = arm.edit_bones[parent.replace("*", suffix)]
            b.align_roll(Vector((0, 0, 1)) if abs((b.tail - b.head).normalized().z) < 0.8 else Vector((0, 1, 0)))
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


# --- posing ------------------------------------------------------------------------
# A pose maps a bone to a 4x4 "delta" written in the REST axes of the whole bird,
# pivoting on the bone's head and riding its parent. X = pitch (+ nose up),
# Y = roll, Z = yaw (+ toward the bird's left).

def rx(d): return Matrix.Rotation(math.radians(d), 4, "X")
def ry(d): return Matrix.Rotation(math.radians(d), 4, "Y")
def rz(d): return Matrix.Rotation(math.radians(d), 4, "Z")
def tr(x, y, z): return Matrix.Translation((x, y, z))


FLIP = Matrix.Diagonal((-1, 1, 1, 1))


class Pose(dict):
    def both(self, bone, m, m_left=None):
        """Right-side delta; the left side is its mirror image."""
        self[bone + "R"] = m
        self[bone + "L"] = FLIP @ (m if m_left is None else m_left) @ FLIP


def pivoted(bone, delta, heads):
    h = heads[bone]
    return Matrix.Translation(h) @ delta @ Matrix.Translation(-h)


def lerp_pose(a, b, t):
    out = Pose()
    for k in set(a) | set(b):
        la, qa, _ = a.get(k, Matrix()).decompose()
        lb, qb, _ = b.get(k, Matrix()).decompose()
        out[k] = Matrix.LocRotScale(la.lerp(lb, t), qa.slerp(qb, t), None)
    return out


def wing_open(p, lift, sweep=0.0, hand_lift=0.0, hand_sweep=0.0, twist=0.0, fore=0.0, fan=0.0):
    """Degrees: lift raises the tip, sweep pulls it back, fan > 0 closes the primaries."""
    p.both("Wing", ry(-lift) @ rz(-sweep) @ rx(twist))
    p.both("WingHand", ry(-hand_lift) @ rz(-hand_sweep))
    p.both("WingFore", ry(-fore))
    p.both("WingFanA", rz(fan * 0.5))
    p.both("WingFanB", rz(fan))


FOLD = dict(pos=V(0.0574, 0.0371, 0.2029), roll=53.1, toe=-2.1, rake=-1.3, curl=51.9,
            hand=(-0.0317, -0.0659, -0.0084), hand_yaw=-86.0, hand_roll=-18.7, hand_tip=16.0,
            fan_a=40.3, fan_b=86.5)


def wing_fold(p, **over):
    """The wing laid down the flank: it rolls tip-down at the shoulder and curls under at
    the elbow, so every feather still points aft; the hand slides in beneath the arm pad
    and shuts its fan into one blade over the tail."""
    f = {**FOLD, **over}
    # toe turns the rear edge in toward the rump, rake tips it up or down.
    p.both("Wing", tr(*(f["pos"] - SHOULDER)) @ rz(-f["toe"]) @ rx(f["rake"]) @ ry(f["roll"]))
    p.both("WingFore", ry(f["curl"]))
    p.both("WingHand", tr(*f["hand"]) @ ry(f["hand_roll"]) @ rx(f["hand_tip"]) @ rz(f["hand_yaw"]))
    p.both("WingFanA", rz(f["fan_a"]))
    p.both("WingFanB", rz(f["fan_b"]))


def tail_fan(p, close, pitch=0.0, yaw=0.0):
    p["Tail"] = rx(pitch) @ rz(yaw)
    p.both("Tail", rz(-close))


def legs_tucked(p, leg=-66.0, shin=-46.0, foot=-68.0):
    p.both("Leg", tr(-0.006, -0.008, 0.020) @ rx(leg))
    p.both("Shin", rx(shin))
    p.both("Foot", rx(foot))


def world(p, bone, heads, parents):
    m = Matrix()
    chain = []
    while bone:
        chain.append(bone)
        bone = parents[bone]
    for b in reversed(chain):
        m = m @ pivoted(b, p.get(b, Matrix()), heads)
    return m


def plant(p, side, dy, dz, foot_pitch, heads, parents):
    """Two-bone reach: puts the ankle at its rest spot + (dy fwd, dz up), hock bent back."""
    s = 1 if side == "R" else -1
    mir = lambda q: Vector((q[0] * s, q[1], q[2]))
    hip, hock, ankle = mir(HIP), mir(HOCK), mir(ANKLE)
    inv = world(p, "Body", heads, parents).inverted()
    goal = inv @ (ankle + Vector((0, dy, dz)))
    l1, l2 = (hock - hip).length, (ankle - hock).length
    d = goal - hip
    dist = min(d.length, (l1 + l2) * 0.999)
    u = d.normalized()
    back = Vector((0, -1, 0))
    back = (back - u * back.dot(u)).normalized()
    along = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
    knee = hip + u * along + back * math.sqrt(max(l1 * l1 - along * along, 0.0))
    q1 = (hock - hip).rotation_difference(knee - hip).to_matrix().to_4x4()
    p["Leg" + side] = q1
    local = q1.inverted() @ (hip + u * dist - knee)
    q2 = (ankle - hock).rotation_difference(local).to_matrix().to_4x4()
    p["Shin" + side] = q2
    have = world(p, "Shin" + side, heads, parents).to_3x3()
    p["Foot" + side] = (have.inverted() @ rx(foot_pitch).to_3x3()).to_4x4()


def pose_glide(phase=0.0):
    p = Pose()
    k = math.sin(phase * 2 * math.pi)
    wing_open(p, 9 + 0.9 * k, sweep=4, hand_lift=5 + 1.6 * math.sin(phase * 2 * math.pi - 0.8), hand_sweep=4, fore=2)
    tail_fan(p, 3, pitch=0.8 * k)
    p["Neck"], p["NeckUp"], p["Head"] = rx(-8), rx(-8), rx(12)
    legs_tucked(p)
    return p


def pose_dive(phase=0.0):
    p = Pose()
    k = math.sin(phase * 2 * math.pi)
    wing_open(p, 5 + 0.6 * k, sweep=50, hand_lift=-3 + 1.5 * k, hand_sweep=16, fore=-3, fan=34)
    for s in "LR":  # Pull the bent wing in against the shoulder.
        p["Wing" + s] = tr(-0.006 if s == "R" else 0.006, 0, -0.006) @ p["Wing" + s]
    tail_fan(p, 21, pitch=1.0 * k)
    p["Neck"], p["NeckUp"], p["Head"] = rx(-17), rx(-13), rx(17)
    legs_tucked(p, -70, -40, -66)
    return p


def pose_stand(heads, parents, pitch=24.0, drop=0.004, neck=(-6, -6, 0), head_yaw=0.0, head_tilt=0.0,
               feet=None, sway=0.0, tail_pitch=0.0, shift=0.0):
    """Upright on two planted feet. neck = extra pitch on Neck, NeckUp, Head."""
    p = Pose()
    p["Body"] = tr(sway, shift, -drop) @ rx(pitch)
    p["Neck"] = rx(neck[0] + 8)
    p["NeckUp"] = rz(head_yaw * 0.35) @ rx(neck[1])
    level = -(pitch + neck[0] + 8 + neck[1]) - 4 + neck[2]
    p["Head"] = rx(level) @ rz(head_yaw * 0.65) @ ry(head_tilt)
    wing_fold(p)
    tail_fan(p, 21, pitch=tail_pitch)
    feet = feet or {"L": (0, 0, 0), "R": (0, 0, 0)}
    for s, (dy, dz, fp) in feet.items():
        plant(p, s, dy, dz, fp, heads, parents)
    return p


def keyed(t, keys):
    """Eased interpolation through (time, value) keys; values are scalars."""
    for (t0, a), (t1, b) in zip(keys, keys[1:]):
        if t <= t1:
            return a + (b - a) * float(smooth(0, 1, (t - t0) / max(t1 - t0, 1e-6)))
    return keys[-1][1]


def clips(heads, parents):
    """name -> (frame count, frame -> Pose). Loops repeat frame 0 on their last frame."""

    def glide(f, n=120):
        return pose_glide(f / n)

    def dive(f, n=60):
        return pose_dive(f / n)

    def flap(f, n=11):
        # Down through the power stroke, back up folded, home at the glide pose it left:
        # the body carries no motion of its own, the flight model owns the lift.
        x = f / n
        t = x ** 0.86
        dip = 0.5 - 0.5 * math.cos(2 * math.pi * t)
        lag = math.sin(2 * math.pi * t)
        p = pose_glide(0.0)
        env = math.sin(math.pi * x)
        wing_open(p, 9 - 58 * dip, sweep=4 - 9 * dip + 6 * env * max(-lag, 0),
                  hand_lift=5 + 24 * lag * env,
                  hand_sweep=4 + 30 * max(-lag, 0) * env, twist=-10 * lag * env,
                  fore=2 + 10 * lag * env, fan=20 * max(-lag, 0) * env)
        edge = float(smooth(0, 0.12, x) * smooth(1, 0.88, x))
        return lerp_pose(pose_glide(0.0), p, edge)  # the first and last frames ARE the glide

    def stand(f, n=300):
        t = f / FPS
        br = math.sin(2 * math.pi * f / n * 3)
        yaw = keyed(t, [(0, 0), (0.7, 0), (0.80, 38), (1.75, 38), (1.86, 12), (2.3, 12), (2.42, -34),
                        (3.5, -34), (3.62, 0), (5, 0)])
        tilt = keyed(t, [(0, 0), (1.05, 0), (1.15, 14), (1.7, 14), (1.8, 0), (2.75, 0), (2.85, -16), (3.4, -16), (3.55, 0), (5, 0)])
        nod = keyed(t, [(0, 0), (0.7, 0), (0.75, 6), (0.86, 0), (2.3, 0), (2.36, 6), (2.46, 0), (3.5, 0), (3.56, 6),
                        (3.66, 0), (4.3, 0), (4.38, -9), (4.5, 0), (5, 0)])
        flick = keyed(t, [(0, 0), (4.02, 0), (4.10, 9), (4.20, -3), (4.32, 0), (5, 0)])
        return pose_stand(heads, parents, pitch=24 + 0.7 * br, neck=(-6 - nod, -6 - 0.4 * br, nod * 0.6),
                          head_yaw=yaw, head_tilt=tilt, tail_pitch=flick)

    def waddle(f, n=24):
        x = f / n
        feet = {}
        for s, off in (("R", 0.0), ("L", 0.5)):
            q = (x + off) % 1.0
            if q < 0.55:  # stance: the foot slides back under the bird
                k = q / 0.55
                feet[s] = (0.040 - 0.080 * k, 0.0, -28 * float(smooth(0.75, 1.0, k)) + 6 * float(smooth(0.12, 0, k)))
                if k > 0.75:
                    feet[s] = (feet[s][0], 0.006 * float(smooth(0.75, 1.0, k)), feet[s][2])
            else:  # swing: lifted, toes trailing, then reaching
                k = (q - 0.55) / 0.45
                feet[s] = (-0.040 + 0.080 * float(smooth(0, 1, k)), 0.006 * (1 - k) + 0.022 * math.sin(math.pi * k),
                           -28 + 34 * float(smooth(0, 0.9, k)) - 14 * math.sin(math.pi * k))
        # The pigeon head: thrust fast, then hold still in the world while the body catches up.
        h = (2 * x + 0.1) % 1.0
        fwd = float(smooth(0, 0.34, h)) if h < 0.34 else 1.0 - (h - 0.34) / 0.66
        roll = math.sin(2 * math.pi * x)
        p = pose_stand(heads, parents, pitch=19, drop=0.007 + 0.003 * math.cos(4 * math.pi * x),
                       neck=(-8 - 24 * fwd, -8 - 4 * fwd, 0), feet=None, sway=0.004 * roll,
                       tail_pitch=2.0 * math.sin(4 * math.pi * x))
        p["Body"] = p["Body"] @ ry(2.5 * roll) @ rz(3.0 * math.cos(2 * math.pi * x))
        for s, (dy, dz, fp) in feet.items():
            plant(p, s, dy, dz, fp, heads, parents)
        return p

    def peck(f, n=24):
        x = f / n
        k = keyed(x, [(0, 0), (0.36, 1.0), (0.46, 0.90), (0.56, 1.0), (1.0, 0)])
        p = pose_stand(heads, parents, pitch=24 - 37 * k, drop=0.004 + 0.016 * k, shift=-0.012 * k,
                       neck=(-6 - 48 * k, -6 - 34 * k, 0), tail_pitch=5 * k)
        # Beak aims at the crumb, not the horizon.
        p["Head"] = rx(-(24 + 8 - 6 - 6) - 4 + 24 * k)
        return p

    return {
        "pigeon_glide": (120, glide), "pigeon_dive": (60, dive), "pigeon_flap": (11, flap),
        "pigeon_stand": (300, stand), "pigeon_waddle": (24, waddle), "pigeon_peck": (24, peck),
    }


def bake_clips(rig):
    heads = {b.name: b.head_local.copy() for b in rig.data.bones}
    parents = {b.name: (b.parent.name if b.parent else None) for b in rig.data.bones}
    rest = {b.name: b.matrix_local.copy() for b in rig.data.bones}
    rig.animation_data_create()
    made = {}
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    for name, (frames, fn) in clips(heads, parents).items():
        act = bpy.data.actions.new(name)
        rig.animation_data.action = act
        prev = {}
        step = 1 if frames <= 60 else 2
        for f in list(range(0, frames, step)) + [frames]:
            pose = fn(f)
            pose["Root"] = tr(0, SEAT, 0)
            for pb in rig.pose.bones:
                b = rest[pb.name]
                basis = b.inverted() @ pivoted(pb.name, pose.get(pb.name, Matrix()), heads) @ b
                loc, q, _ = basis.decompose()
                if pb.name in prev and prev[pb.name].dot(q) < 0:
                    q = -q
                prev[pb.name] = q.copy()
                pb.location, pb.rotation_quaternion = loc, q
                pb.keyframe_insert("location", frame=f)
                pb.keyframe_insert("rotation_quaternion", frame=f)
        act.frame_start, act.frame_end, act.use_frame_range = 0, frames, True
        track = rig.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 0, act)
        strip.name = name
        track.mute = True
        made[name] = act
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.location, pb.rotation_quaternion = (0, 0, 0), (1, 0, 0, 0)
    return made


# --- output ------------------------------------------------------------------------

def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    m = Mesh()
    grid = add_body(m)
    add_wings(m)
    add_tail(m)
    add_head_bits(m)
    add_legs(m)
    ob = m.build("Pigeon")
    mat = bpy.data.materials.new("PigeonPlumage")
    mat.use_nodes = True
    mat.use_backface_culling = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = paint_atlas(grid)
    tex.extension = "EXTEND"  # the spine sits on the atlas edge: no wrap-around bleed
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.88
    bsdf.inputs["Metallic"].default_value = 0.0
    ob.data.materials.append(mat)
    rig = build_rig()
    ob.parent = rig
    ob.modifiers.new("Rig", "ARMATURE").object = rig
    acts = bake_clips(rig)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("PIGEON tris=%d verts=%d bones=%d clips=%s" % (tris, len(ob.data.vertices), len(rig.data.bones), list(acts)))
    return ob, rig, acts


def skinned_box(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    me = ob.evaluated_get(dg).to_mesh()
    p = np.array([v.co for v in me.vertices])
    return p.min(0), p.max(0)


def report(ob, rig, acts):
    # pigeon_visual.gd leans (peck_body_pitch) and squats the grounded bird on top of the clip.
    show(rig, acts["pigeon_peck"], 9)
    me = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    p = np.array([v.co for v in me.vertices])
    front = p[p[:, 1] > 0.08]
    lean, bill = -0.22, front[front[:, 2].argmin()]
    print("PIGEON peck: bill tip z %.3f, as played %.3f"
          % (bill[2], 0.82 * (bill[1] * math.sin(lean) + bill[2] * math.cos(lean))))
    for name, f in (("pigeon_stand", 150), ("pigeon_glide", 0), ("pigeon_dive", 0), ("pigeon_peck", 9), ("pigeon_waddle", 6)):
        show(rig, acts[name], f)
        lo, hi = skinned_box(ob)
        print("PIGEON %-14s span %.3f length %.3f height %.3f | low z %.4f | y %.3f..%.3f"
              % (name, *(hi - lo)[[0, 1, 2]], lo[2], lo[1], hi[1]))
    rig.animation_data.action = None


def show(rig, act, frame):
    rig.animation_data.action = act
    if act.slots:
        rig.animation_data.action_slot = act.slots[0]
    bpy.context.scene.frame_set(frame)
    bpy.context.view_layer.update()


def export(path):
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.abspath(path), export_format="GLB", export_yup=True, export_apply=False,
        export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True,
        export_optimize_animation_size=False, export_skins=True, export_image_format="JPEG", export_image_quality=90,
        export_all_influences=False, export_influence_nb=4, export_tangents=False,
        export_rest_position_armature=True)
    print("PIGEON wrote %s (%d bytes)" % (path, os.path.getsize(path)))


VIEWS = {  # azimuth from behind (deg, + = bird's right), elevation, aim z, framing (m)
    "chase": (0, 14, 0.15, 0.62), "side": (90, 4, 0.16, 0.46), "front34": (145, 12, 0.16, 0.46),
    "rear34": (38, 24, 0.15, 0.50), "top": (0, 88, 0.15, 0.78), "front": (180, 4, 0.16, 0.44),
    "below": (150, -28, 0.16, 0.74), "head": (125, 6, 0.27, 0.17), "wide34": (140, 25, 0.16, 0.76),
}
SHOTS = [("pigeon_stand", 0, v) for v in ("side", "front34", "rear34", "chase", "front", "top")] + \
        [("pigeon_stand", 0, "head"), ("pigeon_glide", 0, "chase"), ("pigeon_glide", 0, "top"),
         ("pigeon_glide", 0, "wide34"), ("pigeon_glide", 0, "below"), ("pigeon_glide", 0, "side")] + \
        [("pigeon_flap", f, "chase") for f in (2, 4, 6, 8)] + \
        [("pigeon_dive", 0, "chase"), ("pigeon_dive", 0, "top"), ("pigeon_dive", 0, "side"), ("pigeon_stand", 75, "front34")] + \
        [("pigeon_waddle", f, "side") for f in (0, 6, 12, 18)] + \
        [("pigeon_peck", f, "side") for f in (4, 9, 16)] + [("pigeon_peck", 9, "front34")]


def preview(rig, acts, folder, only=None):
    os.makedirs(folder, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = 480
    sc.view_settings.view_transform = "Standard"
    world_ = bpy.data.worlds.new("sky")
    world_.use_nodes = True
    world_.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.62, 0.72, 1)
    world_.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    sc.world = world_
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.0
    sun.data.angle = 0.02
    sun.rotation_euler = (math.radians(42), 0, math.radians(-35))
    sc.collection.objects.link(sun)
    me = bpy.data.meshes.new("ground")
    me.from_pydata([(-3, -3, 0), (3, -3, 0), (3, 3, 0), (-3, 3, 0)], [], [(0, 1, 2, 3)])
    ground = bpy.data.objects.new("ground", me)
    gm = bpy.data.materials.new("ground")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.24, 0.36, 0.14, 1)
    gm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
    me.materials.append(gm)
    sc.collection.objects.link(ground)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens_unit = "FOV"
    cam.data.angle = math.radians(24)
    sc.collection.objects.link(cam)
    sc.camera = cam
    for clip, f, view in SHOTS:
        if only and not any(o in "%s_%02d_%s" % (clip, f, view) for o in only):
            continue
        az, el, aim, size = VIEWS[view]
        show(rig, acts[clip], f)
        target = Vector((0, 0.0, aim))
        if view == "head":
            target = rig.matrix_world @ rig.pose.bones["Head"].matrix @ Vector((0, 0.02, 0.01))
        d = size / (2 * math.tan(math.radians(12)))
        a, e = math.radians(az), math.radians(el)
        off = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * d
        cam.location = target + off
        cam.rotation_euler = (-off).to_track_quat("-Z", "Y").to_euler()
        ground.hide_render = el < 0 or clip in ("pigeon_glide", "pigeon_flap", "pigeon_dive")
        sc.render.filepath = os.path.join(folder, "%s_%02d_%s.png" % (clip, f, view))
        bpy.ops.render.render(write_still=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opt = {argv[i]: argv[i + 1] for i in range(0, len(argv) - 1, 2)}
    ob, rig, acts = build()
    report(ob, rig, acts)
    if "--blend" in opt:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(opt["--blend"]))
    if "--out" in opt:
        export(opt["--out"])
    if "--preview" in opt:
        preview(rig, acts, os.path.abspath(opt["--preview"]), opt.get("--only", "").split(",") if opt.get("--only") else None)


if __name__ == "__main__":
    main()
