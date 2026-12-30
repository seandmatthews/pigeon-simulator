#!/usr/bin/env bash
## Deploy the Pigeon Simulator web build to the basement box (games.matthews.mx).
##
## Usage:
##   tools/deploy-web.sh              # build → upload → publish → verify
##   tools/deploy-web.sh --first      # ALSO apply the NixOS Caddy vhost first
##                                    # (one-time, drift-guarded — see below)
##   SKIP_BUILD=1 tools/deploy-web.sh # publish the existing build/web; stops if
##                                    # it is incomplete, never builds
##
##   DEPLOY_UNCHECKED=1 tools/deploy-web.sh
##                                    # production without the checks below
##
## Production takes only `main`, as pushed, with a full gate pass on record for
## the same content (run `python tests/tools/box.py gate main`). A testing deploy
## (DEPLOY_PATH ending in /testing) takes anything and says what it is.
##
## Merges to `main` are deployed by the box itself (tools/auto-deploy.sh, T-348). It
## sets DEPLOY_HOST=localhost, which runs every step here without ssh or a key.
##
## Credentials live in the untracked .env.deploy at the repo root (never commit
## it): DEPLOY_HOST, DEPLOY_USER, DEPLOY_PASSWORD (the sudo credential for the
## root steps), DEPLOY_SSH_KEY (login key; recommended — without it ssh will
## prompt once per connection). One-time key setup on a new machine:
##   ssh-keygen -t ed25519 -N '' -f ~/.ssh/pigeon_deploy -C 'pigeon-sim deploy'
##   ssh-copy-id -i ~/.ssh/pigeon_deploy "$DEPLOY_USER@$DEPLOY_HOST"
##
## The --first leg applies the Caddy vhost that the NixOS config already
## defines in the source-of-truth working copy ($NIXOS_SRC): it aborts unless
## the /etc copy differs from the source by EXACTLY the games vhost block
## (additions-only, line-for-line), then copies and runs `nixos-rebuild switch`.
## Per-deploy publishes never touch the NixOS config — Caddy's file_server
## serves /srv/games as-is. Convention: one sibling directory per game under
## /srv/games; this script only ever writes its own.
##
## See VERIFICATION.md → "Web export" and docs/tickets/T-118-web-safari-build.md.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${DEPLOY_ENV_FILE:-$REPO_ROOT/.env.deploy}"
if [ ! -f "$ENV_FILE" ]; then
	echo "ERROR: $ENV_FILE not found — deploy credentials live there (untracked by design)." >&2
	exit 1
fi
set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

: "${DEPLOY_HOST:?set DEPLOY_HOST in .env.deploy}"
: "${DEPLOY_USER:?set DEPLOY_USER in .env.deploy}"

DEPLOY_PATH="${DEPLOY_PATH:-/srv/games/pigeon-simulator}"
DEPLOY_DOMAIN="${DEPLOY_DOMAIN:-games.matthews.mx}"
DEPLOY_DNS_REF="${DEPLOY_DNS_REF:-jellyfin.matthews.mx}"
PUBLIC_URL="${PUBLIC_URL:-https://$DEPLOY_DOMAIN/pigeon-simulator}"
NIXOS_SRC="${NIXOS_SRC:-/home/sean/media-stack/media-stack.nix}"
NIXOS_ETC="${NIXOS_ETC:-/etc/nixos/media-stack.nix}"
GODOT_BIN="${GODOT_BIN:-$HOME/bin/Godot_v4.7.2-stable_win64_console.exe}"

SSH_TARGET="$DEPLOY_USER@$DEPLOY_HOST"
SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new)
if [ -n "${DEPLOY_SSH_KEY:-}" ]; then
	SSH_OPTS+=(-i "${DEPLOY_SSH_KEY/#\~/$HOME}")
fi

# Linux has no plain `python`.
PYTHON="$(command -v python || command -v python3 || true)"

