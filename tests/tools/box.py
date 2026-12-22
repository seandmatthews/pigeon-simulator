"""Box door — every Godot run for THIS checkout happens on the basement box (T-261).

Owner rule 2026-12-18: no Godot window on the owner's desktop, hidden or
off-screen included. gate-box.sh (T-213) already runs the gates for PUSHED refs;
this is the door for the work in progress: it ships the working tree to a lane
on the box and runs Godot there. tests/tools/pilot.py imports it, so its verbs
run there too. On POSIX nothing here is used — pilot.py runs locally on the box
as it always has (T-211).

Usage (from the checkout root, in Git Bash):
  python tests/tools/box.py sync [--full] [--no-import]
  python tests/tools/box.py godot [--no-sync] -- <godot args…>
  python tests/tools/box.py run [--no-sync] -- <command…>
  python tests/tools/box.py pull <path-in-lane> [local-path]
  python tests/tools/box.py gate <ref> [--skip-gate2]
  python tests/tools/box.py selftest

The sync ships what git would STORE: a temporary index takes `git add -A` of
the working tree (uncommitted edits included, ignored files excluded, nothing
pushed, no ref touched) and `write-tree` names the result. Each blob is then
streamed out of `git cat-file --batch` into a tar for the box — the content a
Linux checkout would have, so CRLF working copies arrive LF. The lane remembers
its last tree on the box (`.box-tree`); a later sync ships only the changed
paths and deletes the gone ones. The lane is named after the checkout's
directory (t-261 for a worktree) and lives at ~/lanes/<lane>/ on the box;
PIGEON_BOX_LANE overrides.

The GPU lock: Gate 2 measures frame rate on the one display and its floor has
no margin, so gate-box.sh takes /tmp/pigeon-gpu.lock EXCLUSIVE for the autoplay
and this door takes it SHARED for every rendered run (sessions overlap each
other freely, never a Gate 2). Headless runs take nothing.

Exit codes: 0 ok · 1 cannot start (no ssh, no lane, bad usage — the message says
why) · the remote command's own code otherwise. Env: PIGEON_BOX_SSH (the whole
ssh command, shlex-split — another host, a port), PIGEON_BOX_LANE,
PIGEON_GPU_WAIT (seconds a rendered run waits for the lock, default 1800).

Git Bash trap: it rewrites a POSIX-looking argument (/tmp/x) into a Windows
path before Python sees it (MSYS path conversion). The door builds its own
remote paths, so `sync`, `godot` and `gate` are safe; a `/tmp/...` typed after
`run --` arrives damaged — the door refuses it; prefix the line with
MSYS_NO_PATHCONV=1 .
"""
import argparse
import os
import re
import shlex
import shutil
import subprocess
import sys
import tarfile
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BOX_HOST = "sean@192.168.1.247"
BOX_KEY = "~/.ssh/basement_box"
BOX_GODOT = "$HOME/bin/Godot_v4.7.2-stable_linux.x86_64"  # gate-box.sh's own default
BOX_DISPLAY = ":98"  # pigeon-xorg.service — hardware GL; Xvfb renders Ames at ~1 fps
GPU_LOCK = "/tmp/pigeon-gpu.lock"  # shared by gate-box.sh's exclusive Gate 2
TREE_SHA = re.compile(r"^[0-9a-f]{40}$")
SAFE_REF = re.compile(r"^[A-Za-z0-9._/+-]+$")
UNSAFE_LANE = re.compile(r"[^A-Za-z0-9._-]")
_MSYS_HELP = ("box: a Windows path reached the remote command — Git Bash rewrote a POSIX path "
              "(/tmp/…) before Python saw it. Prefix the whole line with MSYS_NO_PATHCONV=1 .")


# --- where things run --------------------------------------------------------

def ssh_base() -> list:
    """The ssh argv that reaches the box. PIGEON_BOX_SSH replaces it whole."""
    custom = os.environ.get("PIGEON_BOX_SSH")
    if custom:
        return shlex.split(custom, posix=True)
    key = os.environ.get("PIGEON_BOX_KEY", BOX_KEY)
    if key.startswith("~/"):
        key = str(Path.home() / key[2:])
    # Git's ssh first: whatever shell launched us, the key is read the same way.
    ssh = (shutil.which("ssh", path="C:/Program Files/Git/usr/bin")
           or shutil.which("ssh"))
    if not ssh:
        sys.exit("box: no ssh on PATH (run from Git Bash, or set PIGEON_BOX_SSH)")
    return [ssh, "-i", key, "-o", "BatchMode=yes", "-o", "ConnectTimeout=15",
            "-o", "StrictHostKeyChecking=accept-new", BOX_HOST]


