# T-347 — The map shows dots on a blank plate

- **Status:** done (owner look in PLAYTEST.md)
- **Category:** ui-ux
- **Priority:** Value 4 / Risk 2
- **Depends on:** T-221, T-262, T-309

## Problem

Owner pick (2026-12-29) from a playthrough's list of improvements. The map had no streets,
lakes or legend, so nothing on it could be matched to the view. Names stood a line above
their dots and piled up over Campustown.

## What

Under the existing dots and elder parks: parks, water, creeks, streets by class, US 30, the
stadium lots and the streets people gather on, as one triangle list built once per map size.
Live updrafts as rings, re-read twice a second. A legend beside the town. Names take the
nearest clear place to their dot, never over a dot or another name, with a line back when
they end up away from it. The survey shapes are copied at boot, because the web build frees
those layers afterwards.

DESIGN's rule stands: no bread, no person, no objective on the map.

## Acceptance criteria

- [x] Streets, water, parks, stadium lots, crowd streets and US 30 are drawn
- [x] Live updrafts are drawn and follow the real columns
- [x] A legend names every symbol and covers no name
- [x] No name covers a dot, another name, or the legend; every name is drawn
- [x] Closed, the map still costs nothing; open, a parked bird redraws nothing (T-221's pins, unchanged)

## Evidence

- Gate 1b scenario `pigeon_map_shows_the_town`: about 13,900 triangles in one draw, 18 names,
  12 updrafts. It fails when dots stop counting as obstacles.
- Pilot screenshot at 1280 × 720, desktop. Not looked at on a phone or in a browser.
