class_name PigeonMap
extends Control
## The pigeon's map (T-221): the HUD's toggleable whole-town schematic — a
## drawn Control (the BreadGlobe pattern: no textures, no second render
## target, fully machine-checkable headless). It shows the lie of the land —
## DESIGN.md's guardrail stands ("you're a pigeon, not an errand runner"): no
## objectives, no arrows to targets, no bread, no single person or car.
##
## 0. THE GROUND (T-347) — parks, water, streets by class, US 30, the stadium
##    lots and the streets people gather on, from the same data the world is
##    built from. Built once per map size as one triangle list, so an open map
##    costs one draw command however many streets there are.
## 1. POINTS OF INTEREST — the pack's own named places (`AmesDataPack.pois()`,
##    filtered to the entries with a place in the world: `in_core` and a real
##    position), tiered the way the in-world signs already tier them (T-198/
##    T-199): tier-1 draws name + dot, the lower tiers dots only (venue gold,
##    landmark white). The map holds NO hand list — a POI the pack gains
##    appears here with no map edit.
## 2. THE ELDER PARKS — the places elders live in and migrate between, shaded
##    and named. The set is `ElderSpawner.FAVOR_ZONE_IDS` read LIVE: the
##    shading is the zone's own path geometry from the built ped zones (the
##    benches' and walkers' real geography), the name is the elder system's
##    own display table. Never live elder positions — a park is marked, an
##    elder is not tracked.
## 3. YOU ARE HERE — the pigeon's position and heading as one arrow.
## 4. UPDRAFTS (T-347) — a ring at each live column, re-read twice a second.
## 5. THE LEGEND (T-347) — beside the town where the window has room, else in
##    its bottom-left corner.
##
## Each family that changes at its own pace has its own layer behind this
## node, so a moving pigeon redraws only the arrow.
##
## The frame is the town: the pack's core box (`AmesDataPack.core_rect()`)
## height-fit and centred inside the display safe area (`TouchControls.
## canvas_safe_rect` — the HUD inset law's own seam), so on a notched device
## the map never sits under the notch. World ↔ map is one linear transform
## (`world_to_map` / `map_to_world`), the round-trip the marker scenario pins
## to within one pixel.
##
## Cost law: closed the layer is `visible == false` and `_process` returns
## before touching anything — no draw, no polling, the draw budget unchanged.
## Open, redraws are guarded exactly like the BreadGlobe's aim (the changed-
## value guard): only the pigeon's map-pixel position or heading moving
## queues one — a parked pigeon redraws nothing, and idle frames allocate
## nothing. Redraw-time buffers follow the BreadGlobe precedent (transient
## PackedVector2Arrays inside `_draw`, nothing retained).

## Layout: the map keeps this many canvas px clear of the safe rect on every
## side before height-fitting the town.
const SAFE_MARGIN_PX := 24.0
## Ink geometry.
const DOT_RADIUS_PX := 2.5 ## The lower-tier POI dot radius.
const MARKER_RADIUS_PX := 3.5 ## The you-are-here dot under the arrow.
const MARKER_TIP_PX := 12.0 ## The arrow tip's reach from the dot.
const MARKER_BASE_PX := 5.0 ## The arrow base's half-width.
const PARK_BAND_M := 110.0 ## Every zone path shades as this wide a band (readable at ~13 m/px).
const LABEL_FONT_PX := 12 ## Tier-1 name label size (the 13 m/px legibility law: tier-1 only).
const PARK_FONT_PX := 12 ## The elder park names — one per park, the map's green ink.
const LABEL_GAP_PX := 3.0 ## Clearance between a dot and its label.
const LABEL_STEP_PX := 1.0 ## Collision padding between label rects.
const LABEL_RING_PX := 7.0 ## How much farther out each search ring tries a crowded label.
const LABEL_RINGS := 32
const LABEL_SPILL_PX := 170.0 ## How far beyond the town's sides a crowded label may sit.
const LEADER_MIN_PX := 5.0 ## A label at least this far off its dot gets a line back to it.
const UPDRAFT_RADIUS_PX := 4.5
const UPDRAFT_POLL_S := 0.5
const LEGEND_FONT_PX := 13
const LEGEND_ROW_PX := 21.0
const LEGEND_WIDTH_PX := 168.0
const LEGEND_GAP_PX := 14.0
const FEATHER_PX := 0.6 ## Soft edge on each side of a street, so thin lines don't crawl.
const MIN_STEP_PX := 2.0 ## Street points closer together than this are dropped.

