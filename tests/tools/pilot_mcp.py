"""Fly the pigeon from an agent, one turn at a time: an MCP server over pilot.py.

The world stands still between calls. Each call presses what it is told, lets a
chosen amount of game time pass, freezes again, and answers with readings and a
picture. The game runs on the basement box (AGENTS.md, hard rule 1), silent.

  python tests/tools/pilot_mcp.py             the server (stdio; an MCP client starts it)
  python tests/tools/pilot_mcp.py --selftest  checks the maths, no box needed

It flies the checkout it is started in, or its own when started elsewhere; pigeon_start
says which. Sessions it started are stopped when
the client goes away. Standard library only.
"""
import json
import math
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path.cwd()
if not (ROOT / "tests/tools/pilot.py").is_file():
    ROOT = Path(__file__).resolve().parents[2]
TOOLS = ROOT / "tests/tools"
HOLDS = ["flap", "poop", "pitch_up", "pitch_down", "turn_left", "turn_right", "boost"]
MAX_SECONDS = 20.0
READY_WAIT_S = 40  # Under the 60 s after which many clients give up on a call.
NOISE = {"pilot_pause", "pilot_step", "pilot_step_done", "pilot_press", "pilot_press_deferred"}

SESSION = {"type": "string", "description": "Session name; default 'mcp'. Use your own to fly beside others."}
PICTURE = {"type": "boolean", "description": "Include a picture (default true)."}
TOOLS_LIST = [
    {"name": "pigeon_start",
     "description": "Boot the game on the basement box with the current code and freeze it at the start of a run. "
                    "Takes about half a minute. Always finish with pigeon_stop.",
     "inputSchema": {"type": "object", "properties": {"session": SESSION}}},
    {"name": "pigeon_fly",
     "description": "Hold controls, let `seconds` of game time pass, freeze, and report. Holds start together on the "
                    "first tick; each lasts its own time, at most `seconds`. Tap flap for about 0.1 s; a paced beat "
                    "is one tap every 0.4 s, so one tap per short call. pitch_up climbs, hands off slowly dives. "
                    "An empty hold just lets time pass or, with a short time, looks around.",
     "inputSchema": {"type": "object", "properties": {
         "session": SESSION, "picture": PICTURE,
         "seconds": {"type": "number", "description": "Game time to advance, 0.02 to %g (default 0.5)." % MAX_SECONDS},
         "hold": {"type": "object", "description": "Control name to seconds held, e.g. {\"turn_left\": 0.4, \"flap\": 0.1}.",
                  "properties": {k: {"type": "number"} for k in HOLDS}, "additionalProperties": False}}}},
    {"name": "pigeon_place",
     "description": "Put the pigeon somewhere, at rest in the air and facing a way. Give x, z and height, or a landmark "
                    "view name such as 'campanile_south' to look at that building.",
     "inputSchema": {"type": "object", "properties": {
         "session": SESSION, "picture": PICTURE,
         "x": {"type": "number", "description": "Metres east."}, "z": {"type": "number", "description": "Metres south."},
         "height": {"type": "number", "description": "Metres up (default 30)."},
         "heading": {"type": "number", "description": "Compass degrees to face: 0 north, 90 east (default 0)."},
         "view": {"type": "string", "description": "A view name, or the start of one, from landmark_shots.json."}}}},
    {"name": "pigeon_stage",
     "description": "Set a scene: put an updraft at x, z; park a car near the bird; freeze or free traffic; "
                    "stop, resume or refill hunger. Do as many as given.",
     "inputSchema": {"type": "object", "properties": {
         "session": SESSION, "picture": PICTURE,
         "updraft": {"type": "array", "items": {"type": "number"}, "minItems": 2, "maxItems": 2,
                     "description": "[x, z] of the column's middle."},
         "spawn_car": {"type": "boolean"}, "freeze_traffic": {"type": "boolean"},
         "hunger": {"type": "string", "enum": ["lock", "unlock", "refill"]}}}},
    {"name": "pigeon_stop", "description": "End the session. A session left running blocks the box's rendered gate.",
     "inputSchema": {"type": "object", "properties": {"session": SESSION}}},
]

started = set()


class Refused(Exception):
    """A plain-words answer for the agent instead of a result."""


def pilot(*args, timeout=90) -> str:
    done = subprocess.run([sys.executable, str(TOOLS / "pilot.py"), *args], cwd=ROOT, stdin=subprocess.DEVNULL,
                          capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=timeout)
    if done.returncode:
        raise Refused((done.stderr.strip() or done.stdout.strip() or "pilot.py failed")[-800:])
    return done.stdout


