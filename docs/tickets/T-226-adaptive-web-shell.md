# T-226 — The adaptive shell: the site knows phone from desktop and serves each the right build

- **Status:** proposed · **Category:** platform · **Value (1-5):** 4 ·
  **Risk (1-5):** 2
- **Depends on:** T-223 (the spike — its §3 proved detection, its §5 priced
  the levers this ticket lands) · T-224 for the slim build's bird (the shell
  split itself does not wait on it)
- **Refs:** T-223 §3 (the probe evidence + screenshots) · T-129/T-131 (the
  loader shell, the handoff seam) · T-119/T-130 (touch controls —
  touchscreen-driven already) · T-212 (the testing deploy wire)

## Why

T-223 §3 answered the owner's question with a live probe: the loader shell
can classify the visitor before `engine.startGame()` runs — desktop probe
classified desktop, simulated phone signals classified phone — so the site
can fetch the RIGHT build for the device (slim for phones once T-224's diet
lands; full for desktop) and pass the class into the engine. This ticket
lands that decision. The census also showed the export ships ~2–3.6 MiB of
test-suite content (sim_test.gdc + probes) no player needs — the same
export-preset pass excludes it.

## What

1. **Shell detection** (capability-first, per the T-223 probe rule): coarse
   pointer first, `maxTouchPoints` corroborates, narrow viewport as fallback;
   a desktop with a touchscreen stays desktop. The shell logs the class in
   the loader sub-line only in debug (`?dev=1`), never in the player-facing
   loader.
2. **Build choice**: the shell fetches `index.*` from the current path (full)
   or the slim variant path (a second export output directory —
   `pigeon-simulator/slim/` — served by the same vhost, no Caddyfile change).
   Desktop browsers get today's build; phones get the slim one. Until T-224
   lands, slim == full (the split is a copy), so this ticket can land
   before the diet without serving a broken phone build.
3. **The engine seam**: shell sets `window.pigeonDeviceClass` + appends
   `?device=phone|desktop`; the game reads it via `JavaScriptBridge.eval`
   once at boot (the three existing eval sites are the pattern) and stashes
   it on `Game` (an int enum beside `web_override` — the T-126 seam family).
   In-engine consumers stay out of scope here except one: expose it for the
   touch-UI default (which already works off `DisplayServer.is_touchscreen_available()`
   and stays untouched).
4. **Export excludes**: the Web preset gains exclude_filter entries for
   `tests/*` dev content (verify nothing game-side references the excluded
   paths — Gate 1/1b/2 all run from source, not the export).
5. **Preset hygiene**: both variants live in `export_presets.cfg` as two Web
   presets (full + slim) so `deploy-web.sh` (or its successor leg) can build
   each; the deploy script change is in-scope (it already reads
   `DEPLOY_ENV_FILE`).

## Acceptance criteria (proposed)

- [ ] The shell classifies the visitor capability-first (probe rule) and
      fetches the matching build path; a desktop visit and a
      phone-emulated visit each fetch their variant (browser-verified on the
      testing deploy)
- [ ] The engine reads `deviceClass` at boot into `Game`; the value is
      visible to pilot/`call` inspection; desktop and forced-web sims pin it
      both ways (a new Gate 1b row in the `web_*` family)
- [ ] The slim variant path serves on the testing deploy and boots (the
      slim/full split proven with an identical-copy build before T-224 lands)
- [ ] The web export no longer ships the test suite (census re-run shows the
      sim_test/probe entries gone; Gate 1b still green from source)
- [ ] T-223 §1's on-device check rides here if T-224 hasn't landed yet: one
      real phone (or WebGL S3TC-less emulation) visit to the testing deploy,
      the bird's texture state recorded (expected broken pre-T-224 — the
      record turns the spike's defect from high-probability to confirmed)
- [ ] Full Gate 1b green; Gate 2 ok=true
- [ ] Gate 3 (owner): a visit from their phone shows the right build fetched
      and the game booting

## Verification (proposed)

Gate 1b — new `web_device_class` row (shell seam + Game enum pinned both
ways, the T-126 pattern). The browser-side fetch checks are the browser-verb
evidence recorded in-ticket. Gate 3 the owner's phone visit.
