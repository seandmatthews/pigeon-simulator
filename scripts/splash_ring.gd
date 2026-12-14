class_name SplashRing
extends MeshInstance3D
## The one-off water ripple (T-234): a flat ring that expands and fades over
## `ring_life` seconds, then frees itself — the visual half of the
## splash-and-bounce, riding beside the wet slap. The player spawns it
## top-level at the water top (nothing parents it to the moving bird). The
## torus and its material are built here in `_ready` — one per ring, so
## overlapping rings fade independently — and a plain tween drives the read,
## so the ring is byte-identical in headless runs, where particle clocks have
## no GPU to fire them. No collider, no physics, no group — a transient the
## world forgets.

@export var ring_life: float = 0.9 ## Seconds from spawn to freed.
@export var ring_grow: float = 2.6 ## Final scale factor of the expanding ring.
@export var ring_fade: float = 0.85 ## Alpha the ring starts at (fades to 0 across the life).
@export var ring_flat: float = 0.22 ## The torus tube's flattening (y scale) — a ripple, not a donut.


func _ready() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.3
	torus.outer_radius = 0.38
	torus.rings = 24
	torus.radial_segments = 12
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.85, 0.93, 1.0, ring_fade)
	mat.roughness = 0.35
	mat.emission_enabled = true
	mat.emission = Color(0.45, 0.6, 0.75)
	mat.emission_energy_multiplier = 0.3
	torus.material = mat
	mesh = torus
	scale = Vector3(0.35, ring_flat, 0.35)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale",
			Vector3(ring_grow, ring_flat, ring_grow), ring_life) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, ring_life)
	tween.chain().tween_callback(queue_free)