def compass(yaw: float) -> float:
    """Engine yaw (0 north, positive left) to compass degrees."""
    return round(-math.degrees(yaw)) % 360


def toward(player: dict, target: list) -> dict:
    """How far a point is, and how far right (+) or left (-) of the nose."""
    dx, dy, dz = (target[i] - player["p"][i] for i in range(3))
    off = (math.degrees(math.atan2(dx, -dz)) - compass(player["yaw"]) + 180) % 360 - 180
    return {"at": target, "metres": round(math.hypot(dx, dz), 1), "below": round(-dy, 1), "degrees_right": round(off)}


def nearest(player: dict, points: list, n: int = 3) -> list:
    return sorted((toward(player, p) for p in points), key=lambda t: t["metres"])[:n]


def report(answer: dict) -> dict:
    s = answer["state"]
    out = {"scene": s.get("scene")}
    p = s.get("player")
    if p:
        v = p["vel"]
        out["pigeon"] = {
            "x": p["p"][0], "height": p["p"][1], "z": p["p"][2], "heading": compass(p["yaw"]),
            "nose_up_degrees": round(math.degrees(p["pitch"])), "airspeed": p["fwd"], "climb": v[1],
            "ground_speed": round(math.hypot(v[0], v[2]), 1), "on_ground": p["grounded"], "stalled": p["stalled"],
            "updraft": s.get("updraft"), "riding_updraft": s.get("riding")}
        for kind in ("cars", "tourists", "crumbs"):
            out["nearest_" + kind] = nearest(p, s.get(kind, []))
    for key in ("hunger", "score", "favor"):
        out[key] = s.get(key)
    out["events"] = [e for e in answer["events"] if e.get("ev") not in NOISE][-15:]
    if "picture_error" in answer:
        out["picture_error"] = answer["picture_error"]
    return out


def act(session: str, commands: list, ticks: int, picture: bool) -> list:
    args = ["act", "--session", session, "--step", str(ticks)] + (["--picture"] if picture else [])
    printed = pilot(*args, *[json.dumps(c) for c in commands], timeout=ticks / 60 * 3 + 60)
    answer = json.loads(printed.strip().splitlines()[-1])
    content = [{"type": "text", "text": json.dumps(report(answer))}]
    if "picture" in answer:
        content.append({"type": "image", "mimeType": "image/jpeg", "data": answer["picture"]})
    return content


def find_view(name: str) -> dict:
    views = json.loads((TOOLS / "landmark_shots.json").read_text(encoding="utf-8"))
    hits = [v for v in views if v["id"] == name] or [v for v in views if v["id"].startswith(name)]
    if not hits:
        raise Refused("No view starts with '%s'. Views: %s" % (name, ", ".join(v["id"] for v in views)))
    return hits[0]


def place(a: dict) -> dict:
    """The teleport for x/z/height/heading, or for a landmark view."""
    if a.get("view"):
        v = find_view(a["view"])
        bearing = math.radians(v["from"])
        return {"dev": "teleport", "x": round(v["at"][0] + math.sin(bearing) * v["dist"], 2), "y": v["eye"],
                "z": round(v["at"][2] - math.cos(bearing) * v["dist"], 2), "yaw_deg": -(v["from"] + 180) % 360}
    if "x" not in a or "z" not in a:
        raise Refused("Give x and z, or a view name.")
    return {"dev": "teleport", "x": a["x"], "y": a.get("height", 30), "z": a["z"], "yaw_deg": -a.get("heading", 0) % 360}


def start(session: str) -> list:
    pilot("start", "--session", session, "--images", "off", timeout=180)
    started.add(session)
    pilot("send", "--session", session, '{"key":"Space","frames":2}')
    deadline = time.time() + READY_WAIT_S
    while time.time() < deadline:
        state = json.loads(pilot("state", "--session", session).strip().splitlines()[-1])
        if state.get("scene") == "Main" and state.get("cars"):
            return [{"type": "text", "text": "Flying the code in %s" % ROOT}] + act(session, [], 1, True)
        time.sleep(1)
    raise Refused("The town is still loading. Call pigeon_fly with a short time to look again.")


def stage(a: dict) -> list:
    commands = []
    if a.get("updraft"):
        commands.append({"dev": "call", "node": "Main/City/Updrafts", "method": "stage",
                         "args": [0, float(a["updraft"][0]), float(a["updraft"][1])]})
    if a.get("spawn_car"):
        commands.append({"dev": "spawn_car"})
    if "freeze_traffic" in a:
        commands.append({"dev": "freeze_traffic", "on": bool(a["freeze_traffic"])})
    if a.get("hunger"):
        commands.append({"dev": "hunger_" + a["hunger"]})
    if not commands:
        raise Refused("Nothing to stage: give updraft, spawn_car, freeze_traffic or hunger.")
    return commands


