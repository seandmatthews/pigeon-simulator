"""Summarise tests/tools/flight_probe.gd's per-tick JSONL (T-255 evidence).

Prints, per leg: the body's motion ranges, the on-screen bob, the wing
elevation range and its fastest per-tick swing, and the pose flips; then the
four reads the tickets cite — impulses versus visible beats at each flap
cadence, the clean beat tick by tick, the turn-release and tap profiles, and
the stall. Elevation = the wing bone's span axis (the bone axis that swings
most in Y over the clean 0.6 s beat), + = wings up, mirrored pair averaged.

Usage: python -I tests/tools/flight_probe_analyse.py <flight.jsonl>
"""
import json
import math
import sys
from collections import defaultdict

POSE = {0: "GLIDE", 1: "DIVE", 2: "WADDLE", 3: "STAND"}
LEG_ORDER = ["launch", "pace60", "pace35", "pace20", "mash12", "glide", "turn", "turn_right",
             "taps", "stall", "floor"]
CADENCE = {"pace60": 0.60, "pace35": 0.35, "pace20": 0.20, "mash12": 0.117}
KICK_MS = 2.0  # a flap impulse shows as a vertical-speed step of at least this (m/s, one tick)


def reversals(vals, dead):
    """Direction reversals of a series, ignoring drift under `dead`."""
    n, last_dir, anchor = 0, 0, vals[0]
    for v in vals[1:]:
        d = v - anchor
        if abs(d) < dead:
            continue
        direction = 1 if d > 0 else -1
        if last_dir and direction != last_dir:
            n += 1
        last_dir, anchor = direction, v
    return n


