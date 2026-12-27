# T-302 — Every Ames landmark is recognizable

- **Status:** done · **Category:** visual-design · **Value (1-5):** 5 · **Risk (1-5):** 3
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

- [ ] Every landmark in the audit has a verdict from its after picture, and none is worse than "recognizable" — **left open on purpose.** Every landmark has a verdict below, but North Grand Mall, Brickstone
      and the smaller Greek houses are still plain: no photograph of them was found. A photograph would close it
- [x] Every kit landmark keeps the shared laws (Gate 1b `landmarks`)
- [x] Heights, plans and colours name their source in the landmark's own file; estimates say so
- [x] Before and after pictures are saved with this ticket
- [x] Gates 1, 1b and 2 green on the box — `box.py gate` on `02cc1d4`, 2026-12-26: 214 checks, 58 fps
- [x] Owner playtest line added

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

**South-east campus (2026-12-24).** Reiman Gardens, Veterinary Medicine, Kildee, Maple-Willow-Larch, Wallace and
Wilson, Frederiksen Court, Martin and Eaton, and Buchanan are kit landmarks.

- The audit credited photographs of Kildee Hall to Veterinary Medicine. Each is built from its own photographs.
- The old conservatory was pinned at the size of its bounding box. `reiman_gardens_dims` keeps the data, the
  butterflies and the plaque; `landmarks` holds the buildings. The plaque hangs on the entrance kiosk.
- Only the 50 ft Penkhus Campanile has a sourced height there.

**West and north campus (2026-12-24).** The power plant, Friley and Helser, Molecular Biology, State Gym and Beyer
with their footbridge, the College of Design, Agronomy and its glasshouses, Howe, Hoover, Black, the Student
Innovation Center, Gerdin, Gilman and Hach, the Armory and Lied are kit landmarks.

- No photograph was found of the Armory or Beyer from the ground: their roofs follow an aerial, their walls are
  estimates. Also estimated: the plant's stack heights, which corner of Hach is glass, and the spot on the lawn of
  the College of Design's blue sculpture.
- A landmark may say `SPANS_ROAD` when it bridges a street; the road check skips it. Three do.

**Around town (2026-12-24).** The East Gateway bridge (new to the game), Hickory Park, Mary Greeley with McFarland
Clinic, and Ames High are kit landmarks. North Grand Mall and the big stores stay plain: no photograph was found.

- The bridge's towers carry AMES in place of the university's name and badges.
- Grey roofs snapped to copper green, the nearest swatch by plain distance. The match now weighs hue over
  brightness, so about 35 campus roofs are grey again.
- `ames_world_api_seam` skips replaced buildings in its tile-crossing scan as well.
- The bridge covers 8 parking stalls: parked cars 8,929, tailgate stalls 3,250.

**The Iowa State Center's parking lots (2026-12-24).** OpenStreetMap lacks the 13 lots between Center Drive and the
stadium, so Hilton and Stephens stood in bare grass. `TRACED_LOTS` in the distiller draws them from the USGS aerial.

- They are drawn whole. The CyTown building site has covered part of the middle block since 2024.
- Lots 639 → 652 (127.03 ha); parked cars 12,639; tailgate stalls 6,960, tents 352, RVs 81, tables 204, flags 50.
- `ames_roof_landable` had picked a box a landmark replaces, and failed from the south-east batch on. It skips
  replaced buildings now. The failure was missed because the rerun script matched no scenario by that name.
- `ames_traffic_calm` wants cars seen standing in 60 of 270 samples. Those samples covered 22 s, about one signal
  cycle, not the 90 s its comment said, so one start phase met no red light (5 of 270). It watches 90 s now at the
  same rate, 240 of 1,080. Twelve runs, six of them on the code before this ticket, gave 712 to 965.

**Brighter town (2026-12-24).** The after pictures showed bright landmarks on dark olive and brown ground, with
black streets and roofs. The USGS aerials show pale concrete streets and roofs of grey, brown, slate and tan.

