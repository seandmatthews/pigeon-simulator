# QA pass 2026-12-04 — evidence index

Screenshots behind the QA-pass tickets (T-230 onward) and the T-218 QA addendum,
captured 2026-12-04 on branch `ames/campaign` at `fc9887e` through the pilot harness:
hidden, muted sessions of the game run from source, 1280×720 frames. Contact sheets
are labelled grids of single frames; zooms are 2× crops.

Coordinates are metres, +X east, −Z north (origin Lincoln Way × Welch Road). The last
column is a teleport that re-takes the view: `x,y,z,yaw_deg`, yaw 0 = north, 90 = west,
180 = south, −90 = east. After a teleport the bird glides forward ~13 m/s and drops
~7 m per 0.9 s, so grab within half a second for street-level frames.

```bash
cd <repo>
python tests/tools/pilot.py start --session <your-unique-id> --images 0.5   # never pass --sound
python tests/tools/pilot.py wait --session <id> --scene Menu --timeout 90
python tests/tools/pilot.py send --session <id> '{"key":"Space","frames":2}'
python tests/tools/pilot.py wait --session <id> --scene Main --timeout 180
python tests/tools/pilot.py send --session <id> '{"dev":"hunger_lock"}'        # the bird cannot starve mid-tour
python tests/tools/pilot.py send --session <id> '{"dev":"teleport","x":3382,"y":6,"z":1386,"yaw_deg":180}'
python tests/tools/pilot.py shot --session <id>                                # or read .captures/session_<id>/f*.png
python tests/tools/pilot.py stop --session <id>
```