## The redraw guard's resolution (the BreadGlobe's 0.5 px changed-value guard,
## plus a heading quantum): a parked pigeon redraws nothing.
const REDRAW_PX := 0.5
const REDRAW_RAD := 0.035 ## ~2°.

## Palette — the HUD's dark-panel grammar (the T-080 puck / T-119 touch rings
## family): a translucent dark plate, light ink, one accent per family.
const DIM_COLOR := Color(0.0, 0.0, 0.0, 0.45)
const PANEL_FILL := Color(0.04, 0.06, 0.08, 0.88)
const PANEL_BORDER := Color(1.0, 1.0, 1.0, 0.35)
const PARK_BAND := Color(0.35, 0.75, 0.40, 0.38)
const PARK_INK := Color(0.62, 0.92, 0.62, 0.95)
const OUTLINE_COLOR := Color(0.0, 0.0, 0.0, 0.85) ## The T-019 under-stroke.
const VENUE_DOT := Color(1.0, 0.85, 0.3, 0.95) ## The HUD gold — venues (food).
const LANDMARK_DOT := Color(1.0, 1.0, 1.0, 0.85) ## White — landmarks.
const LABEL_INK := Color(1.0, 1.0, 1.0, 0.95)
const MARKER_INK := Color(1.0, 0.36, 0.55, 1.0) ## You-are-here: a pink nothing else on the map wears.
const LEADER_INK := Color(1.0, 1.0, 1.0, 0.7)
## The ground (T-347). Opaque, so crossing streets never double up.
const LAND_FILL := Color(0.13, 0.16, 0.15)
const GREEN_FILL := Color(0.17, 0.27, 0.18)
const WATER_FILL := Color(0.20, 0.42, 0.62)
const LOT_FILL := Color(0.42, 0.31, 0.20)
const CROWD_INK := Color(0.95, 0.55, 0.20)
const UPDRAFT_INK := Color(0.85, 0.95, 1.0, 0.95)
const HIGHWAY_INK := Color(0.72, 0.66, 0.48)
## Street class -> [width px, colour]; a class not listed draws like the last.
const STREET_STYLE: Dictionary = {
	"primary": [2.0, Color(0.70, 0.72, 0.72)],
	"secondary": [1.6, Color(0.60, 0.62, 0.62)],
	"tertiary": [1.1, Color(0.47, 0.50, 0.49)],
	"residential": [0.6, Color(0.33, 0.36, 0.35)],
}

## The world the map reads. Main wires both after the boot's world swap (the
## same shape the spawners take); the sim harness assigns directly.
var player: Player = null
var city: City = null

## Machine-readable state (the harness reads these, never pixels):
var is_open: bool = false ## The toggle state; `visible` mirrors it.
var draw_count: int = 0 ## Incremented at every `_draw` — the inert/redraw-guard read.
var map_rect: Rect2 = Rect2() ## The town's drawn rect, in this Control's local px.
var metres_per_px: float = 0.0 ## The town's height over the rect's height.
var poi_entries: Array[Dictionary] = [] ## The drawn POI set ({id, name, tier, kind, pos, labeled}).
var park_entries: Array[Dictionary] = [] ## The drawn park set ({id, name, paths, closed}).

var _marker_px: Vector2 = Vector2.ZERO ## The marker px last drawn — the redraw guard's memory.
var _marker_dir: Vector2 = Vector2(0.0, 1.0) ## The marker heading last drawn.
var _marker_valid: bool = false ## False until the first open frame's marker lands.

var legend_rect: Rect2 = Rect2() ## Where the legend sits, in this Control's local px.
var label_rects: Dictionary = {} ## POI or park id -> [its label's rect, its anchor], as last drawn.
var updraft_sites: PackedVector2Array = PackedVector2Array() ## The live columns last drawn, pack-local.