def lane_name(root: Path = None) -> str:
    """The box-side lane this checkout ships to: PIGEON_BOX_LANE, else the
    checkout's directory name under gate-box.sh's own sanitize rule."""
    root = root or ROOT
    raw = os.environ.get("PIGEON_BOX_LANE") or root.name
    return UNSAFE_LANE.sub("_", raw) or "lane"


def is_rendered(godot_args: list) -> bool:
    """A Godot run shows pixels unless it says --headless."""
    return "--headless" not in godot_args


def remote_shell(command: list, *, rendered: bool = False, lock: bool = False,
                 env: dict = None, lane: str = None) -> str:
    """The ONE remote command shape, for ssh's remote shell: in the lane, the
    display woken and a rendered run locked SHARED on the GPU lock, then the
    command — whose exit code is the shell's. A token that starts with $HOME/
    is passed for the remote shell to expand; every other token is quoted."""
    out = ('cd "$HOME/lanes/%s" 2>/dev/null || { echo "box: no lane yet - run: python tests/tools/box.py sync"; exit 2; }; '
           % UNSAFE_LANE.sub("_", lane or lane_name()))
    if command[:1] == [BOX_GODOT]:
        out += '[ -x %s ] || { echo "box: the Godot binary is not at %s on the box"; exit 2; }; ' % (BOX_GODOT, BOX_GODOT)
    if rendered:
        # gate-box.sh's finding (T-215): a DPMS-sleeping panel presents at ~1 Hz.
        out += ("DISPLAY=%s xset dpms force on >/dev/null 2>&1; DISPLAY=%s xset -dpms >/dev/null 2>&1; "
                "export DISPLAY=%s; " % (BOX_DISPLAY, BOX_DISPLAY, BOX_DISPLAY))
    if env:
        out += "".join("%s=%s " % (k, shlex.quote(str(env[k]))) for k in sorted(env))
    if lock:
        out += "flock -s -w %s %s " % (os.environ.get("PIGEON_GPU_WAIT", "1800"), shlex.quote(GPU_LOCK))
    out += " ".join(a if a.startswith("$HOME/") else shlex.quote(a) for a in command)
    return out


