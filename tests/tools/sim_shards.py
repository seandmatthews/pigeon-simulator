"""Gate 1b in parallel, on the working tree: the whole sim harness in a few minutes.

    python tests/tools/sim_shards.py [--shards 8] [--no-sync] [--only takeoff,stall]

The scenarios run in their usual order, cut into slices of about equal time, one
Godot per slice in this checkout's lane on the box, each with its own user://.
This is for iterating. It covers the same checks as Gate 1b, but the verdict on a
ticket is still `box.py gate`. Don't run it beside a gate: it loads every core.

A failure is a failure, with one exception: the checks in WALL_CLOCK measure real
time, which a loaded box stretches. Those are run again by themselves at the end,
and that second run is the one that counts.

Exit codes: 0 all green, 1 something failed, 2 no verdict (a slice did not finish).
Logs and measured times land in .captures/sim_shards/.
"""
import argparse
import json
import re
import subprocess
import sys
import threading
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import box  # noqa: E402

SIM = box.ROOT / "tests" / "sim_test.gd"
OUT = box.ROOT / ".captures" / "sim_shards"
SLICE_LIMIT_S = 400

# Checks that compare real time with a budget (`..._MS` in sim_test.gd).
WALL_CLOCK = {
    "density_cpu_budget",
    "parking_boot_speedup",
    "survival_boot_speedup",
    "traffic_placement_budget",
    # (T-310) The pavement's boot budget (`PAVING_BUDGET_MS`): the same law.
    "commercial_lots_paved",
    # (T-310) No budget, but its pace leg is a frame-stepped shot at ONE parked
    # car: beside seven other Godots a hitching physics step can land a drop
    # on a second car too, and the window books 12, not 6. Alone, and in the
    # one-process gate, it is the deterministic check it always was.
    "ames_economy_pins",
}

# Seconds, for a first run with no measured times yet; the rest count as 1.
HEAVY = {
    "survival_boot_speedup": 95, "ames_traffic_routes": 94, "stepped_boot_pins": 33,
    "ames_traffic_calm": 25, "ames_filler_variants": 24, "ames_bake_determinism": 23,
    "updraft_lifecycle": 21, "ames_economy_pins": 17, "updraft_crossing": 16,
    "mobile_perf_tier": 13, "streamed_world_matches": 13, "streamed_chunks_unload": 15, "parking_boot_speedup": 11,
    "edge_cue_engages_before_seam": 10, "ames_tree_collision": 10, "updraft_lift": 10,
}

SCRIPT_OR_ENGINE_ERROR = re.compile(r"^(SCRIPT |USER )?ERROR: ")


def scenario_names(source: str) -> list:
    """The registered scenarios, in run order, without their prefix."""
    return list(dict.fromkeys(re.findall(r"_run_scenario\(_scenario_(\w+)\)", source)))


def cut(names: list, seconds: dict, shards: int) -> list:
    """Consecutive slices of about equal time. Order is kept because a scenario
    may lean on the state the one before it left."""
    weights = [seconds.get(n, HEAVY.get(n, 1.0)) + 0.05 for n in names]
    total, done = sum(weights), 0.0
    slices = [[] for _ in range(shards)]
    for name, weight in zip(names, weights):
        slices[min(shards - 1, int((done + weight / 2) / total * shards))].append(name)
        done += weight
    return [s for s in slices if s]


def owner(check: str, names: list, source: str):
    """The scenario that reports `check`; the two names may differ."""
    if check in names:
        return check
    at = source.find('"%s"' % check)
    before = re.findall(r"^func _scenario_(\w+)", source[:at], re.M) if at > 0 else []
    return before[-1] if before and before[-1] in names else None


class Reading:
    """What one harness log says, line by line."""

    def __init__(self):
        self.failed, self.errors, self.passed = {}, [], 0
        self.finished = False
        self.expected = []

    def feed(self, line: str):
        """Returns the check this line reports, if it reports one."""
        if line.startswith("SIM EXPECTS ERROR: "):
            self.expected.append(line[len("SIM EXPECTS ERROR: "):].strip())
        elif line.startswith("SIM EXPECTS END"):
            self.expected = []
        elif line.startswith("SIM SUMMARY"):
            self.finished = True
        elif SCRIPT_OR_ENGINE_ERROR.match(line):
            if "still in use at exit" not in line and not any(e in line for e in self.expected):
                self.errors.append(line.strip())
        m = re.match(r"SIM (PASS|FAIL) (\w+)(.*)", line)
        if not m:
            return None
        if m[1] == "PASS":
            self.passed += 1
        else:
            self.failed[m[2]] = m[3].strip(": \n")
        return m[2]