## The survey shapes the ground is drawn from, copied out of the data pack: a
## web build frees those layers after boot (`AmesDataPack.release_boot_layers`).
var _parks: Array[PackedVector2Array] = []
var _water: Array[PackedVector2Array] = []
var _creeks: Array[PackedVector2Array] = []
var _highways: Array[PackedVector2Array] = []
## The ground's one triangle list, in the ground layer's px, and the plate it
## was built for: reopening the map at the same size reuses it.
var _tri_points := PackedVector2Array()
var _tri_colors := PackedColorArray()
var _tri_indices := PackedInt32Array()
var _ground_for := Rect2()
var _ground: Control
var _ink: Control
var _updrafts: Control
var _updraft_clock := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE ## Never eats HUD clicks.
	visible = false ## Closed costs nothing until the first toggle.
	_ground = _add_layer("Ground", _draw_ground)
	_ground.clip_contents = true ## Streets run on past the town's edge.
	_ink = _add_layer("Ink", _draw_ink)
	_ink.set_anchors_preset(Control.PRESET_FULL_RECT)
	_updrafts = _add_layer("Updrafts", _draw_updrafts)
	_updrafts.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_on_viewport_resized)


## A layer drawn behind this node's own ink, in the order added.
func _add_layer(layer_name: String, draw_it: Callable) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.show_behind_parent = true
	layer.draw.connect(draw_it)
	add_child(layer)
	return layer


## Copies the survey shapes the map needs out of the data pack. Main calls it
## at boot, while the pack is still whole; `open()` covers a rig that did not.
func keep_survey() -> void:
	if not _water.is_empty():
		return
	for park: Dictionary in AmesDataPack.parks():
		_parks.append(_points(park.get("polygon", [])))
	for body: Dictionary in AmesDataPack.water():
		if body.has("polygon"):
			_water.append(_points(body["polygon"]))
		for line: Array in body.get("centerlines", []):
			_creeks.append(_points(line))
	for way: Dictionary in AmesDataPack.highway().get("ways", []):
		_highways.append(_points(way.get("points", [])))