WORK="$(mktemp -d)"
REMOTE_TAG="pigeon-deploy.$$"
trap 'rm -rf "$WORK"' EXIT

log() { printf '[deploy] %s\n' "$*" >&2; }
fail() {
	printf '[deploy] FAIL: %s\n' "$*" >&2
	exit 1
}

# Run a command line on the web host; stdin passes through.
on_host() {
	if [ "$DEPLOY_HOST" = "localhost" ]; then
		bash -c "$1"
	else
		ssh "${SSH_OPTS[@]}" "$SSH_TARGET" "$1"
	fi
}

# Upload a local shell fragment and run it on the box as root. Root comes from
# sudo fed DEPLOY_PASSWORD on stdin (sudo -S); a root login skips sudo, an
# empty password requires passwordless sudo.
run_root() {
	local frag remote
	frag="$1"
	remote="/tmp/$REMOTE_TAG-$(basename "$frag")"
	on_host "cat > '$remote'" <"$frag"
	if [ "$DEPLOY_USER" = "root" ]; then
		on_host "bash '$remote'"
	elif [ -n "${DEPLOY_PASSWORD:-}" ]; then
		printf '%s\n' "$DEPLOY_PASSWORD" \
			| on_host "sudo -S -p '' bash '$remote'"
	else
		on_host "sudo -n bash '$remote'" \
			|| fail "no DEPLOY_PASSWORD and no passwordless sudo — set DEPLOY_PASSWORD in .env.deploy"
	fi
	on_host "rm -f '$remote'"
}

# --- preflight: DNS must resolve and match the reference vhost's IP, or Caddy
# cannot obtain its certificate (handoff precondition). ----------------------
dns_addrs() {
	local name="$1" out=""
	if command -v dig >/dev/null 2>&1; then
		out="$(dig +short "$name" A | grep -E '^([0-9]{1,3}\.){3}[0-9]{1,3}$' | sort -u)"
	else
		out="$(nslookup "$name" 2>/dev/null | sed -n '/^Name:/,$p' \
			| grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | sort -u)"
	fi
	if [ -z "$out" ]; then
		# the local resolver may hold a stale NXDOMAIN right after the record is
		# added — ask a public resolver before declaring the record missing
		out="$(nslookup "$name" 1.1.1.1 2>/dev/null | sed -n '/^Name:/,$p' \
			| grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | sort -u)"
		[ -n "$out" ] && log "note: local resolver had no record for $name — 1.1.1.1 did (stale negative cache)"
	fi
	[ -n "$out" ] && printf '%s\n' "$out"
	true
}

check_dns() {
	log "DNS: resolving $DEPLOY_DOMAIN (reference $DEPLOY_DNS_REF)"
	local games ref
	games="$(dns_addrs "$DEPLOY_DOMAIN" || true)"
	ref="$(dns_addrs "$DEPLOY_DNS_REF" || true)"
	if [ -z "$games" ]; then
		[ "${DEPLOY_ALLOW_NO_DNS:-0}" = "1" ] \
			&& log "WARNING: $DEPLOY_DOMAIN does not resolve — staging anyway (DEPLOY_ALLOW_NO_DNS=1); Caddy will retry its certificate until DNS is live." \
			|| fail "DNS: $DEPLOY_DOMAIN does not resolve — add the A record first; Caddy cannot get its certificate without it."
	elif [ -z "$ref" ]; then
		fail "DNS: reference $DEPLOY_DNS_REF does not resolve — cannot compare public IPs."
	elif [ "$games" != "$ref" ] && [ "${DEPLOY_ALLOW_NO_DNS:-0}" != "1" ]; then
		fail "DNS: $DEPLOY_DOMAIN → [${games//$'\n'/ }] but $DEPLOY_DNS_REF → [${ref//$'\n'/ }] — point both names at the same public IP."
	fi
	[ -n "$games" ] && log "DNS OK: ${games//$'\n'/ }" || log "DNS: no record — deploying ahead of DNS by explicit override"
	DEPLOY_RESOLVED_IP="${games%%$'\n'*}"
}

