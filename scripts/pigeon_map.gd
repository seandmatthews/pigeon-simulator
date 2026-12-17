class_name PigeonMap
extends Control
## The pigeon's map (T-221): the HUD's toggleable whole-town schematic — a
## drawn Control (the BreadGlobe pattern: no textures, no second render
## target, fully machine-checkable headless). Three families of ink and
## NOTHING else — DESIGN.md's M2 guardrail stands ("you're a pigeon, not an
## errand runner"): no objectives, no arrows to targets, no bread, no cars.
##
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
const LABEL_FONT_PX := 11 ## Tier-1 name label size (the 13 m/px legibility law: tier-1 only).
const PARK_FONT_PX := 12 ## The elder park names — one per park, the map's green ink.
const LABEL_GAP_PX := 3.0 ## Clearance between a dot and its label.
const LABEL_STEP_PX := 2.0 ## Collision padding between label rects.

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
const MARKER_INK := Color(0.45, 0.85, 1.0, 1.0) ## The sky-blue you-are-here.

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


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE ## Never eats HUD clicks.
	visible = false ## Closed costs nothing until the first toggle.
	get_viewport().size_changed.connect(_on_viewport_resized)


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
	_rebuild_entries()
	_fit_map_rect()
	is_open = true
	visible = true
	_marker_valid = false
	queue_redraw()


## Closes the map: hidden, `_process` idles, nothing draws until reopened.
func close() -> void:
	is_open = false
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		toggle()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not is_open or player == null:
		return ## Closed: no draw, no polling — the criterion's cost law.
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
		queue_redraw() ## The frame moved under the open map — one redraw.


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


## --- the draw ---------------------------------------------------------------


func _draw() -> void:
	draw_count += 1
	if not is_open or map_rect.size == Vector2.ZERO or metres_per_px <= 0.0:
		return
	## 1. The dim over the whole canvas, then the town plate and its frame —
	##    the frame IS the core box's edge (the town seam the guard reads).
	var canvas := get_viewport().get_visible_rect().size
	var inv := get_global_transform_with_canvas().affine_inverse()
	var canvas_tl: Vector2 = inv * Vector2.ZERO
	var canvas_br: Vector2 = inv * canvas
	draw_rect(Rect2(canvas_tl, canvas_br - canvas_tl), DIM_COLOR)
	draw_rect(map_rect, PANEL_FILL)
	draw_rect(map_rect, PANEL_BORDER, false, 1.0)
	## 2. The elder parks: each zone's own geometry, shaded as a translucent
	##    band along every path — the lawn/shore rings and the downtown
	##    sidewalks read the same way ("elders live along this green").
	##    Deliberately STROKES, never filled polygons: the zones' outset
	##    rings self-intersect (LaVerne is a crescent), and a fill would
	##    fail triangulation — one engine error per redraw. The park names
	##    draw FIRST and claim their rects, so the tier-1 labels stack
	##    around them (the Campustown crowd must not bury "Lake LaVerne
	##    shore" again).
	var band_px: float = maxf(2.0, PARK_BAND_M / metres_per_px)
	var placed: Array[Rect2] = [] ## The label collision list, per redraw.
	for park: Dictionary in park_entries:
		var paths: Array = park["paths"]
		for i: int in paths.size():
			var pts := _map_points(paths[i])
			if pts.size() < 2:
				continue
			draw_polyline(pts, PARK_BAND, band_px, true)
		var anchor := _park_anchor(park)
		if not anchor.is_zero_approx():
			_draw_label(str(park["name"]), anchor, placed, PARK_FONT_PX, PARK_INK)
	## 3. The POIs: every lower tier a dot, tier-1 a dot plus its name.
	for poi: Dictionary in poi_entries:
		var dot_px: Vector2 = _map_point(poi["pos"])
		var dot_color: Color = VENUE_DOT if str(poi["kind"]) == "venue" \
				else LANDMARK_DOT
		draw_circle(dot_px, DOT_RADIUS_PX + 1.0, OUTLINE_COLOR) ## The T-019 under-stroke.
		draw_circle(dot_px, DOT_RADIUS_PX, dot_color)
		if bool(poi["labeled"]):
			_draw_label(str(poi["name"]), dot_px, placed, LABEL_FONT_PX, LABEL_INK)
	## 4. You are here: the heading arrow over its dot — the only ink that
	##    moves on its own.
	if _marker_valid:
		_draw_marker(_marker_px, _marker_dir)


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


