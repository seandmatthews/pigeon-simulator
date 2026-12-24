#!/usr/bin/env bash
## Reproducible Godot 4.7.2 trimmed Web release template builder (T-300).
##
## Runs inside the official Emscripten Docker image (no host toolchain install
## needed) and outputs `web_nothreads_release.zip` matching Godot's expected
## Web export template layout.
##
## Usage (on a Linux host with Docker, e.g. the basement box):
##   bash tools/web-template/build_template.sh [output_zip_path]
##
## Defaults:
##   GODOT_VERSION=4.7.2-stable
##   EMSDK_IMAGE=emscripten/emsdk:4.0.11
##   WORK_DIR=$HOME/godot-build
##   OUT_ZIP=${1:-$WORK_DIR/out/web_nothreads_release.zip}

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT_VERSION="${GODOT_VERSION:-4.7.2-stable}"
EMSDK_IMAGE="${EMSDK_IMAGE:-emscripten/emsdk:4.0.11}"
WORK_DIR="${WORK_DIR:-$HOME/godot-build}"
GODOT_SRC="${GODOT_SRC:-$WORK_DIR/godot-src}"
OUT_ZIP="${1:-$WORK_DIR/out/web_nothreads_release.zip}"
JOBS="${JOBS:-$(nproc)}"

mkdir -p "$WORK_DIR/out" "$(dirname "$OUT_ZIP")"

if [ ! -d "$GODOT_SRC/.git" ]; then
	echo "[template] Cloning Godot $GODOT_VERSION into $GODOT_SRC"
	git clone --depth 1 --branch "$GODOT_VERSION" \
		https://github.com/godotengine/godot.git "$GODOT_SRC"
fi

cp "$SCRIPT_DIR/custom.py" "$GODOT_SRC/custom.py"

echo "[template] Building Godot $GODOT_VERSION Web release template in $EMSDK_IMAGE (-j$JOBS)"
docker run --rm \
	-v "$GODOT_SRC:/src" \
	-w /src \
	"$EMSDK_IMAGE" \
	bash -c "
		set -euo pipefail
		if ! python3 -m pip --version >/dev/null 2>&1; then
			apt-get update -qq && apt-get install -y -qq --no-install-recommends python3-pip pkg-config >/dev/null
		fi
		python3 -m pip install -q --break-system-packages 'scons>=4.4' 2>/dev/null \
			|| python3 -m pip install -q 'scons>=4.4'
		scons --version
		scons platform=web target=template_release -j$JOBS
		ls -lh bin/godot.web.template_release.wasm32.nothreads.zip
	"

BUILT_ZIP="$GODOT_SRC/bin/godot.web.template_release.wasm32.nothreads.zip"
if [ ! -f "$BUILT_ZIP" ]; then
	echo "[template] FAIL: expected $BUILT_ZIP" >&2
	ls -la "$GODOT_SRC/bin/" >&2
	exit 1
fi

cp "$BUILT_ZIP" "$OUT_ZIP"
echo "[template] OK: wrote $OUT_ZIP ($(stat -c%s "$OUT_ZIP") bytes)"
python3 - "$OUT_ZIP" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1]) as z:
    for info in z.infolist():
        print(f"  {info.filename:36s} {info.file_size:10d} bytes")
PY