# --- what is being deployed: production needs main, pushed, and a gate pass. ---
# The gate runner (tools/gate-box.sh) records each full run as "<utc> <result>
# <commit> <tree>" on the same box. The tree is what counts: a merge that changes
# nothing keeps its pass. The newest record for a tree wins.
check_source() {
	local sha tree branch dirty="" bad="" verdict
	sha="$(git rev-parse HEAD)" && tree="$(git rev-parse 'HEAD^{tree}')" \
		|| fail "this is not a git checkout, so what it would deploy is unknown"
	branch="$(git rev-parse --abbrev-ref HEAD)"
	[ -z "$(git status --porcelain)" ] || dirty=" with uncommitted changes"
	log "Source: $branch at ${sha:0:12}$dirty"
	[ "$SKIP_BUILD" = "0" ] || log "note: SKIP_BUILD publishes the build that is already there; the source is not proof of what it holds"
	case "${DEPLOY_PATH%/}" in */testing) return 0 ;; esac

	[ "$branch" = "main" ] || bad+=$'\n'"  - the branch is $branch, not main"
	[ -z "$dirty" ] || bad+=$'\n'"  - the checkout has uncommitted changes"
	if ! git fetch --quiet origin main 2>/dev/null; then
		bad+=$'\n'"  - origin/main could not be fetched to compare with"
	elif [ "$sha" != "$(git rev-parse FETCH_HEAD)" ]; then
		bad+=$'\n'"  - this commit is not what origin/main holds"
	fi
	verdict="$(on_host "cat ~/gate-runs/results.log" 2>/dev/null \
		| awk -v t="$tree" '$4 == t { v = $2 } END { print v }' || true)"
	[ "$verdict" = "PASS" ] || bad+=$'\n'"  - no gate pass is on record for this commit (${verdict:-never gated}): python tests/tools/box.py gate main"

	[ -n "$bad" ] || { log "Source OK: main, pushed, gates passed"; return 0; }
	if [ "${DEPLOY_UNCHECKED:-0}" = "1" ]; then
		log "WARNING: deploying to production anyway (DEPLOY_UNCHECKED=1):$bad"
	else
		fail "not deploying to production:$bad"$'\n'"  DEPLOY_UNCHECKED=1 deploys anyway."
	fi
}

# --- a build is publishable when the page, the engine, the game and the town's
# streamed chunks are all there. ----------------------------------------------
check_build() {
	local f
	for f in index.html index.js index.wasm index.pck; do
		[ -s "$REPO_ROOT/build/web/$f" ] || fail "build/web/$f is missing or empty${1:-}"
	done
	[ -n "$(ls -A "$REPO_ROOT/build/web/chunks" 2>/dev/null)" ] \
		|| fail "build/web/chunks is missing or empty${1:-}"
}