- `DISTRICT_GROUND` is lighter in the neighborhoods, Campustown and the Lincoln Way strip. Streets are `#78797C`
  and `ROOF_SHINGLES` holds those four roof colours. Every bake count is unchanged.
- Fog, void and plate moved with the ground and still meet without a seam: (124,156,88) from foreground to haze.

**The public library, the Cranford and St. John's (2026-12-24).** The last three landmarks that were still plain
blocks, found while judging the after pictures.

- The library's Douglas front follows the architect's rendering and its 6th Street front a 1954 photograph. No
  photograph of the finished building was found, so the brick behind and the heights are estimates.
- The Cranford follows one 1960s photograph; St. John's three partial ones. Heights are estimates.
- The tile at Lincoln Way and Stanton holds more landmarks, so the most MultiMeshes in a tile is 12, up from 10.

**Welch Avenue's fronts (2026-12-26).** Both sides of the 100 block, the 200 block's bars and the two bars on
Chamberlain and Stanton are kit landmarks, matched to photographs front by front.

- Existing venue signs are kept; new signs carry plain bars. Three sign mounts moved with their walls.
- Two photographs were taken at night, so those reds are estimates. Some rear and upper windows are guesses.
- `r3_cutover_swap_set` excuses a grey stand-in shopfront that a landmark replaces, as it does heroes.
- Street trees still hide part of Cy's and Mickey's from some angles.

**University Towers, The Foundry and the Tribune building (2026-12-26).** Built from photographs and OSM outlines.

- The Tribune's first version read a corner photograph as one flat wall. The outline and a straight-on photograph
  agree on two bays each side of a central door, so it was rebuilt that way.
- Estimates: University Towers' penthouse and mast, The Foundry's storey heights, the Tribune's chimney and wings.

**Second pass on the nine landmarks both reviewers missed (2026-12-26).** Rebuilt closer to their photographs: the
Reiman campanile and its garden, Lied, Gerdin, State Gym, the Armory, Maple-Willow-Larch, the East Gateway bridge,
Hilton's south front and the Hansen Center. Their shots now look from the side a visitor sees.

- No ground photograph of the Armory was found; its span follows Day's written account and its roof an
  aerial. The rise and the rust shade are estimates.
- State Gym's windows and end parapets follow two photographs of 1913. Pier spacings are read off photographs.
- Mapped trees still hide part of State Gym's north side and Lied's doors.
- Blind-tested again on 2026-12-26: see the third naming test below.

**Eight chapter houses (2026-12-26).** Delta Upsilon, Theta Delta Chi (the Colonials Club), Phi Gamma Delta, Kappa
Kappa Gamma, Alpha Gamma Rho, Sigma Phi Epsilon, Iowa House and Beta Theta Pi, with their names left off.

- Checked side by side with their photographs. Phi Gamma Delta, Iowa House and Sigma Phi Epsilon were rebuilt after
  that check: a one-storey porch, two broad gables round a corner, and a low gabled block.
- Each has photographs of one or two sides. The other sides and all heights are estimates.
- The other chapter houses keep their generic outlines.

**University Village (2026-12-26).** Seventy-three rows in five kit landmarks, in one shared dress: a brick storey
under a near-vertical grey shingle wall with a white-framed slot between units, a dark fascia and grey board fences.

- Checked against the one photograph, a row in daylight: two storeys, the eave at 3.0 m, the shingle wall a fifth
  taller than the brick, a 0.7 m slot and a 3.2 m panel every 3.9 m. The spec's 7.5 m top reads taller than the
  photograph: 7.1 m.
- Each row stands on the least rectangle of its OSM outline; one L is two rows. The untagged block at 1730 Stotts
  Road, a carport and a shed stay as they were.
- No photograph shows the back of a row, the roof behind the shingle wall, or which face is the street. The back gets
  the same wall without slots, the roof a low ridge, and each fence goes towards the nearest village street that runs
  parallel to its row.

**Mary Greeley's entrance, Ames High's grounds and the park bridges (2026-12-26).** New landmarks off OSM outlines,
photographs and aerials; then placed again, because the aerials the first pass measured from were squashed north-south
by 1.343 (`aerial.py` sized its exports in metres). Every position and north-south size below is from
`aerial_true.py`, with OSM's outlines lined up on the picture first.