def run_slice(tag: str, scenarios: list, seconds: dict) -> Reading:
    reading = Reading()
    env = {"XDG_DATA_HOME": ".godot/sim_shards/%s" % tag,
           "SIM_ONLY": ",".join("_scenario_" + s for s in scenarios)}
    # An absolute data home: Godot ignores a relative one.
    command = ["bash", "-c", 'export XDG_DATA_HOME="$PWD/$XDG_DATA_HOME"; exec "$@"', "sim",
               "nice", "-n", "10", "timeout", str(SLICE_LIMIT_S), box.BOX_GODOT,
               "--headless", "--fixed-fps", "60", "--path", ".", "res://tests/sim_test.tscn"]
    argv = box.ssh_base() + [box.remote_shell(command, env=env)]
    with subprocess.Popen(argv, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                          encoding="utf-8", errors="replace") as proc, \
            open(OUT / ("%s.log" % tag), "w", encoding="utf-8") as log:
        start = last = time.time()
        for line in proc.stdout:
            now = time.time()
            log.write("%7.1f %s" % (now - start, line))
            check = reading.feed(line)
            if check:
                seconds[check] = round(now - last, 2)
                last = now
            if "Parse Error" in line:
                proc.kill()  # nothing in this slice can run
                break
    return reading


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shards", type=int, default=8)
    parser.add_argument("--only", default="", help="scenario name pieces, comma separated")
    parser.add_argument("--no-sync", action="store_true")
    parser.add_argument("--selftest", action="store_true", help="pin the pure parts (no box)")
    args = parser.parse_args()
    if args.selftest:
        return selftest()
    source = SIM.read_text(encoding="utf-8")
    names = scenario_names(source)
    if args.only:
        pieces = [p for p in args.only.split(",") if p]
        names = [n for n in names if any(p in n for p in pieces)]
        if not names:
            sys.exit("sim_shards: no scenario name holds %r" % args.only)
    if not args.no_sync:
        box.sync()
    OUT.mkdir(parents=True, exist_ok=True)
    times_path = OUT / "seconds.json"
    seconds = json.loads(times_path.read_text()) if times_path.is_file() else {}
    slices = cut(names, seconds, max(1, min(args.shards, len(names))))
    readings = [None] * len(slices)

    def work(i):
        readings[i] = run_slice(str(i), slices[i], seconds)

    start = time.time()
    threads = [threading.Thread(target=work, args=(i,)) for i in range(len(slices))]
    [t.start() for t in threads]
    [t.join() for t in threads]

    failed = {k: v for r in readings for k, v in r.failed.items()}
    slow = sorted(set(failed) & WALL_CLOCK)
    if slow:
        again = run_slice("alone", [owner(c, names, source) or c for c in slow], seconds)
        readings.append(again)
        for check in slow:
            if again.finished and check not in again.failed:
                print("SHARDS %s was over its time budget beside the others and passed alone" % check)
                del failed[check]
    times_path.write_text(json.dumps(seconds, indent=0, sort_keys=True))

    errors = sorted({e for r in readings for e in r.errors})
    unfinished = [i for i, r in enumerate(readings) if not r.finished]
    for check, detail in sorted(failed.items()):
        print("SIM FAIL %s: %s" % (check, detail[:900]))
    for line in errors:
        print("ENGINE ERROR %s" % line[:300])
    if unfinished:
        print("SHARDS did not finish: %s (logs in %s)" % (unfinished, OUT))
    verdict = 1 if failed or errors else 2 if unfinished else 0
    print("SHARDS %s: %d scenarios, %d checks passed, %d failed, %d engine errors, %.0f s%s" % (
        ("PASS", "FAIL", "NO VERDICT")[verdict], len(names), sum(r.passed for r in readings), len(failed),
        len(errors), time.time() - start, " (filtered)" if args.only else ""))
    return verdict


def selftest() -> int:
    checks = []

    def ok(name, cond):
        checks.append(bool(cond))
        print("  [%s] %s" % ("PASS" if cond else "FAIL", name))

    names = scenario_names(SIM.read_text(encoding="utf-8"))
    slices = cut(names, {}, 8)
    ok("cut: every scenario once, in order", [n for s in slices for n in s] == names)
    ok("cut: fewer scenarios than shards leaves no empty slice", cut(["a", "b"], {}, 8) == [["a"], ["b"]])
    source = SIM.read_text(encoding="utf-8")
    ok("WALL_CLOCK: every name has a scenario", all(owner(c, names, source) for c in WALL_CLOCK))
    r = Reading()
    for line in ("SIM EXPECTS ERROR: sha mismatch\n", "ERROR: a sha mismatch here\n", "SIM PASS x\n",
                 "SIM EXPECTS END\n", "ERROR: 3 resources still in use at exit\n"):
        r.feed(line)
    ok("Reading: an announced error is accepted", not r.errors and r.passed == 1)
    r.feed("ERROR: a sha mismatch here\n")
    r.feed("SCRIPT ERROR: boom\n")
    r.feed("SIM FAIL y: too low\n")
    ok("Reading: the same error after the scenario ended is not", len(r.errors) == 2)
    ok("Reading: a failure and a missing summary", r.failed == {"y": "too low"} and not r.finished)
    print("SIM SHARDS SELFTEST " + ("PASS" if all(checks) else "FAIL"))
    return 0 if all(checks) else 1


if __name__ == "__main__":
    sys.exit(main())