# --- build: headless Godot export (the exporter refuses to create build/web). ---
build_web() {
	mkdir -p build/web
	[ -x "$GODOT_BIN" ] || fail "Godot binary not executable: $GODOT_BIN (override with GODOT_BIN=...)"
	local tpl="${WEB_CUSTOM_TEMPLATE:-}"
	if [ -z "$tpl" ] && [ -f "$REPO_ROOT/build/web-template/web_nothreads_release.zip" ]; then
		tpl="$REPO_ROOT/build/web-template/web_nothreads_release.zip"
	fi
	local presets="$REPO_ROOT/export_presets.cfg"
	local presets_bak=""
	if [ -n "$tpl" ]; then
		[ -f "$tpl" ] || fail "WEB_CUSTOM_TEMPLATE not found: $tpl"
		log "Using custom Web release template: $tpl"
		presets_bak="$WORK/export_presets.cfg.bak"
		cp "$presets" "$presets_bak"
		"$PYTHON" - "$presets" "$tpl" <<'PY'
import sys
p, tpl = sys.argv[1], sys.argv[2]
txt = open(p, "r", encoding="utf-8").read()
out = txt.replace('custom_template/release=""', f'custom_template/release="{tpl}"', 1)
open(p, "w", encoding="utf-8").write(out)
PY
	fi
	log "Exporting web build (Godot headless, ~40 s)"
	local rc=0
	if ! "$GODOT_BIN" --headless --path "$REPO_ROOT" --export-release "Web" \
		build/web/index.html >"$WORK/export.log" 2>&1; then
		rc=1
	fi
	if [ -n "$presets_bak" ] && [ -f "$presets_bak" ]; then
		cp "$presets_bak" "$presets"
	fi
	if [ "$rc" -ne 0 ]; then
		tail -20 "$WORK/export.log" >&2
		fail "web export failed — full log at $WORK/export.log"
	fi
	if grep -q SharedArrayBuffer build/web/index.wasm 2>/dev/null; then
		fail "index.wasm references SharedArrayBuffer — export preset thread support must stay OFF (iOS Safari)"
	fi
	# (T-228) The town's chunks sit beside index.html and stream in as the bird flies.
	"$PYTHON" -I "$REPO_ROOT/tools/stage_web_chunks.py" "$REPO_ROOT/data/ames/chunks" build/web/chunks >&2 \
		|| fail "could not stage the map chunks"
	check_build " after the export"
	log "Build OK: $(du -sh build/web | cut -f1) (incl. $(ls build/web/chunks | wc -l) streamed chunks)"
}

# --- upload: tar pipe into a sean-owned staging dir (no sudo on this leg). ---
upload() {
	local staging="/tmp/$REMOTE_TAG-staging"
	log "Uploading build to staging $staging"
	on_host "rm -rf '$staging' && mkdir -p '$staging'"
	tar -C build/web --exclude='*.import' -cf - . \
		| on_host "tar -xf - -C '$staging'"
	printf '%s' "$staging"
}

# --- publish: the handoff's rsync into /srv/games/pigeon-simulator. ---------
publish() {
	local staging="$1"
	log "Publishing to $DEPLOY_PATH"
	cat >"$WORK/publish.sh" <<EOF
set -eu
mkdir -p '$DEPLOY_PATH'
# Chunks are named by content. Keep the ones earlier builds used for 30 days, so
# a page that was open or cached before this deploy can still load its town.
# Pruning first is safe: rsync puts back any this build needs.
[ ! -d '$DEPLOY_PATH/chunks' ] || find '$DEPLOY_PATH/chunks' -type f -mtime +30 -delete
# (T-349) Pre-compress static web assets so Caddy's "precompressed zstd br gzip" option
# serves high-ratio sidecars off disk with zero per-request CPU latency and an
# exact Content-Length header (making the HTML download bar determinate).
# (T-352) index.pck gets no .gz: Caddy knows no type for .pck, so it guesses from the
# bytes, calls the .gz an application/x-gzip file, and WebKit then never unpacks it.
# Browsers without zstd get that one file compressed as it is sent.
if command -v zstd >/dev/null 2>&1; then
	for f in '$staging'/index.html '$staging'/index.js '$staging'/index.wasm '$staging'/index.pck; do
		[ -f "\$f" ] && zstd -19 -T0 -q -f -k "\$f"
	done
	[ ! -d '$staging/chunks' ] || find '$staging/chunks' -maxdepth 1 -type f -name '*.json' -print0 \
		| xargs -0 -P 4 -r zstd -15 -q -f -k
fi
if command -v gzip >/dev/null 2>&1; then
	for f in '$staging'/index.html '$staging'/index.js '$staging'/index.wasm; do
		[ -f "\$f" ] && gzip -9 -f -k "\$f"
	done
	[ ! -d '$staging/chunks' ] || find '$staging/chunks' -maxdepth 1 -type f -name '*.json' -print0 \
		| xargs -0 -P 4 -r gzip -9 -f -k
fi
if command -v brotli >/dev/null 2>&1; then
	for f in '$staging'/index.html '$staging'/index.js '$staging'/index.wasm '$staging'/index.pck; do
		[ -f "\$f" ] && brotli -q 11 -f -k "\$f"
	done
fi
# The testing site lives in testing/ inside the production folder: a production
# deploy must never treat it as a leftover.
rsync -a --delete --filter='protect /chunks/*' --filter='protect /testing/' --chmod=Du=rwx,Dgo=rx,Fu=rw,Fgo=r '$staging/' '$DEPLOY_PATH/'
# backstop: the world must traverse dirs and read files (caddy user), whatever
# the rsync version does with --chmod on unchanged files
find '$DEPLOY_PATH' -type d -exec chmod 755 {} +
find '$DEPLOY_PATH' -type f -exec chmod 644 {} +
rm -rf '$staging'
test -f '$DEPLOY_PATH/index.html' || { echo 'index.html missing after publish'; exit 4; }
echo PUBLISHED
EOF
	run_root "$WORK/publish.sh"
}