def main():
    rows = [json.loads(line) for line in open(sys.argv[1], encoding="utf-8")]
    if not rows:
        sys.exit("no telemetry lines")
    legs = defaultdict(list)
    for r in rows:
        legs[r["leg"]].append(r)

    def elev(r, bone, axis):
        v = r["%s_a%d" % (bone, axis)]
        return math.degrees(math.atan2(v[1], math.hypot(v[0], v[2])))

    axis = {}
    for bone in ("WingL", "WingR"):
        rng = [max(r["%s_a%d" % (bone, a)][1] for r in legs["pace60"])
               - min(r["%s_a%d" % (bone, a)][1] for r in legs["pace60"]) for a in range(3)]
        axis[bone] = rng.index(max(rng))
    has_wings = all(k in rows[0] for k in ("WingL_a0", "WingR_a0"))
    for r in rows:
        r["w"] = (elev(r, "WingL", axis["WingL"]) + elev(r, "WingR", axis["WingR"])) / 2.0 \
            if has_wings else 0.0

    print("ticks=%d  span axis (bone basis column swinging most in Y): %s" % (len(rows), axis))
    print()
    print("%-11s %5s %-11s %-19s %-15s %-19s %-13s %-15s %s" % (
        "leg", "ticks", "speed", "pitch min/max", "roll min/max", "screenY% min/max",
        "wing elev", "max swing/tick", "poses"))
    for leg in LEG_ORDER:
        rs = legs.get(leg)
        if not rs:
            continue
        # the launch leg opens with the camera still converging: screen reads start 60 ticks in
        sy = [100 * r["ndcy"] for r in rs[60:] if leg != "floor"] or [0.0, 0.0]
        w = [r["w"] for r in rs]
        swing = max((abs(b - a) for a, b in zip(w, w[1:])), default=0.0)
        pit = [r["pitch"] for r in rs]
        ro = [r["roll"] for r in rs]
        poses = defaultdict(int)
        for r in rs:
            poses[POSE.get(r["pose"], "?")] += 1
        flips = sum(1 for a, b in zip(rs, rs[1:]) if a["pose"] != b["pose"])
        print("%-11s %5d %5.1f-%-5.1f %+6.1f %+6.1f  %5.1f | %+6.1f %+6.1f  %5.1f | %+6.1f %+6.1f  %5.1f | %+6.1f..%+6.1f %5.1f | %5.1f | %s%s" % (
            leg, len(rs), min(r["spd"] for r in rs), max(r["spd"] for r in rs),
            min(pit), max(pit), max(pit) - min(pit), min(ro), max(ro), max(ro) - min(ro),
            min(sy), max(sy), max(sy) - min(sy), min(w), max(w), max(w) - min(w), swing,
            " ".join("%s=%d" % kv for kv in sorted(poses.items())),
            "  FLIPS=%d" % flips if flips else ""))

    print()
    print("== oscillation check: direction reversals beyond a dead band ==")
    for leg in ("glide", "turn", "turn_right", "taps"):
        rs = legs[leg]
        print("  %-11s pitch(>0.5deg)=%d  roll(>1deg)=%d  screenY(>0.3%%)=%d  screenX(>0.3%%)=%d  over %.1f s" % (
            leg, reversals([r["pitch"] for r in rs], 0.5), reversals([r["roll"] for r in rs], 1.0),
            reversals([100 * r["ndcy"] for r in rs], 0.3), reversals([100 * r["ndcx"] for r in rs], 0.3),
            len(rs) / 60.0))

    def is_kick(a, b):
        return b["vy"] - a["vy"] >= KICK_MS

    def is_beat_start(a, b):
        return b["anim"] == "pigeon_flap" and (a["anim"] != "pigeon_flap" or b["animpos"] < a["animpos"])

    print()
    print("== flap impulses versus visible beats at each cadence ==")
    for leg, gap in CADENCE.items():
        rs = legs[leg]
        kicks = sum(1 for a, b in zip(rs, rs[1:]) if is_kick(a, b))
        beats = sum(1 for a, b in zip(rs, rs[1:]) if is_beat_start(a, b))
        by = [r["b_Body"][1] for r in rs] if "b_Body" in rs[0] else [0.0]
        print("  %-7s a press every %.3f s: %2d impulses fired, %2d wing beats shown; body-bone Y travel %.3f m" % (
            leg, gap, kicks, beats, max(by) - min(by)))
        for k in range(1, len(rs)):
            a, b = rs[k - 1], rs[k]
            if is_beat_start(a, b):
                after = rs[min(k + 3, len(rs) - 1)]
                print("      beat at t=%.2fs: before=%-13s wings %+6.1f -> %+6.1f three ticks (50 ms) later (%+.1f)" % (
                    b["t"], a["anim"], a["w"], after["w"], after["w"] - a["w"]))

    print()
    print("== the clean beat (pace60), every 2 ticks: the 3rd beat and its hand-back to glide ==")
    rs = legs["pace60"]
    starts = [k for k in range(1, len(rs)) if is_beat_start(rs[k - 1], rs[k])]
    if len(starts) >= 3:
        seg = rs[starts[2] - 2:starts[2] + 42]
        print("   t(rel)  anim          animpos  wingElev  per-tick  bodyY   screenY%     vy")
        prev = None
        for r in seg[::2]:
            delta = ("%+6.1f" % ((r["w"] - prev) / 2.0)) if prev is not None else "     -"
            print("   %5.2f  %-13s %.3f  %+7.1f  %s  %6.3f  %+7.2f  %+6.2f" % (
                r["t"] - seg[0]["t"], r["anim"], r["animpos"], r["w"], delta,
                r["b_Body"][1], 100 * r["ndcy"], r["vy"]))
            prev = r["w"]

    print()
    print("== 'turn': left held 1.0 s, then hands-off (every 10 ticks) ==")
    rs = legs["turn"]
    print("     t    roll   heading  screenX%  screenY%")
    y0 = rs[0]["yaw"]
    for r in rs[::10] + [rs[-1]]:
        print("  %4.2f  %6.1f  %8.1f  %8.2f  %8.2f%s" % (
            r["t"] - rs[0]["t"], r["roll"], (r["yaw"] - y0 + 540.0) % 360.0 - 180.0,
            100 * r["ndcx"], 100 * r["ndcy"], "   <- released" if r["i"] == rs[60]["i"] else ""))

    print()
    print("== 'stall': W held 1.83 s from cruise, then hands-off (every 10 ticks) ==")
    rs = legs["stall"]
    print("     t    pitch    spd     vy  stalled  pose")
    for r in rs[::10] + [rs[-1]]:
        print("  %4.2f  %7.1f  %5.1f  %6.2f  %-7s  %s" % (
            r["t"] - rs[0]["t"], r["pitch"], r["spd"], r["vy"], r["stalled"], POSE.get(r["pose"], "?")))
    st = [r["stalled"] for r in rs]
    print("  stalled-flag toggles: %d over %.1f s" % (
        sum(1 for a, b in zip(st, st[1:]) if a != b), len(rs) / 60.0))


if __name__ == "__main__":
    main()