## One name: measured, under-stroked (the T-019 outline convention), and
## de-collided INSIDE the plate — the Campustown tier-1 cluster is tighter
## than the font, so the label takes the first clear slot of right / left /
## above / below, then stacks downward; every candidate (and the stack) is
## clamped into the plate, and a crowd too tight for any clear slot draws
## overlapping at the last in-plate slot rather than off the map. Every name
## is drawn; the slots only decide WHERE.
func _draw_label(text: String, anchor_px: Vector2, placed: Array[Rect2],
		font_px: int, ink: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px)
	var right := _clamped_rect(Rect2(
			anchor_px + Vector2(DOT_RADIUS_PX + LABEL_GAP_PX, -size.y * 0.5), size))
	var left := _clamped_rect(Rect2(
			anchor_px + Vector2(-DOT_RADIUS_PX - LABEL_GAP_PX - size.x, -size.y * 0.5), size))
	var above := _clamped_rect(Rect2(
			anchor_px + Vector2(-size.x * 0.5, -DOT_RADIUS_PX - LABEL_GAP_PX - size.y), size))
	var below := _clamped_rect(Rect2(
			anchor_px + Vector2(-size.x * 0.5, DOT_RADIUS_PX + LABEL_GAP_PX), size))
	var rect := right
	if not _collides(rect, placed):
		pass
	elif not _collides(left, placed):
		rect = left
	elif not _collides(above, placed):
		rect = above
	elif not _collides(below, placed):
		rect = below
	else:
		rect = below
		for _step: int in 24:
			if not _collides(rect, placed):
				break
			var next := _clamped_rect(Rect2(
					rect.position + Vector2(0.0, size.y + LABEL_STEP_PX), size))
			if next.position.y <= rect.position.y:
				## Clamped at the plate's bottom — walk UP instead, so a
				## bottom-corner crowd stacks above its own tail rather than
				## drawing over it.
				var up := rect
				for _rise: int in 24:
					if not _collides(up, placed):
						break
					var prev := _clamped_rect(Rect2(
							up.position - Vector2(0.0, size.y + LABEL_STEP_PX), size))
					if prev.position.y >= up.position.y:
						break ## Clamped at the plate's top — draw over the crowd.
					up = prev
				if not _collides(up, placed):
					rect = up
				break
			rect = next
	placed.append(rect.grow(LABEL_STEP_PX))
	draw_string_outline(font, rect.position, text, HORIZONTAL_ALIGNMENT_LEFT,
			-1, font_px, 3.0, OUTLINE_COLOR)
	draw_string(font, rect.position, text, HORIZONTAL_ALIGNMENT_LEFT,
			-1, font_px, ink)


## A candidate label rect pulled inside the plate (the bounds a name may
## occupy): a cluster tighter than the font stacks within the plate instead
## of spilling over its edges onto the world.
func _clamped_rect(rect: Rect2) -> Rect2:
	var bounds := map_rect.grow(-LABEL_GAP_PX)
	var pos := rect.position
	pos.x = clampf(pos.x, bounds.position.x,
			bounds.position.x + maxf(bounds.size.x - rect.size.x, 0.0))
	pos.y = clampf(pos.y, bounds.position.y,
			bounds.position.y + maxf(bounds.size.y - rect.size.y, 0.0))
	return Rect2(pos, rect.size)


func _collides(rect: Rect2, placed: Array[Rect2]) -> bool:
	for other: Rect2 in placed:
		if rect.intersects(other):
			return true
	return false


## The you-are-here arrow: a dark under-stroke triangle, then the ink one —
## tip along the heading, dot under the tail. Canvas x east, y south, so the
## world's flat forward maps straight onto the arrow's direction.
func _draw_marker(px: Vector2, dir: Vector2) -> void:
	var perp := Vector2(-dir.y, dir.x)
	var tip := px + dir * MARKER_TIP_PX
	var base_l := px - dir * MARKER_BASE_PX + perp * MARKER_BASE_PX
	var base_r := px - dir * MARKER_BASE_PX - perp * MARKER_BASE_PX
	var arrow := PackedVector2Array([tip, base_l, base_r])
	var grown := PackedVector2Array([
		px + dir * (MARKER_TIP_PX + 1.5),
		px - dir * (MARKER_BASE_PX + 1.5) + perp * (MARKER_BASE_PX + 1.5),
		px - dir * (MARKER_BASE_PX + 1.5) - perp * (MARKER_BASE_PX + 1.5),
	])
	draw_colored_polygon(grown, OUTLINE_COLOR)
	draw_colored_polygon(arrow, MARKER_INK)
	draw_circle(px, MARKER_RADIUS_PX + 1.0, OUTLINE_COLOR)
	draw_circle(px, MARKER_RADIUS_PX, MARKER_INK)