- Checked against the photographs and the true aerials from above: Mary Greeley's atrium has four storeys, white
  mullions, stone piers and its eyebrow; the bed tower six storeys and a plant room. Ames High's track is a
  regulation eight-lane ring round OSM's pitch, with the home stand on one straight and the roofed stand over the
  other. Both truss bridges have the rust-red X braces of their photographs. Ada Hayden's pier is a timber T with
  grey rails, standing in the water off the shoreline the game draws.
- **Mary Greeley.** The atrium is a shallow bow of 57 m whose east end curves into the bed tower: arc centre
  (3178.7, −1126.3), radius 82.6 m, from the drum at (3157, −1053.3) to the bed tower's south face at z −1056. It
  was a quarter-round of radius 21.7 m centred (3186, −1077). The bed tower moved from z −1094..−1062 to
  −1088..−1056 (x 3222..3246); the drum from (3163.5, −1064) to (3157, −1053.3); the entrance block's south face
  from z −1061 to −1058.5; the skywalk now runs from the drum to the ramp, z −1045.7..−1024.7. The trellis shrank
  from 48 × 11 m at x 3108..3156 to 23 × 14 m at x 3116..3139 and is a thin pale glass trellis on slim ribs that run
  past its edge, with a short dark sign: the full black fascia was not in the photographs. Lots: the west lot
  z −1163..−1040 → −1292..−1020, the north lots z −1263..−1167 → −1305..−1170, the drive z −1062..−1036 →
  −1058.5..−1026, the Duff strip z −1132..−1062 → −1180..−1046. The landmark replaces the two plain boxes at the
  skywalk's landing too, and says `SPANS_ROAD` for the old line of 11th Street.
- **Ames High.** The stadium is centred on OSM's pitch way 199421736 at (1289.6, −1781.9), turned 19.75 degrees,
  outer radius 45.5 m, straights 92 m. It was centred (1284.8, −1785.9), turned 14.5 degrees, radius 33.6 m, round a
  narrow field. OSM's pitch was right all along: the first pass put it 40 m south because of the squash. The
  striped lawn west of the drive (x 1194..1312, z −2066..−1994) is the old school's site; the old building is
  demolished and OSM does not hold it, so only the lawn is drawn. The lot by 20th Street is x 1194..1322,
  z −2101..−2066. The two sheds by the track (ways 1089111016 and 1089111013) are plain pale ticket booths.
- **Ada Hayden and Brookside.** The pier's head runs x 1958..1978 from the shoreline to z −5455.5, with a wing
  along the shore each side. Its first placing stood on the notch OSM traces as land round the real dock. The trail
  bridge (way 44802047), Brookside's footbridge (way 55875392) and the rail abutments at the creek crossing
  (1778.7, −467.3) were placed from OSM and the pack, and the true aerials confirm them.
- No court is mapped or visible at the school; the basketball pitch 470 m south-east is the elementary school's.
- The woods (T-312) stood on the true stadium: three clumps under the south-east stand and its roof, two of them on
  the running track, and `woods_where_mapped` failed. The distiller now keeps clumps off the stadium as it does off a
  mapped pitch (`AMES_HIGH_STADIUM` in `build_landcover`: the track's ring grown by the stands' reach and the
  clearance). Regenerated, not edited: 11 clumps fewer, 7657 → 7646, none added; pack and pack cache re-distilled.
- Estimates: every height; the atrium's arc; the stands; the pier's post spacing; the rail abutments, which stand
  only knee-high because the line is flat in the game.
- `r5_cutover_ledger` re-measured: crumb_spots 31402 → 31400, mm_nodes 2045 → 2040, instances 76661 → 76649,
  buffer_bytes 11811472 → 11811096, cruise draws 882 → 881; the reason beside each pin. `chunk_records.bin`
  rebaked: 1033184 bytes, 398 tiles, since the two sheds' tiles now hold no box.

## Verdicts