| Image | Shows | Where (x, z) | Re-take from (x, y, z, yaw) |
| ----- | ----- | ------------ | --------------------------- |
| [`menu-title-settings-overlap.jpg`](menu-title-settings-overlap.jpg) | Title screen with Settings open: the translucent panel is drawn over the title, tagline and buttons. | title screen | `boot to the menu, click Settings (or send the Down/Enter keys)` |
| [`menu-title-credits-overlap.jpg`](menu-title-credits-overlap.jpg) | Title screen with Credits open: the same overlap. | title screen | `click Credits` |
| [`menu-pause-settings-overlap.jpg`](menu-pause-settings-overlap.jpg) | In a run: Esc, then Settings. The settings panel is drawn over the still-visible pause menu; labels collide. | pause menu | `in a run: key Escape, then activate Settings` |
| [`hud-pause-ground-hint.jpg`](hud-pause-ground-hint.jpg) | Pause menu: the "Ground:" hint line is as wide as the panel and touches both borders. | pause menu | `in a run: key Escape` |
| [`menu-title-settings-after.jpg`](menu-title-settings-after.jpg) | **After T-230**: Settings on the title — the title layer is hidden, the panel is opaque with padding, Back holds focus. | title screen | `Down, Enter` |
| [`menu-title-credits-after.jpg`](menu-title-credits-after.jpg) | **After T-230**: Credits on the title — the same. | title screen | `Down, Down, Enter` |
| [`menu-title-space-with-credits-after.jpg`](menu-title-space-with-credits-after.jpg) | **After T-230**: one Space with Credits open closed the credits and started nothing — focus is back on the Credits button. | title screen | `from Credits: key Space` |
| [`menu-pause-menu-after.jpg`](menu-pause-menu-after.jpg) | **After T-230**: the pause menu with padding — the "Ground:" line sits inside the panel. | pause menu | `in a run: key Escape` |
| [`menu-pause-settings-after.jpg`](menu-pause-settings-after.jpg) | **After T-230**: pause → Settings — the button column is hidden, the panel stands alone over the dim. | pause menu | `pilot call verb: /root/Main/PauseMenu _on_settings_pressed` |
| [`south-spine-s16-street.jpg`](south-spine-s16-street.jpg) | University Blvd x South 16th area: plain streets, no corner paint or street blades. Also shows the HUD's bare "F" glyph right of the hint line. | (1352, 1252) | `1340,10,1215,180` |
| [`roofs-ames-high-orbit.jpg`](roofs-ames-high-orbit.jpg) | Ames High School: a white slab under a ~38 m dark gable (four views around the building). | (1429, -1944) | `1429,60,-2030,180` |
| [`roofs-ames-high-fabric.jpg`](roofs-ames-high-fabric.jpg) | Ames High's dark pyramid among the north-Ames houses; the pigeon over one roof slope. | (1429, -1944) | `1429,40,-1880,0` |
| [`roofs-vet-med-cluster.jpg`](roofs-vet-med-cluster.jpg) | Veterinary Medicine / Lloyd: dark tents over the complex. | (1500, 1850) | `1500,120,1700,180` |
| [`roofs-cyride.jpg`](roofs-cyride.jpg) | CyRide: a giant dark gable on bare grass. | (1236, -571) | `1236,70,-480,180` |
| [`roofs-dark-fabric.jpg`](roofs-dark-fabric.jpg) | North-Ames fabric from the air: near-black roof slopes and few trees. | north Ames | `1400,160,-2400,180` |
| [`roofs-ames-high-after.jpg`](roofs-ames-high-after.jpg) | **After T-231**: Ames High — the white slab, no tent. | (1429, -1944) | `1429,60,-2030,180` |
| [`roofs-vet-med-after.jpg`](roofs-vet-med-after.jpg) | **After T-231**: the Vet Med complex — flat slabs. | (1500, 1850) | `1500,120,1700,180` |
| [`roofs-cyride-after.jpg`](roofs-cyride-after.jpg) | **After T-231**: CyRide — flat. (That slab stood on the building's own bus yard; T-241 replaced box and slab with the true outline.) | (1236, -571) | `1236,45,-545,180` |
| [`cyride-yard-before-after.jpg`](cyride-yard-before-after.jpg) | **Before / after T-241**, 2-up: the bay doors from 22 m over the yard then — the bounding box and its parapet slab standing on the yard, no buses, no stalls — and now: the L's true outline, twelve buses parked in rows across the yard (the nearest row 13–27 m off the walls), the lot cars around them. | (1236, -571) | `1272,22,-634,147.4` |
| [`cyride-overview-before-after.jpg`](cyride-overview-before-after.jpg) | **Before / after T-241**, 2-up: from 150 m looking south (the bbox square becomes the L opening onto its yard) and from the yard's east corner at 13 m. The yard is still lawn — lot asphalt is T-249. | (1236, -571) | `1250,150,-790,180` · `1298,13,-646,137.3` |
| [`roofs-dark-fabric-after.jpg`](roofs-dark-fabric-after.jpg) | **After T-231**: the same fabric vantage — the houses keep their gables; only the wide boxes went flat. | north Ames | `1400,160,-2400,180` |
| [`roofs-gate-14m-300sqm-flattens-fabric.jpg`](roofs-gate-14m-300sqm-flattens-fabric.jpg) | **The rejected first cut** (T-231): the same vantage with the ticket's literal 14 m / 300 m² gate — every roof flat, the subdivisions included. Not shipped. | north Ames | `1400,160,-2400,180` |
| [`roofs-lloyd-road-under-roof.jpg`](roofs-lloyd-road-under-roof.jpg) | Cars on South Riverside Drive pass under the Lloyd gable's east eave; the pale roof at left shows concentric-ring dither. | (1615, 1965) | `1640,12,1935,90` |
| [`mu-roof-black.jpg`](mu-roof-black.jpg) | Memorial Union: a solid-black roof with black boxes on it. | (363, -98) | `363,40,-170,180` |
| [`mu-roof-black-west.jpg`](mu-roof-black-west.jpg) | The MU roof seen from the west reviewer's run. | (363, -98) | `280,30,-98,-90` |
| [`reiman-conservatory-gabled-boxes.jpg`](reiman-conservatory-gabled-boxes.jpg) | A grey gabled box stands inside the conservatory's blue-glass volume (Mahlstede Center / Butterfly Wing massings). | (975, 1245) | `975,9,1205,180` |
| [`crossbuck-24th-st-no-rails.jpg`](crossbuck-24th-st-no-rails.jpg) | Two white crossbucks on 24th Street with no track under them. | (1277, -2527) | `1277,6,-2545,180` |
| [`north-no-rail-corridor.jpg`](north-no-rail-corridor.jpg) | North Ames from the air: no rail corridor anywhere for the "Jewell Subdivision" crossings. | (1300, -2500) | `1300,140,-2700,180` |
| [`crossbuck-24th-st-with-rails.jpg`](crossbuck-24th-st-with-rails.jpg) | **After T-232** (captured on the T-232 change): the 24th Street vantage — ballast and the tie stripe run up to the crossbucks, gap over the road's asphalt, and continue beyond. | (1277, -2527) | `1277,6,-2545,180` |
| [`north-rail-corridor.jpg`](north-rail-corridor.jpg) | **After T-232**: the same north-Ames vantage — the branch's ballast runs across the frame. | (1300, -2500) | `1300,140,-2700,180` |
| [`jewell-branch-from-the-air.jpg`](jewell-branch-from-the-air.jpg) | **After T-232**: the branch from 330 m — one continuous track across north Ames to the horizon. | (900, -3300) | `900,330,-3300,-126` |
| [`jewell-crossings-near.jpg`](jewell-crossings-near.jpg) | **After T-232**, 2×2: along-track low views through the 9th / 13th / 20th / 16th Street crossings — each stands 24 m back along the track, 3 m off its axis, at 5 m. | see labels | `2085,5,-845,-173` (9th) |
| [`jewell-crossings-far.jpg`](jewell-crossings-far.jpg) | **After T-232**, 2×2: the Bloomington Road / West 190th Street / Grand Avenue crossings from the track, and 24th Street from the air. | see labels | `630,5,-3741,-148` (Bloomington) |
| [`stop-sign-blank.jpg`](stop-sign-blank.jpg) | A stop sign is a blank red octagon: no STOP text, no white border. | Lincoln Way x Morrill | `see ticket` |
| [`south-spine-blades-sheet.jpg`](south-spine-blades-sheet.jpg) | The stadium reviewer's street-blade contact sheet for the south spine. | south spine | `see ticket` |
| [`south-spine-corners-before-after.jpg`](south-spine-corners-before-after.jpg) | **Before / after T-242**, 2-up: University Boulevard × South 16th from 36 m up (bare asphalt, then zebra bands, stop bars and a signal mast) and University × Mortensen Parkway at 7 m (then the mast arm with both name blades). | (1356, 1258) · (890, 1604) | `1356,36,1190,180` · `890,7,1572,180` |
| [`south-spine-mccarthy-stays-bare.jpg`](south-spine-mccarthy-stays-bare.jpg) | **Before / after T-242**, 2-up: McCarthy Road × Beach Avenue — unchanged, by the owner's ruling. | (889, 1013) | `889,28,962,180` |
| [`south-spine-blades-after.jpg`](south-spine-blades-after.jpg) | **After T-242**, 2×2: "Mortensen Road" on its own post, read from Hayward Avenue; the cross street's blade read from Mortensen Road; the mast stacks at University × South 16th and University × Mortensen Parkway. | south spine | `-125,6,1225,0` · `1373,6,1258,-90` |
| [`stop-sign-legend-before-after.jpg`](stop-sign-legend-before-after.jpg) | **Before / after T-245**, three pairs: Chamberlain × Welch from the pavement 6 m short of the sign (a blank red octagon, then the legend on every sign in the frame); the sign at 8×; 20 m back on Welch Avenue. | (-5, 137) | `-5.2,2.9,131.3,180` · `-5.2,3.2,117.3,180` |
| [`poop-ready-badge-before-after.jpg`](poop-ready-badge-before-after.jpg) | **Before / after T-246**: the HUD's hint row at 2× — the bare "F" (bright when the drop is ready, a quarter-alpha while cooling) and the same letter in its keycap, at the same three moments. | HUD | `-` |
| [`title-names-ames-before-after.jpg`](title-names-ames-before-after.jpg) | **Before / after T-247**: the title ("press Space to fly", then "a pigeon over Ames, Iowa — …") and the credits panel's top (MAP DATA first, then THE TOWN); the title once at a phone-sized window (390 × 844). | menus | `-` |
| [`hilton-medallion-relief-before-after.jpg`](hilton-medallion-relief-before-after.jpg) | **Before / after T-250**: the Hilton medallion from the ticket's east repro (37 m) and close (15 m off the face) — the featureless dark disc, then the ring around a lighter face. | (1341, 197) | `1378,14,198,90` · `1356,13.5,197.5,90` |
| [`parking-lot-asphalt-before-after.jpg`](parking-lot-asphalt-before-after.jpg) | **Before / after T-249**: the east-edge lot from the ticket's repro (70 m), the cut seen from inside the core looking east, the same lot at 14 m, and the CyRide yard — cars on grass, then cars on one asphalt surface that ends where the stalls end. | (3500, 615) · (1236, −571) | `3500,70,540,180` · `3380,40,615,270` · `3500,14,560,180` · `1272,22,-634,147.4` |
| [`gable-prism-winding-before-after.jpg`](gable-prism-winding-before-after.jpg) | **Before / after T-248**: The Cafe's roof at the ticket's repro pose (light and crosshatched, then in shade and clean — pixel (660,145) (107,105,96) → (65,70,74)), the slope at 3×, the same spot from 55 m (lit and shaded slopes trade places across a neighbourhood; the near roof (640,650) (124,120,109) → (66,71,75)), and two gables at the Welch lawn (left (182,173,156) → (67,71,74), right (68,72,71) → (172,164,149)). Hidden pilot frames, the same poses either side of the prism's re-winding. | (537, −2881) · (−20, 180) | `536,15,-2909,180` · `536,55,-2909,180` · `-20,12,180,0` |
| [`roof-crosshatch-shadow-toggles.jpg`](roof-crosshatch-shadow-toggles.jpg) | **T-248 diagnosis**: one 200 × 100 px crop of The Cafe's roof slope at 3× under eleven shadow settings, read left to right, top to bottom: the default weave; shadows off (uniform — it is a shadow); a 512 atlas (the slope reads uniformly shaded); hard / medium / high filter (the weave survives all three); max distance 40 m (rings); normal bias 0.5 (weave); normal bias 6.0 + bias 0.3 (uniform, the tone shadows-off gave — the slope was shadowing itself); no MSAA (weave); restored (weave). | (537, −2881) | `536,15,-2909,180` |
| [`shadow-edge-toggles-welch.jpg`](shadow-edge-toggles-welch.jpg) | **T-259 measurement (2026-12-06)**: shadow edges at the default under toggles — Welch about 17 m up and the Welch lawn at 12 m; a building's shadow across the road at 2×, default against filter Soft High; the lawn edge at 4×, default against MSAA off (it stair-steps); beside the QA's two references — the wall fringe, not reproduced, and the pavement shadows, straight at 4×. Hidden pilot frames. | (−20, 180) | `-20,20,180,-45` · `-20,12,180,0` |
| [`jack-trice-orbit.jpg`](jack-trice-orbit.jpg) | Four views around Jack Trice: salmon-pink and pale-yellow bowl, no light towers. | (1192, 997) | `1192,160,1247,180` |
| [`jack-trice-field-lines.jpg`](jack-trice-field-lines.jpg) | Low over the field: a touchline and a halfway line, no yard lines, end zones or goalposts. | (1192, 997) | `1192,22,900,180` |
| [`jack-trice-truck-on-field.jpg`](jack-trice-truck-on-field.jpg) | The orange open-top truck standing on the playing field. | (1190, 974) | `1190,7,955,180` |
| [`jack-trice-truck-close.jpg`](jack-trice-truck-close.jpg) | Closer view of the same truck. | (1190, 974) | `1190,4,962,180` |
| [`jack-trice-truck-lot-after.jpg`](jack-trice-truck-lot-after.jpg) | **After T-233** (captured on the T-233 change): the truck at the east edge of tailgate lot `way/180650158`, topper facing University Boulevard, a car's width clear of its neighbours. | (1423, 1048) | `1436,3,1048,90` |
| [`jack-trice-pitch-clean-after.jpg`](jack-trice-pitch-clean-after.jpg) | **After T-233**: the same field-level view as the on-field shot — no truck on the pitch. | (1190, 974) | `1190,7,955,180` |
| [`lake-laverne-walking.jpg`](lake-laverne-walking.jpg) | The pigeon grounded on Lake LaVerne and waddling across it. | (176, -87) | `176,1,-87,180` |
| [`lake-laverne-low.jpg`](lake-laverne-low.jpg) | On the lake: a pale khaki flat with a white shore line; cars and trees on the far shore. | (176, -87) | `176,1,-60,180` |
| [`lake-laverne-from-air.jpg`](lake-laverne-from-air.jpg) | Lake LaVerne from above: a khaki-grey disc. | (176, -87) | `176,120,-87,180` |
| [`lake-laverne-nw.jpg`](lake-laverne-nw.jpg) | Lake LaVerne from the north-west at bird height. | (176, -87) | `150,8,-110,-45` |
| [`ada-hayden-from-air.jpg`](ada-hayden-from-air.jpg) | Ada Hayden from ~450 m: the lake lobes merge with the pale park lawn. | (1793, -4954) | `1793,450,-4700,180` |
| [`ada-hayden-low.jpg`](ada-hayden-low.jpg) | At water level on Ada Hayden: a flat pale plain. | (1793, -4954) | `1793,1,-4954,180` |
| [`lakes-before-after.jpg`](lakes-before-after.jpg) | **Before / after T-235**, 2×2: both lakes then (khaki) and now (blue) from the air. | both lakes | `see the four frames below` |
| [`lake-laverne-after-campus.jpg`](lake-laverne-after-campus.jpg) | **After T-235**: Lake LaVerne from the south at ~55 m — blue water, the lighter grey-blue creek beside it. | (176, -87) | `176,60,60,0` |
| [`lake-laverne-after-air.jpg`](lake-laverne-after-air.jpg) | **After T-235**: the QA recipe vantage, lake in the lower left. | (176, -87) | `176,120,-87,180` |
| [`lake-laverne-after-low.jpg`](lake-laverne-after-low.jpg) | **After T-235**: a low pass from the south shore — the lake reads as water behind the lawn. | (176, -87) | `176,9,10,0` |
| [`lake-laverne-sun-highlight.jpg`](lake-laverne-sun-highlight.jpg) | **After T-235**: the sun's highlight on the lake — a soft white bloom, seen from the north-east shore pitched toward the south-west (the sun sits 50° up in the south-west, so the mirror point is 50° below the horizon). | (176, -87) | `195,48,-122,150` + hold `pitch_down` 20 frames |
| [`ada-hayden-after-air.jpg`](ada-hayden-after-air.jpg) | **After T-235**: Ada Hayden from ~450 m — blue inside the gravel band, apart from the lawn. | (1793, -4954) | `1793,450,-4700,180` |
| [`ada-hayden-after-3q.jpg`](ada-hayden-after-3q.jpg) | **After T-235**: Ada Hayden from 260 m over the south-west shore. | (1793, -4954) | `1500,260,-4380,-25` |
| [`ada-hayden-after-low.jpg`](ada-hayden-after-low.jpg) | **After T-235**: from the south shore at 7 m — a wide blue lake to the horizon. | (1793, -4954) | `1793,12,-4370,0` |
| [`college-creek-after.jpg`](college-creek-after.jpg) | **After T-235**: College Creek east of campus — the creek stays the lighter grey-blue beside the lakes' deeper blue. | (1000, -300) | `1000,45,-230,-60` |
| [`fountain-water-after.jpg`](fountain-water-after.jpg) | **After T-235**: the Central Campus fountain's basin took the lake blue too. | (349, -174) | `349,8,-158,0` |
| [`skunk-river-before-after.jpg`](skunk-river-before-after.jpg) | **Before / after T-236**, 2-up: the Sleepy Hollow teleport then (plain lawn east of the road) and now — the river sweeps past in the foreground. The before frame faced north; its recipe's `yaw_deg` 180 faces south (both kept). | (2376, -4940) | `2376,40,-4880,0` |
| [`skunk-river-from-the-air.jpg`](skunk-river-from-the-air.jpg) | **After T-236**, 2-up: the whole 4.9 km reach from ~510 m looking north (Ada Hayden at the left) and from ~410 m looking east. | (2900, -4100) | `2650,520,-3250,-13` · `2350,420,-4100,-90` |
| [`skunk-river-ada-hayden.jpg`](skunk-river-ada-hayden.jpg) | **After T-236**, 2-up: from Ada Hayden's centre at 160 m looking east toward the river, and from the canoe access at 40 m — the river 37 m off, West Riverside Road crossing it. | (2376, -4940) | `1793,160,-4954,-90` · `2376,40,-4940,-90` |
| [`skunk-river-caps.jpg`](skunk-river-caps.jpg) | **After T-236**, 2-up: both ends of the reach where it meets the core's east edge — the north cap and the south cap; the band stops short of each. | (3560, -5430) | `3280,90,-5330,-71` · `3260,90,-2900,-111` |
| [`skunk-river-bird-height.jpg`](skunk-river-bird-height.jpg) | **After T-236**, 2-up: 60 m over the reach mid-loop, and on the bank at Sleepy Hollow. | (2700, -3900) | `2700,60,-3900,-135` · `2440,9,-4990,-174` |
| [`jack-trice-after-orbit.jpg`](jack-trice-after-orbit.jpg) | **After T-237**, 2×2: the bowl orbit from ~210 m — cardinal and gold seats, the end zones and yard lines reading from the air (the before pair is `jack-trice-orbit.jpg`). | (1192, 997) | orbit r 430 m, h 210 m |
| [`jack-trice-before-after-field.jpg`](jack-trice-before-after-field.jpg) | **Before / after T-237**, 2-up: the north-rim vantage then (a touchline rectangle + halfway line, salmon seats — `jack-trice-field-lines.jpg`) and now (two cardinal end zones, yard lines, goalposts, cardinal and gold seats). | (1192, 997) | `1192,22,900,180` |
| [`jack-trice-after-bowl.jpg`](jack-trice-after-bowl.jpg) | **After T-237**: the bowl from the south at ~155 m, and the field from the north-west at ~140 m. | (1192, 997) | `1192,160,1247,0` · `1182,150,827,-177` |
| [`jack-trice-towers.jpg`](jack-trice-towers.jpg) | **After T-237**: the south-east light tower from inside the bowl, and the stadium from ~480 m with its four corner towers. | (1192, 997) | `1209,30,1032,-135` · `632,480,1557,-36` |
| [`signs-hickory-after.jpg`](signs-hickory-after.jpg) | **After T-238**: Hickory Park's pylon from S Duff Avenue's east sidewalk, looking east at the west face, and from ~60 m north along the avenue (the before frames are `hickory-sign-in-slot.jpg` / `hickory-north-row.jpg`). | (3322, 1417) | `3309,5,1417,-90` · `3309,12,1357,-167` |
| [`signs-cys-roost-after.jpg`](signs-cys-roost-after.jpg) | **After T-238**: Cy's Roost's blade lowered under the boulevard crown — at eye level on Welch, and from the air with the crown above it (before: `cys-roost-crown.jpg`). | (−9.7, 92.2) | `−15,4.5,94.5,-67` · `−26,26,78,-131` |
| [`signs-the-cafe-after.jpg`](signs-the-cafe-after.jpg) | **After T-238**: The Cafe's plaque from the Northridge Parkway sidewalk between both tree rows, and from the frontage tree line — moved 5.9 m east off the POI's x (before: `the-cafe-sign-sheet.jpg`). | (542, −2889) | `542,5.5,-2906,180` · `542,6.2,-2897,180` |
| [`signs-cornbred-after.jpg`](signs-cornbred-after.jpg) | **After T-238**: Cornbred Barbecue on the depot's north wall from the set-back walk, and the depot from ~40 m over Main Street's tree row (before: `depot-sign-sheet.jpg`). | (2636, −195) | `2645,6,-203.6,-160` · `2645,44,-252,171` |
| [`roofs-mu-before-after.jpg`](roofs-mu-before-after.jpg) | **After T-239**: the Memorial Union's hip, before/after — the south slope at 40 m, the north slope, and the east/west 220 m teleports. The cause was the MESH: every loft face was wound as a back face and lit inside-out (sunward slopes shaded, the 30 m deck on the sky's dark ground hemisphere, (29,39,28)); with the winding fixed the deck reads (118,118,116) and the sunward slope (97,96,89) on the lifted slate #5A6068. | (363, −98) | `363,40,81,0` · `363,220,242,0` |
| [`roofs-campanile-morrill-before-after.jpg`](roofs-campanile-morrill-before-after.jpg) | **After T-239**: Morrill Hall's hip and the campanile's cap — the same winding defect in the same quad order (`_row_loft_mesh` and the cap's own loop); both now light from the outside. | (172, −495) · (340, −294) | `247,40,-420,45` · `404,67,-231,45` |
| [`roofs-fabric-before-after.jpg`](roofs-fabric-before-after.jpg) | **After T-239**: the north fabric at 160 m looking east, and the dense block at 1:1 — the shingle palette lifted (`#43434A` → `#4B4B52`, `#3A3A3E` → `#45454B`) and every roof past 300 m² on the weathered head (3,035 gables). Subtle by construction: the darkest-slope pixels under luma 60 fell 32,566 → 1,822, but a shaded gable slope is lit by ambient alone — the sun/ambient A/B is the owner's call (ticket fix 3). | (1400, −2400) | `1400,160,-2400,-90` |
| [`sleepy-hollow-no-river.jpg`](sleepy-hollow-no-river.jpg) | Sleepy Hollow canoe access: no river anywhere. | (2376, -4940) | `2376,40,-4880,180` |
| [`arboretum-from-air.jpg`](arboretum-from-air.jpg) | ISU Arboretum from the air: empty lawn. | (-540, 405) | `-540,150,280,180` |
| [`arboretum-low.jpg`](arboretum-low.jpg) | ISU Arboretum at bird height: bare lawn — no trees, and (T-240's recon) no paths in the pack either. | (-540, 405) | `-540,9,330,180` |
| [`arboretum-before-after.jpg`](arboretum-before-after.jpg) | **After T-240**: the ISU Arboretum, before/after — the ticket's two teleports, from the air at 150 m and 9 m up looking south. Before: lawn, the creek and one shed. After: nine planted groves (436 oaks) and the park's 14 mapped trail runs; no tree stands on a path or in the creek. | (-540, 405) | `-540,150,280,180` · `-540,9,330,180` |
| [`arboretum-plan-view-before-after.jpg`](arboretum-plan-view-before-after.jpg) | **After T-240**: a 300 m plan view from the park's north edge and a 12 m ground view at the west edge, before/after — the groves read as blocks of canopy between the paths. | (-540, 405) | `-540,300,40,180` · `-690,12,250,→SE` |
| [`arboretum-grove-plan.jpg`](arboretum-grove-plan.jpg) | **The T-240 layout** (distiller plan drawing, pack-local metres): the park ring, the mapped paths (brown), College Creek (blue), the Seating Area and Paintball Court (the park's two non-arboretum features), the nine grove discs and every planted tree. The layout is GEOMETRIC — no published map of the collection's beds was found. | — | — |
| [`world-edge-east.jpg`](world-edge-east.jpg) | East edge: the green apron ends in a straight seam. | (3500, 0) | `3500,60,0,180` |
| [`world-edge-south.jpg`](world-edge-south.jpg) | South edge: the same seam. | (0, 2150) | `0,60,2150,0` |
| [`world-overview-sheet.jpg`](world-overview-sheet.jpg) | Eight views from ~650 m around the box: the plate ends in straight lines; dark green fills to the horizon. | box edges | `any x/z near the box edge, y 650` |
| [`hickory-sign-in-slot.jpg`](hickory-sign-in-slot.jpg) | The Hickory Park pylon, seen from inside the 6 m slot between the restaurant's north wall and the tan box in front of it. | (3382, 1401) | `3382,12,1397,180 then 3386,3.2,1401.5,150` |
| [`hickory-north-row.jpg`](hickory-north-row.jpg) | Street level north of the restaurant: a row of boxes hides the sign from x 3340 to 3382. | (3382, 1386) | `3382,6,1386,180` |
| [`hickory-block-aerial.jpg`](hickory-block-aerial.jpg) | The Hickory Park block from the air, plus the blank south face. | (3358, 1417) | `3358,90,1262,180` |
| [`hickory-faces.jpg`](hickory-faces.jpg) | Hickory Park's east and west faces, and the depot approach. | (3358, 1417) | `3414,8,1417,90` |
| [`depot-sign-sheet.jpg`](depot-sign-sheet.jpg) | The Cornbred Barbecue band sign on the depot's north wall: legible within ~10 m, a smudge beyond. | (2636, -195) | `2645,6,-203.6,-160` |
| [`depot-from-air.jpg`](depot-from-air.jpg) | The depot from the north: a tree row stands between Main Street and the north wall. | (2653, -195) | `2653,31,-254,180` |
| [`depot-trees-from-main.jpg`](depot-trees-from-main.jpg) | From Main Street: the tree row hides the depot's north wall. | (2636, -195) | `2636,14,-285,180` |
| [`cys-roost-crown.jpg`](cys-roost-crown.jpg) | Cy's Roost from the street: the camera is inside the street tree's crown, in front of the blade. | (-26, 92) | `see ticket` |
| [`cys-roost-edge-on.jpg`](cys-roost-edge-on.jpg) | The Cy's Roost blade edge-on from the south-east: a thin dark bar. | (-26, 92) | `see ticket` |
| [`mothers-pub-sign-on-north-face.jpg`](mothers-pub-sign-on-north-face.jpg) | Mother's Pub & Coffee's sign on the building's north wall across West Street. The QA pass first reported "no sign" from a frame of a neighbouring brown box; this re-shoot corrects it. | (-588, -267) | `-588,5,-291,180` |
| [`mothers-pub-sign-sheet.jpg`](mothers-pub-sign-sheet.jpg) | Four views around Mother's Pub: the sign reads from 18 m, 30 m and the north-east. | (-588, -267) | `-588,5,-303,180` |
| [`the-cafe-north-face-from-air.jpg`](the-cafe-north-face-from-air.jpg) | The Cafe's north face behind its frontage tree row; the roof slope shows the fine crosshatch of T-248 D. | (537, -2881) | `536,24,-2915,180` |
| [`the-cafe-sign-sheet.jpg`](the-cafe-sign-sheet.jpg) | The Cafe from the street (tree trunks and crowns in front of the wall) and from the air. | (537, -2881) | `536.5,8,-2920,180` |
| [`cys-roost-sheet.jpg`](cys-roost-sheet.jpg) | Views around Cy's Roost, two from its own roof: the blade is not found even when hunted. | (-26, 92) | `-34,9,92.2,90` |
| [`walk-test-rv.jpg`](walk-test-rv.jpg) | Walk test start: the pigeon on the ground, walking toward a tailgate RV (reviewer saw it pass through). | tailgate lots | `see ticket` |
| [`walk-test-truck.jpg`](walk-test-truck.jpg) | Walk test start: the pigeon walking toward the food truck. | (1190, 974) | `see ticket` |
| [`walk-test-superdog-cart.jpg`](walk-test-superdog-cart.jpg) | Walk test: the pigeon at the Superdog cart. | (6, 170) | `see ticket` |
| [`east-edge-lot-from-air.jpg`](east-edge-lot-from-air.jpg) | Far east edge: rows of multi-coloured cars standing on open grass. | (3500, 615) | `3500,70,540,180` |
| [`east-edge-lot-low.jpg`](east-edge-lot-low.jpg) | The same lot at low altitude. | (3500, 615) | `3500,14,560,180` |
| [`hilton-black-disc.jpg`](hilton-black-disc.jpg) | A featureless black disc on Hilton Coliseum's east wall above the entry canopy. | (1272, 198) | `see ticket` |
| [`artifact-shadow-edge-fringe.png`](artifact-shadow-edge-fringe.png) | Zoom: the sunlit/shadow boundary on a wall has a sawtooth fringe. | north Ames | `any wall at low sun` |
| [`artifact-creek-ribbon-seams.png`](artifact-creek-ribbon-seams.png) | Zoom: a creek ribbon shows a small cross-tick at every segment joint. | College Creek | `see ticket` |
| [`artifact-path-ribbon-seams.png`](artifact-path-ribbon-seams.png) | Zoom: a path ribbon shows the same cross-ticks at its joints. | College Creek | `see ticket` |
| [`artifact-shadow-serrations.jpg`](artifact-shadow-serrations.jpg) | Welch Avenue at street level: building shadows on the pavement have serrated edges. | (-20, 180) | `see ticket` |
| [`artifact-roof-crosshatch.png`](artifact-roof-crosshatch.png) | Zoom ×2 of The Cafe's roof: a fine regular crosshatch across the whole slope. | (537, -2881) | `536,15,-2909,180` |