# --- one-time: apply the NixOS config (drift-guarded per the handoff). ------
apply_nixos() {
	log "Applying NixOS config (drift guard: diff must be exactly the games vhost block)"
	cat >"$WORK/apply-nixos.sh" <<EOF
set -eu
src='$NIXOS_SRC'
etc='$NIXOS_ETC'
[ -f "\$src" ] || { echo "ABORT: source-of-truth \$src missing"; exit 3; }
if diff -q "\$etc" "\$src" >/dev/null 2>&1; then
	if grep -q 'virtualHosts\."games\.' "\$etc"; then
		echo ALREADY_APPLIED
		exit 0
	fi
	echo "ABORT: \$etc and \$src are identical but neither contains the games vhost"
	exit 3
fi
d="\$(diff "\$etc" "\$src" || true)"
if printf '%s\n' "\$d" | grep -q '^<'; then
	echo "ABORT: /etc copy differs by deletions/changes, not just the games vhost addition — human review needed. Diff:"
	printf '%s\n' "\$d"
	exit 3
fi
ln="\$(grep -n 'virtualHosts\."games\.' "\$src" | head -1 | cut -d: -f1)"
[ -n "\$ln" ] || { echo "ABORT: no games vhost in \$src"; exit 3; }
indent="\$(sed -n "\${ln}p" "\$src" | sed 's/[^ ].*//')"
start="\$ln"
while [ "\$start" -gt 1 ] && sed -n "\$((start-1))p" "\$src" | grep -q '^[[:space:]]*#'; do start=\$((start-1)); done
end="\$ln"
total="\$(wc -l < "\$src")"
while [ "\$end" -lt "\$total" ] && [ "\$(sed -n "\$((end+1))p" "\$src")" != "\${indent}};" ]; do end=\$((end+1)); done
end=\$((end+1))
sed -n "\${start},\${end}p" "\$src" | sed 's/[[:space:]]*$//' > /tmp/expected.txt
printf '%s\n' "\$d" | grep '^>' | sed 's/^> \?//; s/[[:space:]]*$//' > /tmp/added.txt
if ! diff -u /tmp/expected.txt /tmp/added.txt; then
	echo "ABORT: the /etc-vs-source diff is not exactly the games vhost block — human review needed."
	exit 3
fi
cp "\$src" "\$etc"
nixos-rebuild switch
echo NIXOS_APPLIED
EOF
	run_root "$WORK/apply-nixos.sh"
}

# --- verify: the handoff's curl pair, with a first-deploy cert grace. -------
# The machine's own route goes first: inside the home network the public IP
# reaches the router, not the site, and only the hosts file knows the way. When
# the DNS guard had to fall back to 1.1.1.1 (stale local negative cache) that
# route finds nothing, so the guard-resolved IP is the second try.
fetch_public() {
	local url="$PUBLIC_URL/${FETCH_FILE:-}"
	curl -fsS --max-time 20 "$@" "$url" 2>/dev/null && return 0
	[ -n "${DEPLOY_RESOLVED_IP:-}" ] || return 1
	curl -fsS --max-time 20 --resolve "$DEPLOY_DOMAIN:443:$DEPLOY_RESOLVED_IP" "$@" "$url" 2>/dev/null
}