def remote(command: list, *, rendered: bool = False, lock: bool = False,
           env: dict = None, stdin=None, quiet: bool = False, lane: str = None):
    """Run one command in the lane on the box. Output streams through unless
    `quiet`; the returncode is the remote exit code, ssh passing it through."""
    argv = ssh_base() + [remote_shell(command, rendered=rendered, lock=lock, env=env, lane=lane)]
    sys.stdout.flush()  # what this side said lands before the box's own output
    sys.stderr.flush()
    if quiet:
        return subprocess.run(argv, stdin=stdin, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return subprocess.run(argv, stdin=stdin)


def pull(path: str, out: Path, lane: str = None) -> int:
    """Copy one file OUT of the lane on the box into a local file."""
    src = '"$HOME/lanes/%s/%s"' % (lane or lane_name(), path)
    out.parent.mkdir(parents=True, exist_ok=True)
    with open(out, "wb") as fh:
        return subprocess.run(ssh_base() + ["cat %s" % src], stdout=fh,
                              stderr=subprocess.DEVNULL).returncode


# --- the sync ----------------------------------------------------------------

def working_tree(root: Path) -> str:
    """The tree SHA of the working tree as git would store it. A COPY of the
    index takes `git add -A`, so the real index, its stat cache and every ref
    stay untouched; the blobs it writes are ordinary loose objects."""
    git = ["git", "-C", str(root)]
    real = subprocess.run(git + ["rev-parse", "--git-path", "index"],
                          capture_output=True, text=True, check=True).stdout.strip()
    real_path = Path(real)
    if not real_path.is_absolute():
        real_path = root / real_path
    scratch = root / ".captures" / "box-sync"
    scratch.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix="index.", dir=str(scratch))
    os.close(fd)
    try:
        if real_path.is_file():
            shutil.copyfile(real_path, tmp)
        env = dict(os.environ, GIT_INDEX_FILE=tmp)
        subprocess.run(git + ["add", "-A", "--", "."], env=env, check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return subprocess.run(git + ["write-tree"], env=env, capture_output=True,
                              text=True, check=True).stdout.strip()
    finally:
        try:
            os.unlink(tmp)
        except OSError:
            pass


def plan_sync(old_tree: str, new_tree: str, diff: str) -> dict:
    """The PURE sync decision. `diff` is `git diff-tree -r --name-status
    --no-renames -z <old> <new>` (`M\\0path\\0A\\0path\\0…`), or "" when the
    old tree cannot be diffed (no lane yet, or its object was pruned here) —
    that is a full ship. Returns {"full": bool, "ship": [paths], "delete":
    [paths]}."""
    if not old_tree or not diff:
        return {"full": True, "ship": [], "delete": []}
    ship, delete = [], []
    fields = diff.split("\0")
    for i in range(0, len(fields) - 1, 2):
        status, path = fields[i], fields[i + 1]
        if not status:
            continue
        # Paths come off a git tree, so they are relative — refuse anything else.
        if path.startswith("/") or ".." in path.split("/"):
            raise ValueError("unsafe path from diff-tree: %r" % path)
        (delete if status == "D" else ship).append(path)
    return {"full": False, "ship": ship, "delete": delete}


def _remote_tree() -> str:
    r = subprocess.run(ssh_base() + ['cat "$HOME/lanes/%s/.box-tree" 2>/dev/null' % lane_name()],
                       capture_output=True)
    text = r.stdout.decode("ascii", "replace").strip()
    return text if TREE_SHA.match(text) else ""


def _stream_blobs(tree: str, paths: list, out) -> int:
    """Write the blobs of `tree` — every one, or only `paths` when given —
    into `out` as a tar stream, reading each blob through one long-lived
    `git cat-file --batch`. No command line carries the paths, so a diff of
    any size is one ssh round trip. Returns the number of entries written."""
    want = None if paths is None else set(paths)
    ls = subprocess.run(["git", "-C", str(ROOT), "ls-tree", "-r", "-z", tree],
                        capture_output=True, check=True).stdout
    entries = []
    for rec in ls.split(b"\0"):
        if not rec:
            continue
        meta, path = rec.split(b"\t", 1)
        mode, kind, sha = meta.decode("ascii").split(" ")
        name = os.fsdecode(path)
        if kind != "blob" or (want is not None and name not in want):
            continue
        entries.append((mode, sha, name))
        if want is not None:
            want.discard(name)
    if want:
        sys.exit("box: diff-tree named %d path(s) missing from the tree, e.g. %r"
                 % (len(want), sorted(want)[0]))

    class _Bounded:
        """Exactly `size` bytes of a blob, then the batch protocol's newline."""
        def __init__(self, fh, size):
            self.fh, self.left = fh, size

        def read(self, n=-1):
            data = self.fh.read(self.left if n < 0 else min(n, self.left))
            self.left -= len(data)
            if not self.left:
                self.fh.read(1)
            return data

    cat = subprocess.Popen(["git", "-C", str(ROOT), "cat-file", "--batch"],
                           stdin=subprocess.PIPE, stdout=subprocess.PIPE)
    now = int(time.time())
    try:
        with tarfile.open(fileobj=out, mode="w|", format=tarfile.GNU_FORMAT) as tf:
            for mode, sha, name in entries:
                cat.stdin.write((sha + "\n").encode("ascii"))
                cat.stdin.flush()
                header = cat.stdout.readline().split()
                info = tarfile.TarInfo(name)
                info.size = int(header[2])
                info.mode = 0o755 if mode == "100755" else 0o644
                info.mtime = now
                tf.addfile(info, _Bounded(cat.stdout, info.size))
                if info.size == 0:
                    # (T-262) cat-file --batch still writes the protocol newline
                    # after an EMPTY blob, and tarfile's copyfileobj returns early
                    # on a 0-byte member — _Bounded.read never runs, so consume the
                    # newline here or the next header read desyncs (the t-262 lane's
                    # first full ship died exactly this way on
                    # docs/references/.gdignore, a committed empty file).
                    cat.stdout.read(1)
    finally:
        cat.stdin.close()
        cat.wait()
    return len(entries)


def sync(full: bool = False, import_after: bool = True, quiet: bool = False) -> str:
    """Ship the working tree to the lane; returns the tree it shipped."""
    def say(msg: str) -> None:
        if not quiet:
            print("box: " + msg)

    t0 = time.time()
    new_tree = working_tree(ROOT)
    old_tree = "" if full else _remote_tree()
    if old_tree == new_tree:
        say("lane %s tree %s — up to date (%.1f s)" % (lane_name(), new_tree[:12], time.time() - t0))
        return new_tree
    diff = ""
    if old_tree:
        d = subprocess.run(["git", "-C", str(ROOT), "diff-tree", "-r", "--name-status",
                            "--no-renames", "-z", old_tree, new_tree], capture_output=True)
        if d.returncode == 0:  # a pruned old tree means "cannot diff" — ship everything
            diff = d.stdout.decode("utf-8", "surrogateescape")
    plan = plan_sync(old_tree if diff else "", new_tree, diff)

    lane = '"$HOME/lanes/%s"' % lane_name()
    # The per-machine addon is untracked and never rides a sync — gate-box.sh's rule.
    extract = ('mkdir -p %s/addons && { [ -d %s/addons/godot_mcp ] || cp -r "$HOME/pigeon-simulator/addons/godot_mcp" %s/addons/ 2>/dev/null; }; '
               'tar -xf - -C %s') % (lane, lane, lane, lane)
    dst = subprocess.Popen(ssh_base() + [extract], stdin=subprocess.PIPE,
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        count = _stream_blobs(new_tree, None if plan["full"] else plan["ship"], dst.stdin)
    finally:
        dst.stdin.close()
        dst_rc = dst.wait()
    if dst_rc != 0:
        sys.exit("box: sync failed — the box could not take the stream (ssh tar rc=%d)" % dst_rc)
    say("lane %s tree %s — %s: %d file(s) in %.1f s"
        % (lane_name(), new_tree[:12],
           "full ship" if plan["full"] else "%s -> %s" % (old_tree[:12], new_tree[:12]),
           count, time.time() - t0))
    if plan["delete"]:
        payload = b"".join(p.encode("utf-8", "surrogateescape") + b"\0" for p in plan["delete"])
        d = subprocess.run(ssh_base() + ['cd "$HOME/lanes/%s" && xargs -0 -r rm -f --' % lane_name()],
                           input=payload, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if d.returncode != 0:
            sys.exit("box: sync shipped but could not delete %d path(s) (rc=%d) — the lane still "
                     "remembers %s, so the next sync retries" % (len(plan["delete"]), d.returncode, old_tree[:12]))
    # The lane remembers the tree only once every step above has landed; a sync
    # that dies midway is simply re-run and re-ships the same diff.
    w = subprocess.run(ssh_base() + ['printf "%%s" %s > %s/.box-tree' % (new_tree, lane)],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if w.returncode != 0:
        sys.exit("box: sync shipped but could not write the lane's .box-tree (rc=%d)" % w.returncode)
    if import_after:
        t1 = time.time()
        r = remote([BOX_GODOT, "--headless", "--path", ".", "--import"], quiet=True)
        if r.returncode != 0:
            sys.exit("box: import after sync failed (rc=%d) — %s"
                     % (r.returncode, r.stdout.decode("utf-8", "replace")[-600:]))
        say("import ok (%.1f s)" % (time.time() - t1))
    return new_tree


# --- the gate runner (pushed refs) -------------------------------------------

def gate(ref: str, extra: list, branch: str = None) -> int:
    """The by-hand runner line: tools/gate-box.sh read off the pushed branch
    (the testing checkout's copy is stale — VERIFICATION.md, 2026-12-06), under
    the box's queue lock. Output streams; the runner's exit code comes back."""
    if not SAFE_REF.match(ref):
        sys.exit("box: gate <ref> takes a branch name or a SHA, not %r" % ref)
    if branch is None:
        branch = subprocess.run(["git", "-C", str(ROOT), "rev-parse", "--abbrev-ref", "HEAD"],
                                capture_output=True, text=True).stdout.strip()
    first = branch if SAFE_REF.match(branch) else "ames/campaign"
    script = (
        'runner=$(mktemp /tmp/gate-box.XXXXXX.sh)\n'
        'cd "$HOME/pigeon-simulator" || { echo "GATE-BOX FAIL: no ~/pigeon-simulator checkout on the box"; rm -f "$runner"; exit 2; }\n'
        'git fetch -q origin %s 2>/dev/null; git fetch -q origin ames/campaign 2>/dev/null; true\n'
        'src=""\n'
        'for b in %s ames/campaign main; do\n'
        '  if git show "origin/$b:tools/gate-box.sh" > "$runner" 2>/dev/null && [ -s "$runner" ]; then src=$b; break; fi\n'
        'done\n'
        'if [ -z "$src" ]; then echo "GATE-BOX FAIL: tools/gate-box.sh is on no fetched branch"; rm -f "$runner"; exit 2; fi\n'
        'echo "GATE-BOX runner=origin/$src"\n'
        'flock -E 99 -w 1500 /tmp/pigeon-gate-box.lock bash "$runner" %s; rc=$?\n'
        'rm -f "$runner"\n'
        'if [ "$rc" -eq 99 ]; then echo "GATE-BOX FAIL: another gate run held the box for 25 minutes - this one tested nothing"; fi\n'
        'exit $rc\n'
    ) % (first, first, " ".join(shlex.quote(a) for a in [ref] + extra))
    return subprocess.run(ssh_base() + [script]).returncode


# --- selftest ----------------------------------------------------------------

def selftest() -> int:
    """Pin the pure parts (no box, no network). Exit 0/1."""
    checks = []

    def ok(name: str, cond: bool) -> None:
        checks.append(cond)
        print("  [%s] %s" % ("PASS" if cond else "FAIL", name))

    saved = os.environ.pop("PIGEON_BOX_LANE", None)
    try:
        ok("lane_name: the checkout's own directory",
           lane_name(Path("C:/x/pigeon-simulator")) == "pigeon-simulator")
        ok("lane_name: unsafe characters fold to _", lane_name(Path("C:/x/my lane (2)")) == "my_lane__2_")
        os.environ["PIGEON_BOX_LANE"] = "t-override"
        ok("lane_name: PIGEON_BOX_LANE wins", lane_name(Path("C:/x/other")) == "t-override")
    finally:
        if saved is None:
            os.environ.pop("PIGEON_BOX_LANE", None)
        else:
            os.environ["PIGEON_BOX_LANE"] = saved

    ok("is_rendered: --headless is not rendered", not is_rendered(["--headless", "--path", "."]))
    ok("is_rendered: a plain scene run is", is_rendered(["--path", ".", "res://tests/autoplay.tscn"]))
    ok("_msys_mangled: a rewritten POSIX path is caught",
       _msys_mangled(["flock", "-x", "C:/Users/x/AppData/Local/Temp/pigeon-gate-box.lock"]))
    ok("_msys_mangled: a relative path is not", not _msys_mangled(["ls", ".godot/autoplay"]))

    p = plan_sync("", "b" * 40, "")
    ok("plan_sync: no old tree is a full ship", p == {"full": True, "ship": [], "delete": []})
    p = plan_sync("a" * 40, "b" * 40, "M\0scripts/a.gd\0A\0tests/new.gd\0D\0old.png\0T\0link\0")
    ok("plan_sync: A/M/T ship, D deletes",
       p == {"full": False, "ship": ["scripts/a.gd", "tests/new.gd", "link"], "delete": ["old.png"]})
    try:
        plan_sync("a" * 40, "b" * 40, "M\0../escape\0")
        ok("plan_sync: an escaping path is refused", False)
    except ValueError:
        ok("plan_sync: an escaping path is refused", True)

    s = remote_shell(["echo", "a b"], rendered=True, lock=True,
                     env={"PIGEON_GPU_LOCK": GPU_LOCK}, lane="t-x")
    ok("remote_shell: in the lane, or a named exit",
       s.startswith('cd "$HOME/lanes/t-x" 2>/dev/null || { echo "box: no lane yet') and "exit 2; }; " in s)
    ok("remote_shell: a lane name is sanitized even when handed over",
       'cd "$HOME/lanes/t_x" 2>/dev/null' in remote_shell(["true"], lane="t/x"))
    ok("remote_shell: display woken, then exported",
       "xset dpms force on" in s and "xset -dpms" in s and "export DISPLAY=%s; " % BOX_DISPLAY in s)
    ok("remote_shell: env, then the shared lock, then the quoted command",
       s.endswith("PIGEON_GPU_LOCK=%s flock -s -w 1800 %s echo 'a b'"
                  % (shlex.quote(GPU_LOCK), shlex.quote(GPU_LOCK))))
    s = remote_shell([BOX_GODOT, "--path", "."], lock=False, lane="t-x")
    ok("remote_shell: the binary is checked and $HOME/ is left to the remote shell",
       s.endswith("[ -x %s ] || { echo \"box: the Godot binary is not at %s on the box\"; exit 2; }; %s --path ."
                  % (BOX_GODOT, BOX_GODOT, BOX_GODOT)))
    ok("remote_shell: an unlocked run carries no flock", "flock" not in s)
    ok("remote_shell: an unrendered run names no display", "DISPLAY" not in s)

    print("BOX SELFTEST " + ("PASS" if checks and all(checks) else "FAIL"))
    return 0 if checks and all(checks) else 1


# --- CLI ---------------------------------------------------------------------

def _msys_mangled(args: list) -> bool:
    """Git Bash rewrites a POSIX-looking argument (/tmp/x) into a Windows path
    before a native program sees it. In a REMOTE command that is always damage:
    no Windows path can mean anything on the box."""
    return any(re.match(r"^[A-Za-z]:[\\/]", a) or a.startswith("\\\\") for a in args)


def _tail(args: list) -> list:
    """What follows `--` (argparse.REMAINDER keeps the `--` itself)."""
    return args[1:] if args[:1] == ["--"] else args


def cmd_godot(a):
    if not a.no_sync:
        sync()
    args = _tail(a.args)
    if not args:
        sys.exit("box: godot needs its arguments after -- (e.g. godot -- --headless --path . --import)")
    if _msys_mangled(args):
        sys.exit(_MSYS_HELP)
    rendered = is_rendered(args)
    sys.exit(remote(["nice", "-n", "10", BOX_GODOT] + args, rendered=rendered, lock=rendered).returncode)


def cmd_run(a):
    if not a.no_sync:
        sync()
    args = _tail(a.args)
    if not args:
        sys.exit("box: run needs a command after --")
    if _msys_mangled(args):
        sys.exit(_MSYS_HELP)
    sys.exit(remote(args, rendered=True).returncode)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)

    s = sub.add_parser("sync", help="ship this working tree to the lane on the box")
    s.add_argument("--full", action="store_true", help="ignore the lane's remembered tree — ship everything")
    s.add_argument("--no-import", action="store_true", help="skip the headless import after the ship")
    s.set_defaults(fn=lambda a: sync(a.full, not a.no_import))

    s = sub.add_parser("godot", help="run the box's Godot in the lane (syncs first)")
    s.add_argument("--no-sync", action="store_true", help="skip the sync")
    s.add_argument("args", nargs=argparse.REMAINDER, help="-- <godot args…>")
    s.set_defaults(fn=cmd_godot)

    s = sub.add_parser("run", help="run any command in the lane on the box (syncs first; NOT gpu-locked)")
    s.add_argument("--no-sync", action="store_true", help="skip the sync")
    s.add_argument("args", nargs=argparse.REMAINDER, help="-- <command…>")
    s.set_defaults(fn=cmd_run)

    s = sub.add_parser("gate", help="tools/gate-box.sh <ref> on the box, read off the pushed branch")
    s.add_argument("ref", help="a pushed branch name or a commit SHA")
    s.add_argument("extra", nargs=argparse.REMAINDER, help="passed to the runner (e.g. --skip-gate2)")
    s.set_defaults(fn=lambda a: sys.exit(gate(a.ref, _tail(a.extra))))

    s = sub.add_parser("pull", help="copy one file out of the lane (e.g. Gate 2's screenshots under .godot/autoplay/)")
    s.add_argument("path", help="a file path inside the lane on the box")
    s.add_argument("out", nargs="?", default="", help="local path (default: .captures/box-pull/<path>)")
    s.set_defaults(fn=cmd_pull)

    sub.add_parser("selftest", help="pin the pure parts (no box, no network)").set_defaults(
        fn=lambda a: sys.exit(selftest()))

    a = p.parse_args()
    a.fn(a)


def cmd_pull(a):
    if not SAFE_REF.match(a.path):
        sys.exit("box: pull takes one plain relative path, not %r (list the lane with: run -- ls <dir>)" % a.path)
    out = Path(a.out) if a.out else ROOT / ".captures" / "box-pull" / a.path
    sys.exit(pull(a.path, out))


if __name__ == "__main__":
    main()
