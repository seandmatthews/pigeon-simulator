#!/usr/bin/env python3
"""pck_census.py — byte census of a Godot 4 export .pck (T-223 evidence probe).

Parses the PCK directory (the engine's own format) and reports:
  - family buckets (the spike's download census), resolved to ORIGINAL res://
    paths where possible: Godot 4.4+ remaps every exported file to
    `.godot/exported/export-<md5-of-source-path>-<name>.<ext>`, so the script
    md5s every res:// path in the repo tree to build the reverse map;
    unmatched entries fall back to their carried name stem.
  - top-N largest files (--top, default 25), full listing (--list)

Usage: python tools/pck_census.py <file.pck> [--repo .] [--list] [--top 25]

PCK format-4 layout (verified against this project's Godot 4.7.2 exports):
  header: magic 'GDPC' u32, format version u32 (=4), engine major/minor/patch
  u32 x3, pack flags u32, files_base u64 @24, directory offset u64 @32
  directory: u32 count, then per entry: u32 path_len (null-padded to 4),
  padded path bytes, u64 offset (relative to files_base), u64 size, md5 16B
"""
import argparse
import collections
import hashlib
import os
import re
import struct
import sys

FAMILIES = [
    ("bird-model", r"pigeon|player_bird|bird|gull|crow"),
    ("ames-bake-core", r"data/ames/ames_core|campus_lawn|data/ames_core"),
    ("ames-chunks", r"data/ames/chunks/|chunk_"),
    ("survey-references", r"ames-survey|references/"),
    ("third-party-people-cars", r"quaternius|kenney|vehicle|pedestrian|people|tourist|citizen|car"),
    ("audio", r"\.(ogg|wav|mp3)$|audio|sfx|sound"),
    ("fonts", r"\.(ttf|otf|fnt|woff2?)$"),
    ("game-json-data", r"\.json$"),
    ("3d-assets", r"\.(glb|gltf)$"),
    ("scenes-scripts-resources", r"\.(tscn|scn|gd|gdc|res|tres|gdshader|godot|import)$"),
]


def family_of(p):
    for name, rx in FAMILIES:
        if re.search(rx, p, re.I):
            return name
    return "other"


def repo_path_map(repo):
    """md5(res://<relpath>) -> relpath, for every file in the repo tree."""
    m = {}
    for root, _dirs, files in os.walk(repo):
        for fn in files:
            rel = os.path.relpath(os.path.join(root, fn), repo).replace("\\", "/")
            m[hashlib.md5(f"res://{rel}".encode()).hexdigest()] = rel
    return m


def read_pck(path, repo):
    with open(path, "rb") as f:
        data = f.read()
    if data[:4] != b"GDPC":
        sys.exit("not a Godot pck (bad magic)")
    fmt_version, = struct.unpack_from("<I", data, 4)
    if fmt_version < 2:
        sys.exit(f"unsupported old pck format {fmt_version}")
    files_base, = struct.unpack_from("<Q", data, 24)
    dir_offset, = struct.unpack_from("<Q", data, 32)
    count, = struct.unpack_from("<I", data, dir_offset)
    pos = dir_offset + 4
    remap = repo_path_map(repo) if repo and os.path.isdir(repo) else {}
    entries = []
    for _ in range(count):
        (plen,) = struct.unpack_from("<I", data, pos)
        pos += 4
        raw = data[pos:pos + plen]
        pos += plen
        off, size = struct.unpack_from("<QQ", data, pos)
        pos += 36  # offset u64 + size u64 + md5 16B + format-4 entry-flags u32 (0 observed)
        name = raw.rstrip(b"\x00").decode("utf-8", "replace")
        # resolve export-<md5>-<stem> back to the source path where we can
        m = re.match(r"^(?:res://)?\.godot/exported/[^/]*export-([0-9a-f]{32})-(.*)$", name)
        resolved = None
        if m:
            resolved = remap.get(m.group(1))
        display = resolved if resolved else name
        entries.append((display, name, size))
    return fmt_version, len(data), entries


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("pck")
    ap.add_argument("--repo", default=".")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--top", type=int, default=25)
    args = ap.parse_args()

    ver, total, entries = read_pck(args.pck, args.repo)
    accounted = sum(s for _, _, s in entries)
    resolved = sum(1 for d, _, _ in entries if not d.startswith(".godot/exported"))
    print(f"pck={args.pck} format={ver} total_bytes={total} ({total/1048576:.2f} MiB) "
          f"files={len(entries)} file_bytes={accounted} "
          f"overhead={total - accounted} resolved_paths={resolved}/{len(entries)}")

    fam = collections.defaultdict(lambda: [0, 0])
    for disp, _, s in entries:
        f = family_of(disp)
        fam[f][0] += 1
        fam[f][1] += s
    print("\n-- family census (bytes, MiB) --")
    for name, (n, s) in sorted(fam.items(), key=lambda kv: -kv[1][1]):
        print(f"{name:28s} {n:6d} files {s:12d} B  {s / 1048576:8.2f} MiB")

    print(f"\n-- top {args.top} largest files --")
    for disp, raw, s in sorted(entries, key=lambda e: -e[2])[:args.top]:
        print(f"{s:12d} B  {s / 1048576:8.2f} MiB  {disp}")

    if args.list:
        print("\n-- all files --")
        for disp, raw, s in sorted(entries, key=lambda e: e[0]):
            print(f"{s:12d} B  {disp}")


if __name__ == "__main__":
    main()
