"""Copy the chunk bake beside the web build, each file named by its content.

    python tools/stage_web_chunks.py <data/ames/chunks> <build/web/chunks>

`chunk_3_-2.json` becomes `chunk_3_-2.<first 12 of its SHA-256>.json`, the name
`AmesChunkFetcher.file_name_for()` asks for. The hash comes from the manifest and
every file is checked against it, so a build can't ship chunks its own game
would refuse. Replaces the target folder.
"""
import hashlib
import json
import shutil
import sys
from pathlib import Path

HASH_CHARS = 12  # AmesChunkFetcher.HASH_CHARS


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__, file=sys.stderr)
        return 2
    source, target = Path(sys.argv[1]), Path(sys.argv[2])
    entries = json.loads((source / "manifest.json").read_text(encoding="utf-8"))["chunks"]
    if target.exists():
        shutil.rmtree(target)
    target.mkdir(parents=True)
    for entry in entries:
        body = (source / entry["file"]).read_bytes()
        if hashlib.sha256(body).hexdigest() != entry["sha256"]:
            print(f"{entry['file']} does not match the manifest", file=sys.stderr)
            return 1
        name = f"{Path(entry['file']).stem}.{entry['sha256'][:HASH_CHARS]}.json"
        (target / name).write_bytes(body)
    print(f"{len(entries)} chunks staged")
    return 0


if __name__ == "__main__":
    sys.exit(main())
