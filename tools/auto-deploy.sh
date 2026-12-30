#!/usr/bin/env bash
## Deploys every merge to `main`, from the basement box (T-348).
##
##   auto-deploy.sh install   # on the box: (re)install and start the one-minute timer
##   auto-deploy.sh status    # what it did last, and what it is waiting for
##   auto-deploy.sh off       # stop deploying by itself; `install` turns it back on
##   auto-deploy.sh tick      # one check, which is what the timer runs
##
## From a desktop: ssh to the box and run ~/auto-deploy/auto-deploy.sh <command>.
##
## A tick asks GitHub what `main` holds. For a commit it has not deployed it runs the
## full gate, unless a pass is already on record for the same content, and then
## tools/deploy-web.sh from that commit. A red gate deploys nothing. The gate gets a
## second try because its CPU-time check goes red when the box is busy; after two
## fails the commit waits for a newer one, or for a pass from `box.py gate main`.
##
## The box pulls because GitHub cannot reach it: the web host has only a home-network
## address. A GitHub runner here would let pull requests to a public repo run code on it.
##
## The timer runs the installed copy, so run `install` again after changing this file.

set -euo pipefail

BASE="$HOME/auto-deploy"
REPO="$BASE/checkout"          # a clone of its own, on main, with nobody's edits in it
GATE_REPO="$HOME/pigeon-simulator" # the gate runner works from here, and the addon lives here
RECORD="$HOME/gate-runs/results.log"
LOG="$BASE/auto-deploy.log"
UNIT="pigeon-auto-deploy"
MAX_GATE_FAILS=2
MAX_DEPLOY_FAILS=2

say() { echo "$(date -u +%FT%TZ) $*" | tee -a "$LOG"; }
state() { cat "$BASE/$1" 2>/dev/null || true; }

# How often <what> has failed for <sha>: the file holds "<sha> <count>".
fails() { state "$1" | awk -v s="$2" '$1 == s { n = $2 } END { print n + 0 }'; }
add_fail() { echo "$2 $(($(fails "$1" "$2") + 1))" >"$BASE/$1"; }

verdict() { awk -v t="$1" '$4 == t { v = $2 } END { print v }' "$RECORD" 2>/dev/null || true; }

run_gate() {
	local rc=0
	git -C "$REPO" show origin/main:tools/gate-box.sh >"$BASE/gate-box.sh"
	(cd "$GATE_REPO" && flock -E 99 -w 1500 /tmp/pigeon-gate-box.lock \
		bash "$BASE/gate-box.sh" main) >"$BASE/gate.log" 2>&1 || rc=$?
	grep -E '^GATE' "$BASE/gate.log" | tail -5 | tee -a "$LOG"
	return "$rc"
}

# A tree with nothing in it but the commit: deploy-web.sh refuses anything else, and
# an import can leave new .uid and .import files behind.
pristine() {
	git -C "$REPO" checkout -q -f -B main origin/main
	git -C "$REPO" clean -fdq
	mkdir -p "$REPO/addons"
	[ -d "$REPO/addons/godot_mcp" ] || cp -r "$GATE_REPO/addons/godot_mcp" "$REPO/addons/godot_mcp"
}

deploy() {
	pristine
	# shellcheck disable=SC1091
	source "$BASE/env"
	# The export needs the import cache, which a fresh clone does not have.
	nice -n 10 "$GODOT_BIN" --headless --path "$REPO" --import \
		|| { echo "Godot could not import the project"; return 1; }
	pristine
	rm -rf "$REPO/build/web" # an earlier build's files would be published too
	DEPLOY_ENV_FILE="$BASE/env" bash "$REPO/tools/deploy-web.sh"
}

