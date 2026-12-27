"""Landmark camera: shoot fixed views of the town and lay them on one contact sheet.

    python tests/tools/landmark_shots.py campanile hilton        # every view starting with these
    python tests/tools/landmark_shots.py --cols 3 --no-sync marston
    python tests/tools/landmark_shots.py --list [prefix ...]     # the views there are

Use it after any change to what the town looks like, and compare the sheet with
photographs of the real place: the sim harness cannot see. Views live in
landmark_shots.json, which landmark_shots.gd documents. The PNGs and sheet.jpg
land in .captures/landmark_shots/<first prefix>/.
"""
import argparse
import json
import subprocess
import sys
import tarfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import box  # noqa: E402

VIEWS = Path(__file__).with_name("landmark_shots.json")
LANE_DIR = ".godot/landmark_shots"
CELL = (640, 360)


def contact_sheet(folder: Path, ids: list, cols: int) -> Path:
    from PIL import Image, ImageDraw
    rows = -(-len(ids) // cols)
    sheet = Image.new("RGB", (CELL[0] * cols, CELL[1] * rows))
    for i, name in enumerate(ids):
        cell = Image.open(folder / (name + ".png")).convert("RGB").resize(CELL)
        ImageDraw.Draw(cell).text((6, 4), name, fill=(255, 0, 255))
        sheet.paste(cell, (i % cols * CELL[0], i // cols * CELL[1]))
    out = folder / "sheet.jpg"
    sheet.save(out, quality=85)
    return out


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("prefix", nargs="*")
    parser.add_argument("--cols", type=int, default=2)
    parser.add_argument("--list", action="store_true")
    parser.add_argument("--phone", action="store_true", help="shoot with the phone settings")
    parser.add_argument("--no-sync", action="store_true")
    args = parser.parse_args()
    known = [v["id"] for v in json.loads(VIEWS.read_text(encoding="utf-8"))]
    ids = [i for i in known if not args.prefix or i.startswith(tuple(args.prefix))]
    if args.list:
        print("\n".join(ids))
        return 0
    if not args.prefix:
        parser.error("name at least one view prefix (--list shows them)")
    unknown = [p for p in args.prefix if not any(i.startswith(p) for i in known)]
    if unknown:
        parser.error("no view starts with %s (--list shows them)" % ", ".join(unknown))
    if not args.no_sync:
        box.sync()
    run = box.remote([box.BOX_GODOT, "--path", ".", "--rendering-method", "gl_compatibility",
                      "--rendering-driver", "opengl3", "--audio-driver", "Dummy",
                      "res://tests/tools/landmark_shots.tscn", "--", "--only=" + ",".join(ids)] + ["--phone"] * args.phone,
                     rendered=True, lock=True, quiet=True)
    log = run.stdout.decode("utf-8", "replace")
    problems = [l for l in log.splitlines() if "ERROR" in l and "still in use at exit" not in l]
    if run.returncode != 0 or "LANDMARK_SHOTS DONE count=%d" % len(ids) not in log:
        sys.exit("landmark_shots: the run failed (rc=%d)\n%s" % (run.returncode, log[-1500:]))
    folder = box.ROOT / ".captures" / "landmark_shots" / args.prefix[0]
    folder.mkdir(parents=True, exist_ok=True)
    with subprocess.Popen(box.ssh_base() + [box.remote_shell(["tar", "-C", LANE_DIR, "-cf", "-"]
                                                             + [i + ".png" for i in ids])],
                          stdout=subprocess.PIPE) as proc:
        with tarfile.open(fileobj=proc.stdout, mode="r|") as tar:
            for member in tar:
                if member.isfile() and member.name[:-4] in ids:
                    (folder / member.name).write_bytes(tar.extractfile(member).read())
    print("\n".join(problems + ["%d views: %s" % (len(ids), contact_sheet(folder, ids, args.cols))]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
