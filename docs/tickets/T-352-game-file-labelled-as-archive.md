# T-352 — The game cannot start in WebKit: its data file is labelled as an archive

- **Status:** done (iPhone check in PLAYTEST.md) · **Category:** platform · **Value (1-5):** 5 · **Risk (1-5):** 1
- **Depends on:** T-349 (which caused it)
- **Refs:** `tools/deploy-web.sh` (`publish`, `check_labels`)

## Why

On 2026-12-30 the live page stopped at "warming up the city…" in WebKit, Safari's engine. Two faults,
one behind the other, both hidden in browsers that take zstd (Chrome, newer Firefox):

- **The game file.** T-349 had begun publishing a ready-made `index.pck.gz`. Caddy knows no type for
  `.pck`, guesses from the bytes, and labels the copy `application/x-gzip`. WebKit takes that as an
  archive to be kept packed, and the engine says `Cannot open resource pack 'index.pck'`.
- **The map chunks.** A browser unpacks a gzip answer but keeps the `Content-Encoding: gzip` label.
  Godot's `HTTPRequest` then unpacks it again and fails (`result 8`). No chunk ever arrives and the
  page says "The town didn't load." This hits any browser that is sent gzip, not only Safari.

## What

1. Publish no `index.pck.gz`. Caddy compresses that one file as it sends it, with the right label.
2. After every deploy, fetch `index.wasm` and `index.pck` in each encoding and fail if one is
   labelled as an archive.
3. The chunk downloader no longer unpacks anything itself (`accept_gzip = false`).

## Acceptance criteria

- [x] WebKit (Playwright, Linux) loads the testing build, starts a run and flies
- [x] The deploy check fails on the old production labels and passes on the new ones
- [x] `chunk_download_failures` serves chunks already unpacked but labelled gzip; it fails without the fix
- [ ] A real iPhone starts the game — unproven here; owner line in `docs/PLAYTEST.md`

## Record (2026-12-30)

- WebKit on the testing build: title in 27 s and 8 fps with no graphics card, so it says nothing
  about speed on a real device.
- Check on the old production build: `index.pck is served as an archive with Accept-Encoding: gzip`.
- Playwright's WebKit does not use Apple's network code. Whether real Safari kept the game file packed
  is not known; the second fault does not depend on that.