tick() {
	local sha tree rc
	if ! git -C "$REPO" fetch -q origin +main:refs/remotes/origin/main 2>>"$LOG"; then
		say "could not reach GitHub; trying again in a minute"
		return 0
	fi
	sha="$(git -C "$REPO" rev-parse origin/main)"
	tree="$(git -C "$REPO" rev-parse 'origin/main^{tree}')"
	[ "$sha" != "$(state deployed)" ] || return 0
	# A main from before this script cannot deploy from the box.
	git -C "$REPO" cat-file -e origin/main:tools/auto-deploy.sh 2>/dev/null || return 0

	if [ "$(verdict "$tree")" != "PASS" ]; then
		[ "$(fails gate_fails "$sha")" -lt "$MAX_GATE_FAILS" ] || return 0
		say "main is at ${sha:0:12}: running the gate"
		rc=0
		run_gate || rc=$?
		if [ "$(verdict "$tree")" != "PASS" ]; then
			# Only a red gate counts. A busy box or a newer main tested nothing here.
			if [ "$rc" -eq 1 ]; then
				add_fail gate_fails "$sha"
				say "NOT DEPLOYED ${sha:0:12}: the gate failed ($(fails gate_fails "$sha") of $MAX_GATE_FAILS tries)"
			else
				say "the gate gave no verdict on ${sha:0:12} (exit $rc); trying again in a minute"
			fi
			return 0
		fi
	fi

	[ "$(fails deploy_fails "$sha")" -lt "$MAX_DEPLOY_FAILS" ] || return 0
	say "deploying ${sha:0:12}"
	# Its own shell, so that a failing step inside stops the deploy there.
	rc=0
	bash "$0" deploy-now >"$BASE/deploy.log" 2>&1 || rc=$?
	if [ "$rc" -eq 0 ]; then
		echo "$sha" >"$BASE/deployed"
		say "DEPLOYED ${sha:0:12}"
	else
		add_fail deploy_fails "$sha"
		say "DEPLOY FAILED ${sha:0:12} ($(fails deploy_fails "$sha") of $MAX_DEPLOY_FAILS tries): $(tail -1 "$BASE/deploy.log")"
	fi
}

install_here() {
	mkdir -p "$BASE" "$HOME/.config/systemd/user"
	[ "$(readlink -f "$0")" = "$(readlink -f "$BASE/auto-deploy.sh")" ] || cp "$0" "$BASE/auto-deploy.sh"
	chmod +x "$BASE/auto-deploy.sh"
	[ -d "$REPO/.git" ] || git clone -q --branch main "$(git -C "$GATE_REPO" remote get-url origin)" "$REPO"
	[ -f "$BASE/env" ] || cat >"$BASE/env" <<-ENV
		DEPLOY_HOST=localhost
		DEPLOY_USER=$(id -un)
		DEPLOY_PATH=$HOME/www/games/pigeon-simulator
		GODOT_BIN=$HOME/bin/Godot_v4.7.2-stable_linux.x86_64
		WEB_CUSTOM_TEMPLATE=$HOME/godot-build/out/web_nothreads_release.zip
	ENV
	# What main holds today is not a new merge.
	[ -f "$BASE/deployed" ] || git -C "$REPO" ls-remote origin refs/heads/main | cut -f1 >"$BASE/deployed"
	cat >"$HOME/.config/systemd/user/$UNIT.service" <<-UNIT_FILE
		[Unit]
		Description=Gate and deploy pigeon-simulator when main moves

		[Service]
		Type=oneshot
		ExecStart=/usr/bin/env bash %h/auto-deploy/auto-deploy.sh tick
	UNIT_FILE
	cat >"$HOME/.config/systemd/user/$UNIT.timer" <<-UNIT_FILE
		[Unit]
		Description=Look for a new main every minute

		[Timer]
		OnActiveSec=10
		OnUnitInactiveSec=60

		[Install]
		WantedBy=timers.target
	UNIT_FILE
	systemctl --user daemon-reload
	systemctl --user enable -q "$UNIT.timer"
	systemctl --user restart "$UNIT.timer"
	say "installed; deploys start with the first merge after $(cut -c1-12 "$BASE/deployed")"
}

case "${1:-}" in
	install) install_here ;;
	status)
		systemctl --user is-active "$UNIT.timer" | sed 's/^/timer: /' || true
		systemctl --user is-active "$UNIT.service" | sed 's/^activating$/busy/; s/^inactive$/idle/; s/^/now: /' || true
		echo "last deployed: $(state deployed)"
		echo "main:          $(git -C "$REPO" ls-remote origin refs/heads/main | cut -f1)"
		tail -8 "$LOG"
		;;
	off)
		systemctl --user disable -q --now "$UNIT.timer"
		say "turned off"
		;;
	tick) tick ;;
	deploy-now) deploy ;; # only `tick` calls this, after the gate
	*)
		sed -n '2,/^$/s/^## \{0,1\}//p' "$0"
		exit 2
		;;
esac