static func _points(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in list:
		out.append(Vector2(float(p[0]), float(p[1])))
	return out


## The toggle — the ONE open/close entry (desktop: the `map` action; touch:
## the MAP button's `map_requested`, wired in main.tscn to exactly this).
func toggle() -> void:
	if is_open:
		close()
	else:
		open()


## Opens the map: rebuild both ink tables from their sources (the pack's POIs,
## the elder system's zones — never cached across opens, so a zone the elder
## system gains or a POI the pack gains shows on the very next open), fit the
## town into today's safe rect, and draw once.
func open() -> void:
	keep_survey()
	_rebuild_entries()
	_fit_map_rect()
	_read_updrafts()
	is_open = true
	visible = true
	_marker_valid = false
	_redraw_all()


## Closes the map: hidden, `_process` idles, nothing draws until reopened.
func close() -> void:
	is_open = false
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		toggle()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_open or player == null:
		return ## Closed: no draw, no polling — the criterion's cost law.
	_updraft_clock += delta
	if _updraft_clock >= UPDRAFT_POLL_S and _read_updrafts():
		_updrafts.queue_redraw()
	var px := world_to_map(player.global_position)
	var fwd := -player.transform.basis.z ## The nose, world axes.
	fwd.y = 0.0
	var dir := _marker_dir
	if fwd.length_squared() > 0.0001:
		dir = Vector2(fwd.x, fwd.z).normalized() ## Canvas: x east, y (z) south.
	## The heading half compares the angle's MAGNITUDE (the round-1 review:
	## Vector2.angle_to is signed — the signed form redrew on left turns only
	## and left every right turn stale, the drawn heading lagging up to 29
	## degrees in flight), the same shape as the BreadGlobe's tip guard.
	if not _marker_valid or px.distance_to(_marker_px) >= REDRAW_PX \
			or absf(dir.angle_to(_marker_dir)) >= REDRAW_RAD:
		_marker_px = px
		_marker_dir = dir
		_marker_valid = true
		queue_redraw() ## Something moved — exactly one redraw.


func _on_viewport_resized() -> void:
	_fit_map_rect()
	if is_open:
		_marker_valid = false
		_redraw_all() ## The frame moved under the open map — one redraw.


func _redraw_all() -> void:
	queue_redraw()
	_ground.queue_redraw()
	_ink.queue_redraw()
	_updrafts.queue_redraw()


## Reads the live columns' places; true when they are not the ones last drawn.
func _read_updrafts() -> bool:
	_updraft_clock = 0.0
	var ames := city as AmesWorld
	var sites := PackedVector2Array()
	if ames != null and ames.updrafts != null:
		sites = ames.updrafts.live_site_array()
	if sites == updraft_sites:
		return false
	updraft_sites = sites.duplicate()
	return true


## --- the two ink tables -----------------------------------------------------


## Rebuilds `poi_entries` and `park_entries` from their ONE sources: the
## pack's POI list (the map adds no id of its own and drops none that has a
## place in the world — `in_core` with a real position) and the elder
## system's own zone list (`ElderSpawner.FAVOR_ZONE_IDS` — the SAME table the
## spawner seats benches from — with each zone's real path geometry from the
## built ped zones).
func _rebuild_entries() -> void:
	poi_entries.clear()
	for p: Dictionary in AmesDataPack.pois():
		if not bool(p.get("in_core", false)):
			continue
		var pos: Variant = p.get("position")
		if pos == null or (pos as Array).size() < 2:
			continue
		poi_entries.append({
			"id": str(p.get("id", "")),
			"name": str(p.get("name", "")),
			"tier": int(p.get("tier", -1)),
			"kind": str(p.get("kind", "")),
			"pos": Vector2(float(pos[0]), float(pos[1])), ## Pack-local XZ.
			"labeled": int(p.get("tier", -1)) == 1,
		})
	park_entries.clear()
	if city == null or city.ped_zones == null:
		return ## No built zones yet — the parks leg draws empty until one exists.
	for zone_id: String in ElderSpawner.FAVOR_ZONE_IDS:
		var zone: AmesPedZones.Zone = city.ped_zones.zone(zone_id)
		if zone == null:
			continue
		park_entries.append({
			"id": zone_id,
			"name": ElderSpawner.favor_zone_display_name(zone_id),
			"paths": zone.paths, ## The zone's own arrays — read, never mutated.
			"closed": zone.closed,
		})


## --- the transform ----------------------------------------------------------


## World metres → map px (the marker and every drawn family ride this one
## mapping). The town frame is the pack's core box; north (−Z) is up.
func world_to_map(world_pos: Vector3) -> Vector2:
	var local := city.to_local(world_pos)
	return map_rect.position \
			+ (Vector2(local.x, local.z) - AmesDataPack.core_rect().position) \
			/ metres_per_px


## Map px → world metres (y 0) — the round-trip's other half, so the marker
## scenario can pin the mapping's inverse exactly.
func map_to_world(px: Vector2) -> Vector3:
	var local := AmesDataPack.core_rect().position \
			+ (px - map_rect.position) * metres_per_px
	return city.to_global(Vector3(local.x, 0.0, local.y))


## Height-fits the town into the display safe area (the TouchControls seam —
## on desktop the safe rect is the whole window and this is a plain
## centred fit; on a notched device the insets shrink the fit, so the map
## never sits under the notch), centred, aspect kept.
func _fit_map_rect() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	var safe := TouchControls.canvas_safe_rect(viewport)
	## The HUD layer's own inset shift is part of the mapping (scripts/hud.gd's
	## law): get_global_transform_with_canvas carries the layer offset, so the
	## fit lands inside the safe rect on a notched device, not beside it.
	var inv := get_global_transform_with_canvas().affine_inverse()
	var tl: Vector2 = inv * safe.position
	var br: Vector2 = inv * safe.end
	var avail := Rect2(tl, br - tl).abs().grow(-SAFE_MARGIN_PX)
	var town := AmesDataPack.core_rect()
	if town.size.x <= 0.0 or town.size.y <= 0.0 \
			or avail.size.x <= 1.0 or avail.size.y <= 1.0:
		return
	var scale := minf(avail.size.x / town.size.x, avail.size.y / town.size.y)
	var fitted := Vector2(town.size.x, town.size.y) * scale
	map_rect = Rect2(avail.position + (avail.size - fitted) * 0.5, fitted)
	metres_per_px = town.size.y / fitted.y
	_ground.position = map_rect.position
	_ground.size = map_rect.size
	_place_legend(avail)
	_build_ground()


## The legend's place: right of the town, or left of it, wherever the window
## leaves room for it; a narrow window puts it in the town's bottom-left corner.
func _place_legend(avail: Rect2) -> void:
	var tall := LEGEND_ROW_PX * _legend_rows().size() + 12.0
	var want := Vector2(LEGEND_WIDTH_PX, tall)
	var y := map_rect.get_center().y - tall * 0.5
	if avail.end.x - map_rect.end.x >= LEGEND_WIDTH_PX + LEGEND_GAP_PX:
		legend_rect = Rect2(Vector2(map_rect.end.x + LEGEND_GAP_PX, y), want)
	else:
		legend_rect = Rect2(Vector2(map_rect.position.x + 4.0, map_rect.end.y - tall - 4.0), want)


func _legend_rows() -> PackedStringArray:
	return PackedStringArray(["You", "Crowds", "Stadium parking", "Elders share bread",
			"Updraft", "Food and drink", "Landmark", "Water"])


## --- the ground (T-347) -----------------------------------------------------


## Builds the ground's triangle list for today's plate: parks, water and lots
## filled, then creeks, streets by rising class, the crowd streets and US 30.
func _build_ground() -> void:
	if _ground_for == map_rect:
		return
	_tri_points.clear()
	_tri_colors.clear()
	_tri_indices.clear()
	if city == null:
		return
	_ground_for = map_rect
	for ring: PackedVector2Array in _parks:
		_add_fill(ring, GREEN_FILL)
	for ring: PackedVector2Array in _water:
		_add_fill(ring, WATER_FILL)
	if city.parking != null:
		for lot: AmesParking.Lot in (city.parking as AmesParking).lots:
			if lot.in_tailgate:
				_add_fill(lot.polygon, LOT_FILL)
	for line: PackedVector2Array in _creeks:
		_add_line(line, 1.2, WATER_FILL)
	var graph := city.traffic_graph
	if graph != null:
		for cls: String in ["residential", "tertiary", "secondary", "primary"]:
			var style: Array = STREET_STYLE[cls]
			for r: int in graph.run_count():
				var of_run := graph.run_class(r)
				if of_run == cls or (cls == "residential" and not STREET_STYLE.has(of_run)):
					_add_line(graph.run_points(r), style[0], style[1])
	for line: PackedVector2Array in _highways:
		_add_line(line, 2.2, HIGHWAY_INK)
	if city.ped_zones != null:
		for zone: AmesPedZones.Zone in city.ped_zones.zones:
			if zone.klass == "tourist":
				for path: PackedVector2Array in zone.paths:
					_add_line(path, 2.6, CROWD_INK)


## Pack-local XZ -> the ground layer's own px.
func _ground_px(p: Vector2) -> Vector2:
	return (p - AmesDataPack.core_rect().position) / metres_per_px


## Fills one survey outline. A ring that touches itself is split into simple
## loops first; one the engine still cannot triangulate is left out.
func _add_fill(ring: PackedVector2Array, color: Color) -> void:
	for loop: PackedVector2Array in AmesBaker._split_rings(ring):
		var pts := PackedVector2Array()
		for p: Vector2 in loop:
			pts.append(_ground_px(p))
		if pts.size() < 3:
			continue
		var tris := Geometry2D.triangulate_polygon(pts)
		var first := _tri_points.size()
		if tris.is_empty():
			continue
		_tri_points.append_array(pts)
		for _i: int in pts.size():
			_tri_colors.append(color)
		for i: int in tris:
			_tri_indices.append(first + i)


## One line as soft-edged quads, a quad strip per segment.
func _add_line(line: PackedVector2Array, width_px: float, color: Color) -> void:
	if line.size() < 2:
		return
	var clear := Color(color, 0.0)
	var inner := width_px * 0.5
	var outer := inner + FEATHER_PX
	var bounds := Rect2(Vector2.ZERO, map_rect.size).grow(outer)
	var a := _ground_px(line[0])
	for i: int in range(1, line.size()):
		var b := _ground_px(line[i])
		var along := b - a
		if along.length() < MIN_STEP_PX and i < line.size() - 1:
			continue
		if along.length() < 0.01:
			continue
		if bounds.has_point(a) or bounds.has_point(b):
			var n := along.normalized().orthogonal()
			var cap := along.normalized() * inner * 0.5 ## Closes the notch at a bend.
			var first := _tri_points.size()
			for side: float in [-outer, -inner, inner, outer]:
				_tri_points.append(a - cap + n * side)
				_tri_points.append(b + cap + n * side)
				var c := clear if absf(side) == outer else color
				_tri_colors.append(c)
				_tri_colors.append(c)
			for strip: int in 3:
				var k := first + strip * 2
				_tri_indices.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
		a = b


## --- the draw ---------------------------------------------------------------


## This node's own ink: the you-are-here arrow, the only thing that moves on
## its own.
func _draw() -> void:
	draw_count += 1
	if is_open and _marker_valid and map_rect.size != Vector2.ZERO:
		_draw_marker(_marker_px, _marker_dir)


func _draw_ground() -> void:
	if not is_open or map_rect.size == Vector2.ZERO:
		return
	_ground.draw_rect(Rect2(Vector2.ZERO, map_rect.size), LAND_FILL)
	if not _tri_indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(_ground.get_canvas_item(),
				_tri_indices, _tri_points, _tri_colors)


func _draw_updrafts() -> void:
	if not is_open or metres_per_px <= 0.0:
		return
	for site: Vector2 in updraft_sites:
		if map_rect.has_point(_map_point(site)): ## A few stand past the drawn town.
			_draw_updraft(_updrafts, _map_point(site))


func _draw_updraft(on: Control, at: Vector2) -> void:
	on.draw_arc(at, UPDRAFT_RADIUS_PX, 0.0, TAU, 20, OUTLINE_COLOR, 3.5, true)
	on.draw_arc(at, UPDRAFT_RADIUS_PX, 0.0, TAU, 20, UPDRAFT_INK, 1.5, true)
	on.draw_circle(at, 1.2, UPDRAFT_INK)


## The names, dots and shading over the ground, and the legend.
func _draw_ink() -> void:
	if not is_open or map_rect.size == Vector2.ZERO or metres_per_px <= 0.0:
		return
	## 1. The dim over the canvas everywhere but the town, then the town's frame.
	var canvas := get_viewport().get_visible_rect().size
	var inv := get_global_transform_with_canvas().affine_inverse()
	var tl: Vector2 = inv * Vector2.ZERO
	var br: Vector2 = inv * canvas
	var m := map_rect
	_ink.draw_rect(Rect2(tl, Vector2(m.position.x - tl.x, br.y - tl.y)), DIM_COLOR)
	_ink.draw_rect(Rect2(m.end.x, tl.y, br.x - m.end.x, br.y - tl.y), DIM_COLOR)
	_ink.draw_rect(Rect2(m.position.x, tl.y, m.size.x, m.position.y - tl.y), DIM_COLOR)
	_ink.draw_rect(Rect2(m.position.x, m.end.y, m.size.x, br.y - m.end.y), DIM_COLOR)
	_ink.draw_rect(m, PANEL_BORDER, false, 1.0)
	## 2. The elder parks: each zone's own geometry, shaded as a translucent
	##    band along every path. Deliberately STROKES, never filled polygons:
	##    the zones' outset rings self-intersect (LaVerne is a crescent).
	##    Every dot and the legend claim their ground first, so no name
	##    covers a dot; the park names go next, then the POIs' stack round them.
	var band_px: float = maxf(2.0, PARK_BAND_M / metres_per_px)
	var placed: Array[Rect2] = [legend_rect] ## The label collision list, per redraw.
	for poi: Dictionary in poi_entries:
		placed.append(Rect2(_map_point(poi["pos"]), Vector2.ZERO).grow(DOT_RADIUS_PX + 1.0))
	label_rects.clear()
	for park: Dictionary in park_entries:
		for path: PackedVector2Array in park["paths"]:
			if path.size() >= 2:
				_ink.draw_polyline(_map_points(path), PARK_BAND, band_px, true)
	for park: Dictionary in park_entries:
		var anchor := _park_anchor(park)
		if not anchor.is_zero_approx():
			_draw_label(str(park["id"]), str(park["name"]), anchor, placed, PARK_FONT_PX, PARK_INK)
	## 3. The POIs: every lower tier a dot, tier-1 a dot plus its name.
	for poi: Dictionary in poi_entries:
		if bool(poi["labeled"]):
			_draw_label(str(poi["id"]), str(poi["name"]), _map_point(poi["pos"]), placed,
					LABEL_FONT_PX, LABEL_INK)
	for poi: Dictionary in poi_entries:
		_draw_dot(_map_point(poi["pos"]), str(poi["kind"]) == "venue")
	_draw_legend()


func _draw_dot(at: Vector2, venue: bool) -> void:
	_ink.draw_circle(at, DOT_RADIUS_PX + 1.0, OUTLINE_COLOR) ## The T-019 under-stroke.
	_ink.draw_circle(at, DOT_RADIUS_PX, VENUE_DOT if venue else LANDMARK_DOT)


## One swatch and word per family, in `_legend_rows` order.
func _draw_legend() -> void:
	_ink.draw_rect(legend_rect, PANEL_FILL)
	_ink.draw_rect(legend_rect, PANEL_BORDER, false, 1.0)
	var font: Font = ThemeDB.fallback_font
	var rows := _legend_rows()
	for i: int in rows.size():
		var mid := legend_rect.position + Vector2(18.0, 6.0 + LEGEND_ROW_PX * (float(i) + 0.5))
		var swatch := Rect2(mid - Vector2(8.0, 4.0), Vector2(16.0, 8.0))
		match i:
			0:
				_draw_arrow(_ink, mid + Vector2(-3.0, 0.0), Vector2.RIGHT)
			1:
				_ink.draw_line(mid - Vector2(8.0, 0.0), mid + Vector2(8.0, 0.0), CROWD_INK, 3.0)
			2:
				_ink.draw_rect(swatch, LOT_FILL)
			3:
				_ink.draw_rect(swatch, Color(PARK_BAND, 0.7))
			4:
				_draw_updraft(_ink, mid)
			5:
				_draw_dot(mid, true)
			6:
				_draw_dot(mid, false)
			7:
				_ink.draw_rect(swatch, WATER_FILL)
		_ink.draw_string(font, mid + Vector2(17.0, font.get_ascent(LEGEND_FONT_PX) * 0.5 - 1.0),
				rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, LEGEND_FONT_PX, LABEL_INK)


## Pack-local XZ → map px for one point (no array path).
func _map_point(p: Vector2) -> Vector2:
	return map_rect.position + (p - AmesDataPack.core_rect().position) / metres_per_px


## A whole polyline, transformed (transient — the BreadGlobe draw-buffer
## precedent; nothing here is retained between redraws).
func _map_points(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(pts.size())
	for i: int in pts.size():
		out[i] = _map_point(pts[i])
	return out


## The park name's screen anchor: the centroid of the zone's own points, in
## px — zero when the park carries no points.
func _park_anchor(park: Dictionary) -> Vector2:
	var paths: Array = park["paths"]
	var sum := Vector2.ZERO
	var count := 0
	for path: Variant in paths:
		for p: Variant in path:
			sum += Vector2(p)
			count += 1
	if count == 0:
		return Vector2.ZERO
	return _map_point(sum / float(count))


## One name: measured, under-stroked (the T-019 outline convention) and put in
## the nearest clear place to its dot. Beside it first; a crowd (Campustown's
## bars are tighter than the font) searches outward ring by ring, over the
## town's side edge if need be, and a name that ends up away from its dot gets
## a line back to it. Every name is drawn; if nowhere is clear, beside the dot.
func _draw_label(id: String, text: String, anchor_px: Vector2, placed: Array[Rect2],
		font_px: int, ink: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px)
	var rect := _label_place(anchor_px, size, placed)
	placed.append(rect.grow(LABEL_STEP_PX))
	label_rects[id] = [rect, anchor_px]
	var near := anchor_px.clamp(rect.position, rect.end)
	if near.distance_to(anchor_px) >= DOT_RADIUS_PX + LABEL_GAP_PX + LEADER_MIN_PX:
		_ink.draw_line(anchor_px, near, LEADER_INK, 1.0, true)
	var baseline := rect.position + Vector2(0.0, font.get_ascent(font_px))
	_ink.draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT,
			-1, font_px, 3, OUTLINE_COLOR)
	_ink.draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, ink)


