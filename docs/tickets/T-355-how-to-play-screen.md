# T-355 — One screen that says what to do and what the buttons are

- **Status:** done (phone look in PLAYTEST.md) · **Category:** ui-ux · **Value (1-5):** 4 · **Risk (1-5):** 1
- **Depends on:** T-119 (touch controls), T-152, T-339, T-354
- **Refs:** `scripts/how_to_play.gd`, `scenes/how_to_play.tscn`, `MainGame._on_play_requested()`,
  `TouchControls.control_rects()`, `Game.mark_how_to_play_seen()`

## Why

The owner asked for a one-screen tutorial for new players: the goal is to splat the U of I fans, and
these are the controls. The title had this only as small lines along the bottom.

## What

- The first Fly press opens the screen over the paused town; the next press flies. It opens by
  itself once per player, and "How to play" on the title brings it back. Esc goes back to the title.
- With a keyboard the card lists the keys, with a line for a controller.
- On a phone the real stick, FLAP, POOP, Map and Pause are on screen, each ringed, with a line to a
  short note. The notes read the controls' live positions, so they follow the notch and the
  phone's orientation.
- The "seen" mark is saved by itself, never with the audio settings: saving those would store the
  boot's mute as the player's choice.
- Pilot sessions start with it marked as seen, so one Space press still starts a run.

## Acceptance criteria

- [x] The first Fly shows the screen, the next press flies, and it does not come back by itself
      (`how_to_play_before_first_flight`)
- [x] "How to play" on the title reopens it and Esc returns to the title without opening the pause
      menu (same scenario)
- [x] A phone reads no key names and a keyboard reads them all (same scenario)
- [x] On a phone every line ends on its control, and no text leaves the screen or covers another
      note, at 16:9, at phone width, and upright (same scenario)
- [x] Seen in a browser at laptop size and phone size, landscape and upright

## Evidence

- Testing site in Chromium at 1366×768 and at iPhone 13 size, landscape and upright: the screen opens
  on the first Fly, and after a reload Fly goes straight to the town.
- The first browser look showed a band of empty card under the Fly button: the card was sized before
  its text had wrapped. The scenario now checks the card's height; it failed on that build.
- The browser stores the "seen" mark a moment late, like the other settings. With three browsers
  sharing the box one upright run reloaded 2.5 s after the first flight and saw the screen again; two
  runs alone did not. A player who closes the tab that fast reads the screen once more.
- The first gate failed: the file that holds the mark had no audio section, and loading it reset the
  ambience to full volume. Loading now leaves the mix alone unless the file holds audio choices.
- Unproven: a real iPhone.
