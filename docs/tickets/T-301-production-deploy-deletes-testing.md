# T-301 — A production deploy deletes the testing site

- **Status:** done · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** —
- **Refs:** `tools/deploy-web.sh` · T-212 (testing site) · T-276 (production deploy)

## Why

1. The testing site is `testing/` inside the production folder, and the publish step runs
   `rsync --delete`. A production build has no `testing/`, so the first production deploy since
   testing went up would have removed it.
2. The script's final check always failed from the owner's PC. It pinned the request to the
   address `nslookup` gives, which inside the home network is the router. Each failure also
   reloaded the web server the owner's other sites share.

## What

1. Protect `testing/` from the delete, as `chunks/` already is.
2. Check over the machine's own route first, which reads the hosts file. Keep the pinned
   address as the second try, for a stale local DNS answer.

## Acceptance criteria

- [x] A production publish keeps `testing/` and still removes files the new build dropped
- [x] The final check passes from the owner's PC, for testing and for production
- [x] The final check still passes by the pinned address when the machine's own lookup fails
- [x] The final check still fails on a page that is missing

## Record (2026-12-24)

- `publish()` ran on the box against scratch folders: the old script deleted `testing/`; the new
  one kept it, replaced `index.html`, removed a leftover file and kept earlier chunks.
- `verify()` ran from the owner's PC against the live site, with the web server reload stubbed.
  The old one failed on a healthy site; the new one gave the four results above.
- The PC's hosts file sends `games.matthews.mx` to the box. Without that line both routes reach
  the router and the check fails as before.
- **Unproven:** a whole production deploy. That is T-276.