## The clear place nearest the dot, trying right, left, above, below and the
## slants on each ring outward.
func _label_place(anchor_px: Vector2, size: Vector2, placed: Array[Rect2]) -> Rect2:
	var bounds := _label_bounds()
	var first := Rect2()
	for ring: int in LABEL_RINGS:
		var out := DOT_RADIUS_PX + LABEL_GAP_PX + float(ring) * LABEL_RING_PX
		for dir: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1),
				Vector2(0.8, -0.6), Vector2(-0.8, -0.6), Vector2(0.8, 0.6), Vector2(-0.8, 0.6)]:
			## The label's near edge or corner sits `out` px from the dot.
			var at := anchor_px + dir * out + Vector2(
					(signf(dir.x) - 1.0) * 0.5 * size.x, (signf(dir.y) - 1.0) * 0.5 * size.y)
			var rect := Rect2(at, size)
			if first.size == Vector2.ZERO:
				first = rect
			if bounds.encloses(rect) and not _collides(rect, placed):
				return rect
	return _clamped_rect(first, bounds)


## Where a name may sit: the town, and a strip each side of it as far as the
## window's safe area reaches.
func _label_bounds() -> Rect2:
	var bounds := map_rect.grow(-LABEL_GAP_PX)
	var inv := get_global_transform_with_canvas().affine_inverse()
	var safe := inv * TouchControls.canvas_safe_rect(get_viewport())
	var left := maxf(bounds.position.x - LABEL_SPILL_PX, minf(safe.position.x + 4.0, bounds.position.x))
	var right := minf(bounds.end.x + LABEL_SPILL_PX, maxf(safe.end.x - 4.0, bounds.end.x))
	return Rect2(left, bounds.position.y, right - left, bounds.size.y)


