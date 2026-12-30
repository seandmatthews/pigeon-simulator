# T-352 — The game cannot start in WebKit: its data file is labelled as an archive

- **Status:** doing · **Category:** platform · **Value (1-5):** 5 · **Risk (1-5):** 1
- **Depends on:** T-349 (which caused it)
- **Refs:** `tools/deploy-web.sh` (`publish`, `check_labels`)

## Why

On 2026-12-30 the live page stopped at "warming up the city…" in WebKit, Safari's engine, with
`Cannot open resource pack 'index.pck'`. T-349 had begun publishing a ready-made `index.pck.gz`.
Caddy knows no type for `.pck`, guesses from the bytes, and labels the copy `application/x-gzip`.
WebKit takes that as an archive to be kept packed, so the engine gets gzip bytes instead of the game.
Chromium unpacks it anyway, and newer browsers ask for zstd, which is labelled correctly.

## What

1. Publish no `index.pck.gz`. Caddy compresses that one file as it sends it, with the right label.
2. After every deploy, fetch `index.wasm` and `index.pck` in each encoding and fail if one is
   labelled as an archive.

## Acceptance criteria

- [ ] WebKit (Playwright, Linux) starts the deployed testing build
- [ ] The deploy check fails on the old production labels and passes on the new ones
- [ ] A real iPhone starts the game — owner, in `docs/PLAYTEST.md`

## Record (2026-12-30)

Pending: the testing deploy.
