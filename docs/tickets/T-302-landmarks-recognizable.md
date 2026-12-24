# T-302 — Every Ames landmark is recognizable

- **Status:** doing · **Category:** visual-design · **Value (1-5):** 5 · **Risk (1-5):** 3
- **Depends on:** T-280, T-303, T-304
- **Refs:** owner 2026-12-24: "absolutely all landmarks should be easily recognizable", "a brighter and slightly more whimsical match"

## Why

Someone who knows Ames should name each landmark at a glance. An audit against real photographs
found many that are a plain box, turned the wrong way, or the wrong colour.

## What

- `tests/tools/landmark_shots.tscn`: fixed cameras, so before and after are the same view.
- `scripts/landmarks/`: one short file per landmark, drawn with `LandmarkKit` (walls with windows,
  roofs, drums, domes, vaults, beams, plazas). The kit adds the colliders, the places to stand and
  the crumb, and costs two draws a landmark. `hansen_ag.gd` is the worked example.
- Landmarks the audit called wrong or weak are rebuilt from sourced plans and photographs. Those
  that already read keep their builder.

## Acceptance criteria

- [ ] Every landmark in the audit has a verdict from its after picture, and none is worse than "recognizable"
- [ ] Every kit landmark keeps the shared laws (Gate 1b `landmarks`)
- [ ] Heights, plans and colours name their source in the landmark's own file; estimates say so
- [ ] Before and after pictures are saved with this ticket
- [ ] Gates 1, 1b and 2 green on the box
- [ ] Owner playtest line added

## Record

**Central campus, the Memorial Union and Parks Library (2026-12-24).** Campanile, Beardshear, Curtiss, MacKay,
Catt, Marston, Morrill, Farm House, Memorial Union, Parks Library, the Fountain of the Four Seasons and the
lawn flagpole are kit landmarks now. Their old box builders and the four scenarios that pinned those boxes are
gone; `landmarks` checks the replacements.

- The Campanile's roof is a real pyramid with a 1.4 m gilt tip. `ames_placeholder_landable` therefore drops the
  bird from 0.8 m, not 3 m: a longer drop glides off the smaller perch.
- Shaded walls read cold grey, so the ambient light is neutral and stronger and the sun a little weaker. Sunlit
  colours still match their hex on both renderers, shadows on and off (`colour_check`, 0 failures).
- `ground_height` files the polygon records in a grid. Walking the whole list made the survival slice 1.7 s.

**Stadium and Iowa State Center (2026-12-24).** Jack Trice, the football buildings north-west of it, Hilton,
Stephens, Scheman and Fisher are kit landmarks. `stadium_complex_dims` pinned the old boxes, so only its stall-line
check remains, as `tailgate_lots`.

- OSM way 42501390 is still named for the Jacobson building. The architect's before and after aerials show that
  building gone, a plaza in its place, and the way's outline on the north club. The club and plaza are built.
- The real seats, end zones and scoreboard carry the university's marks. Ours read AMES, IOWA and JACK TRICE.
- The stadium's south steps cover 26 stalls: parked cars 8,937, tents 192, RVs 47, tables 107.

**Campustown (2026-12-24).** The clock tower, Fire Station 2, the petrol canopy, Welch Avenue's lampposts and
banners, Legacy Tower, Cyclone Plaza, 23 Twenty Lincoln, The Edge and Memorial Lutheran's spire are built.

- The spire is an estimate: no photograph of it was found.
- The petrol station carries no brand name.
- `ames_world_api_seam` read the tallest box of one tile, and that box is now a landmark. It reads the tallest box
  still drawn. One tile holds three landmarks, so the most MultiMeshes in a tile is 10, up from 8.

**Downtown (2026-12-24).** Main Street from Clark to Duff, the Sheldon-Munn, City Hall, the old Municipal Building
and the Masonic Temple, the Methodist church, the depot, the Bandshell and the city power plant are kit landmarks.

- Main Street's fronts are matched to photographs block by block. Fronts no photograph showed carry a plain brick
  front in the street's own colours. Trademarked shop names are not written.
- `downtown_heroes` pinned the old boxes, so only its dress recount remains, as `main_street_fabric`. Its floor of
  40 baked cornices is gone: the new fronts bring their own. The depot leg left `rail_dressing_pins` too.
- The power plant's second stack is placed and coloured by eye. The public library stands as it was: no photograph
  of its outside was found.
- `chunk_records.bin` lists 12 shopfronts, down from 48, because the replaced shops no longer dress from the bake.