## A label rect pulled inside `bounds`.
func _clamped_rect(rect: Rect2, bounds: Rect2) -> Rect2:
	return Rect2(rect.position.clamp(bounds.position,
			(bounds.end - rect.size).max(bounds.position)), rect.size)


func _collides(rect: Rect2, placed: Array[Rect2]) -> bool:
	for other: Rect2 in placed:
		if rect.intersects(other):
			return true
	return false


## The you-are-here arrow: a dark under-stroke triangle, then the ink one —
## tip along the heading, dot under the tail. Canvas x east, y south, so the
## world's flat forward maps straight onto the arrow's direction.
func _draw_marker(px: Vector2, dir: Vector2) -> void:
	_draw_arrow(self, px, dir)
	draw_circle(px, MARKER_RADIUS_PX + 1.0, OUTLINE_COLOR)
	draw_circle(px, MARKER_RADIUS_PX, MARKER_INK)


func _draw_arrow(on: Control, px: Vector2, dir: Vector2) -> void:
	var perp := Vector2(-dir.y, dir.x)
	for pass_i: int in 2:
		var grow := 1.5 if pass_i == 0 else 0.0
		var base := MARKER_BASE_PX + grow
		on.draw_colored_polygon(PackedVector2Array([px + dir * (MARKER_TIP_PX + grow),
				px - dir * base + perp * base, px - dir * base - perp * base]),
				OUTLINE_COLOR if pass_i == 0 else MARKER_INK)