# (T-352) A compressed game file that is labelled as an archive never starts in WebKit.
check_labels() {
	local file enc head
	for file in index.wasm index.pck; do
		for enc in identity gzip zstd br; do
			head="$(FETCH_FILE="$file" fetch_public -o /dev/null -D - -H "Accept-Encoding: $enc" | tr -d '\r' || true)"
			printf '%s' "$head" | grep -qE '^HTTP/.* 200' \
				|| fail "$file did not download with Accept-Encoding: $enc"
			if printf '%s' "$head" | grep -iE '^content-type:' | grep -qiE 'gzip|zstd|brotli'; then
				fail "$file is served as an archive with Accept-Encoding: $enc, so Safari cannot start the game"
			fi
		done
	done
	log "LABELS OK: the game files are served as themselves in every encoding"
}

verify() {
	log "Verifying $PUBLIC_URL/"
	local head body try attempts="${VERIFY_ATTEMPTS:-5}"
	for try in $(seq 1 "$attempts"); do
		head="$(fetch_public -I | head -1 | tr -d '\r' || true)"
		if printf '%s' "$head" | grep -qE 'HTTP/.* 200'; then
			# T-211 fix: capture-then-grep — a bare `curl | grep -q` early-exits on
			# match and SIGPIPE-kills curl, and under `set -o pipefail` the whole
			# pipeline then FAILS whenever the body trickles slower than grep
			# matches (the new box's path raced it every time; the old box's was
			# fast enough to hide the bomb). printf is instant, so its pipe cannot
			# SIGPIPE.
			body="$(fetch_public || true)"
			if printf '%s' "$body" | grep -qi '<html'; then
				log "VERIFY OK: $head, HTML body served"
				check_labels
				return 0
			fi
			log "HTTP 200 but the body lacked <html> (attempt $try/$attempts) — a shell read can race the publish; retrying"
		fi
		if [ "$try" -eq 1 ]; then
			log "not 200 yet (${head:-no response}) — nudging caddy (first-ever cert issuance can lag)"
			printf 'systemctl reload caddy 2>/dev/null || systemctl restart caddy 2>/dev/null || docker compose -f /home/sean/media-stack/docker-compose.yml exec -T caddy caddy reload --force 2>/dev/null || true\necho RELOADED\n' >"$WORK/reload.sh"
			run_root "$WORK/reload.sh" || true
		fi
		sleep 8
	done
	fail "verify failed (${head:-no response}). First deploy? Check DNS, then the caddy container logs on the box (docker logs caddy — the compose stack, not a system unit). ACME retries automatically once DNS is live."
}

# --- main --------------------------------------------------------------------
FIRST=0
[ "${1:-}" = "--first" ] && FIRST=1

for t in git ssh tar curl; do
	command -v "$t" >/dev/null 2>&1 || fail "missing local tool: $t"
done
[ -n "$PYTHON" ] || fail "missing local tool: python"

# Every path below is relative to the checkout this script belongs to.
cd "$REPO_ROOT"

# SKIP_BUILD is a promise not to start Godot on this machine, so a missing build
# is an error here and never a reason to export one.
SKIP_BUILD="${SKIP_BUILD:-0}"
if [ "$SKIP_BUILD" != "0" ]; then
	check_build " — SKIP_BUILD is set, so nothing was built or published"
fi

check_source
check_dns

if [ "$SKIP_BUILD" != "0" ]; then
	log "SKIP_BUILD is set — publishing the existing build/web"
else
	build_web
fi

publish "$(upload)"

if [ "$FIRST" = "1" ]; then
	apply_nixos
fi

verify
log "DONE — $PUBLIC_URL is live"