Judged by the builder from [the before and after pictures](../references/t-302-landmarks/) (`before-after-*.jpg`,
`after-only-*.jpg`), against the audit's photographs. **Named** means the shape alone names it; **reads** means its
real outline, colour and windows are there but a stranger to Ames would need the setting.

| Area | Named | Reads | Still plain |
| ---- | ----- | ----- | ----------- |
| Central campus | Campanile, Central Campus, Beardshear, Curtiss, MacKay, Catt, Marston, Morrill, Farm House, Marston Water Tower | Carver, Pearson, Ross, Heady | |
| Union and library | Memorial Union, Fountain of the Four Seasons, Parks Library, Lake LaVerne | | |
| West and north campus | campus power plant, Friley, Helser, College of Design, Molecular Biology, Student Innovation Center | State Gym, Beyer, Agronomy, Howe, Hoover, Black, Gerdin, Gilman, Hach, Lied, Armory | |
| South-east campus | Reiman Gardens, Maple-Willow-Larch, Wallace and Wilson, Frederiksen Court | Vet Med, Kildee, Hansen, Martin, Eaton, Buchanan, Arboretum, eight Greek houses, University Village | the other Greek houses |
| Iowa State Center | Jack Trice, Hilton, Stephens, Scheman, Fisher, football complex, East Gateway bridge, the lots | | |
| Campustown | Welch Avenue, University Towers, The Foundry, clock tower, Fire Station 2, Legacy Tower, 23 Twenty, Cyclone Plaza, the Cranford, St. John's | Kingland, The Edge, Memorial Lutheran | Brickstone |
| Downtown | Main Street, Sheldon-Munn, City Hall, Municipal Building, Masonic Temple, Methodist church, depot, Bandshell, power plant, public library, Tribune building | | |
| Around town | water towers, Hickory Park, Ames High, Ada Hayden, Mary Greeley | McFarland, Brookside, South Duff stores | North Grand Mall |

- The plain ones have their true outlines, heights and windows, but no photograph of them was found.
- The grain elevators stay: T-195 put them there on purpose. Downtown's real one came down in 1979.
- Owner's decisions (2026-12-26): a little whimsy is welcome and the town need not match 1:1. The grain elevators
  stay, the Iowa State Center lots stay whole with no building sites drawn, and plain "AMES" lettering is fine. The airport is left out.
- **Blind naming test (2026-12-26).** Two AI reviewers named 54 unlabelled pictures. On first guesses, marked
  against the key, GLM-5.4 got 28 and GLM-5.3-Flash 21; 29 were named by at least one. Neither knows Ames well:
  both took Curtiss for Beardshear, though it matches its photographs. Missed by both and worth a second pass: the
  Reiman Gardens tower, Lied, the Armory, Gerdin, State Gym, Maple-Willow-Larch, Hansen, Hilton's south front and
  the East Gateway bridge. Both also saw landmarks standing on blank lawn, and trees in the road (T-311).
- **Third naming test (2026-12-26).** 72 pictures, half to each of two reviewers. First guesses named 34; looking at
  photographs afterwards raised that to 42. On the 54 pictures used before, about 26 were named against 28: **no
  measurable gain** from the second pass by this test. The reviewers are not locals and again took Curtiss for
  Beardshear, so it measures fame as much as likeness. Somebody who knows Ames is the real judge (`PLAYTEST.md`).
  Every fault they claimed was looked at and none was real, bar one: updrafts seen from far off read as pale dots.

## Two Main Street pubs (2026-12-26)

- **Whiskey River** follows a photograph of its front: orange-red brick, dark window frames and shop
  front, no awnings, and the tall round-topped black blade with the name in red capitals. The plain
  bar blade hung across the flat name sign; the new one closes over it and the sign sits on the board
  above the glass, which the real front does not have. The pointing hand and Roman numerals are left
  out. `main_street_fabric` now checks the top of both bar blades, this one at 9.41 m.
- **London Underground** gets the same dark front with its name on the board. **Unproven:** no
  photograph of its front was found; the survey's "below street level" is also unconfirmed.