def fly(a: dict) -> tuple:
    seconds = min(max(float(a.get("seconds", 0.5)), 0.02), MAX_SECONDS)
    ticks = max(1, round(seconds * 60))
    hold = a.get("hold") or {}
    unknown = set(hold) - set(HOLDS)
    if unknown:
        raise Refused("Unknown control %s. Controls: %s" % (", ".join(sorted(unknown)), ", ".join(HOLDS)))
    return [{"action": k, "frames": min(ticks, max(1, round(float(s) * 60)))} for k, s in hold.items() if s > 0], ticks


def call(name: str, a: dict) -> list:
    session, picture = a.get("session") or "mcp", a.get("picture", True)
    if name == "pigeon_start":
        return start(session)
    if name == "pigeon_fly":
        commands, ticks = fly(a)
        return act(session, commands, ticks, picture)
    if name == "pigeon_place":
        return act(session, [place(a)], 1, picture)
    if name == "pigeon_stage":
        return act(session, stage(a), 1, picture)
    if name == "pigeon_stop":
        started.discard(session)
        return [{"type": "text", "text": pilot("stop", "--session", session).strip()}]
    raise Refused("No tool called " + name)


def answer(message: dict):
    method, params = message.get("method"), message.get("params") or {}
    if method == "initialize":
        return {"protocolVersion": params.get("protocolVersion", "2025-06-18"), "capabilities": {"tools": {}},
                "serverInfo": {"name": "pigeon-pilot", "version": "1"},
                "instructions": "Fly the pigeon turn by turn. The world is frozen between calls. Start, then place or "
                                "stage, then fly in short steps while watching the readings, then stop."}
    if method == "tools/list":
        return {"tools": TOOLS_LIST}
    if method == "tools/call":
        try:
            return {"content": call(params.get("name", ""), params.get("arguments") or {})}
        except Refused as no:
            return {"content": [{"type": "text", "text": str(no)}], "isError": True}
        except (subprocess.TimeoutExpired, ValueError, KeyError, IndexError, OSError) as err:
            return {"content": [{"type": "text", "text": "%s: %s" % (type(err).__name__, err)}], "isError": True}
    if method == "ping":
        return {}
    return None


def serve() -> None:
    out = os.fdopen(os.dup(1), "w", encoding="utf-8", newline="\n")
    try:
        for raw in sys.stdin.buffer:
            if not raw.strip():
                continue
            message = json.loads(raw)
            if "id" not in message or "method" not in message:
                continue  # A notification, or a reply to nothing we asked.
            result = answer(message)
            reply = {"jsonrpc": "2.0", "id": message["id"]}
            if result is None:
                reply["error"] = {"code": -32601, "message": "Method not found"}
            else:
                reply["result"] = result
            out.write(json.dumps(reply) + "\n")
            out.flush()
    finally:
        for session in sorted(started):
            try:
                pilot("stop", "--session", session, timeout=30)
            except (Refused, subprocess.TimeoutExpired, OSError):
                pass


def selftest() -> None:
    facing_east = {"p": [0, 10, 0], "yaw": -math.pi / 2}
    assert compass(facing_east["yaw"]) == 90
    assert toward(facing_east, [0, 0, 10]) == {"at": [0, 0, 10], "metres": 10.0, "below": 10, "degrees_right": 90}
    assert toward(facing_east, [0, 0, -10])["degrees_right"] == -90
    south = place({"view": "campanile_south"})
    bird = {"p": [south["x"], south["y"], south["z"]], "yaw": math.radians(south["yaw_deg"])}
    ahead = toward(bird, find_view("campanile_south")["at"])
    assert abs(ahead["degrees_right"]) <= 1 and ahead["metres"] == 75, ahead
    assert fly({"seconds": 0.5, "hold": {"flap": 0.1, "turn_left": 9}}) == (
        [{"action": "flap", "frames": 6}, {"action": "turn_left", "frames": 30}], 30)
    for bad in ({"hold": {"fly": 1}},):
        try:
            fly(bad)
        except Refused:
            continue
        raise AssertionError(bad)
    print("PILOT MCP SELFTEST PASS")


if __name__ == "__main__":
    selftest() if "--selftest" in sys.argv else serve()
