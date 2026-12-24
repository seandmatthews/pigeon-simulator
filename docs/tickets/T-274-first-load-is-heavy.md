# T-274 — The first web load is several times over its budget

- **Status:** proposed (server step is the owner's) · **Category:** platform · **Value (1-5):** 4 · **Risk (1-5):** 2
- **Depends on:** T-228, T-269
- **Refs:** adversarial review 2026-12-23 · T-228 (target: 15 MiB) · T-269 (compression hand-off)

## Why

`index.wasm` is 39.5 MB and is served uncompressed; the pack adds 7.8 MB before any map
chunks. T-228's target was 15 MiB in total. On a phone connection that is most of a minute
looking at a loading screen.

## What

1. **Owner:** turn on `encode zstd br gzip` for the games site in Caddy on the box. T-269
   estimated about 12 MB after this.
2. Check that chunk JSON is compressed too, and record real transfer sizes.
3. **Owner:** in the same Caddy block, serve `chunks/*` with `Cache-Control: public,
   max-age=31536000, immutable` (their names change with their content since T-271) and
   `index.html` with `no-cache`.
4. If it is still over budget, build a custom web template without unused engine modules.

## Acceptance criteria

- [ ] Bytes transferred until the title screen, and until flying, are measured on the testing site and recorded here
- [ ] The total until flying is at most 15 MiB, or the owner accepts a new number here
- [ ] `tools/deploy-web.sh` warns when `index.wasm` comes back uncompressed

## Verification

`curl -H 'Accept-Encoding: br, gzip' -sI` on each file, and a cold-cache browser load.
