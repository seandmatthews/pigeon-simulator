@tool
extends EditorScenePostImport
## T-138 import script for the Quaternius pack (`base_character.glb`): turns
## the imported scene into the ONE shared rigged people source.
##
## NOTE: the `@tool` annotation is LOAD-BEARING — without it the editor never
## instantiates the script at import time (silently, headless included) and
## the pack ships unpruned and unsplit.
##
## The T-124 bake era imported this pack MESH-ONLY (`animation/import=false`)
## and derived static per-part pose bakes through `tools/bake_people_cars.gd`.
## T-138 retires that for humans: the rig goes LIVE, and this script — run by
## the importer itself, so nothing derived ever lands in `assets/` — prepares
## the runtime scene:
##
## 1. CLIP WHITELIST (the ban audit): the Universal Animation Library ships
##    45 clips; only six are kept — `Rig|Idle`, `Rig|Walk`, `Rig|Sprint`,
##    `Rig|Sitting_Idle`, `Rig|Sitting_Enter` (stand→sit, the ARRIVING
##    settle), `Rig|Sitting_Exit` (sit→stand, the RISING blend). Everything
##    outside the whitelist (which includes every T-124-banned clip) is
##    REMOVED here, so it exists nowhere
##    in the packed game — the T-124 "referenced nowhere" audit stays.
## 2. PART SPLIT (the T-113 color laws, now riding skinned meshes): the
##    mannequin's surfaces are partitioned per-vertex by dominant bone into
##    Body / Legs / ArmL, each a SKINNED MeshInstance3D over the same 53-joint
##    Skeleton3D with its own flat StandardMaterial3D (the per-class
##    `material_override` duplication source). ArmR has no skinned variant —
##    both citizens' right arms are the rigid ones below; the elder's far arm
##    rides the skinned ArmL.
## 3. RIGID MOUNT PARTS: HeadRigid / ArmLRigid / ArmRRigid — the head and the
##    script-driven arms (the tourist's panic raise, the elder's T-078 trust
##    arm) are rigid meshes authored in their main bone's BIND frame (scaled
##    to meters), each living under a BoneAttachment3D → 0.01-scale Frame so
##    they follow the live bone exactly. HeadRigid carries the HeadTop mount
##    slot (the tourist's cap, the elder's hair); ArmRRigid carries the HandR
##    slot (the tourist's foam finger).
## 4. METADATA: source pack/file/license (CC0) on the root and every part, the
##    clip whitelist, and the probe-measured envelope/stride constants the
##    sim scenario pins.
##
## Runtime half: `scripts/people_rig.gd` (+ `scenes/people_rig.tscn`), which
## instances THIS scene. Node names below are the contract — keep them in sync
## with people_rig.gd (this tools script deliberately never loads gameplay
## scripts, the T-124 bake precedent).

## The only clips that reach the packed game (recorded from the glb
## inventory, 2026-10-26: 45 shipped; the T-124-banned families stay out).
const CLIP_WHITELIST: Array[String] = [
	"Rig|Idle", "Rig|Walk", "Rig|Sprint",
	"Rig|Sitting_Idle", "Rig|Sitting_Enter", "Rig|Sitting_Exit",
]

const SOURCE_PACK := "quaternius-universal-base-characters"
const SOURCE_FILE := "res://assets/third-party/quaternius/base_character.glb"
const LICENSE := "CC0"

## (T-142) The café crowd's seated bake: the SAME model as the live rig,
## posed once at `Rig|Sitting_Idle` and emitted as hidden static meshes the
## `CafeSpawner` batches (the T-094 perf law keeps live rigs out of the
## café; sitters never move, so a static pose bake is the honest shape).
## The adult factor is the runtime Model scale (`scenes/people_rig.tscn`) —
## the bake must agree with it or the café crowd is mis-sized; the
## `cafe_sitters_on_the_rig` scenario pins the baked envelope against drift.
const ADULT_SCALE := 0.982
const SIT_CLIP := "Rig|Sitting_Idle"

## Bone-name groups (Quaternius Rigify-style DEF- names — the T-124 bake's
## exact partition rules, arms split by the .L/.R suffix).
const HEAD_BONES: Array[String] = ["DEF-head", "DEF-neck"]
const BODY_BONES: Array[String] = ["DEF-hips", "DEF-spine.001", "DEF-spine.002",
		"DEF-spine.003", "DEF-shoulder.L", "DEF-shoulder.R"]
const LEGS_BONES: Array[String] = ["DEF-thigh.L", "DEF-shin.L", "DEF-foot.L", "DEF-toe.L",
		"DEF-thigh.R", "DEF-shin.R", "DEF-foot.R", "DEF-toe.R"]

## Probe-measured envelope/locomotion constants (T-138 probes, 2026-10-26):
## standing Idle figure at import scale 1.0. The runtime Model node scales by
## the adult factor so the head top lands ≈ 1.75 m over feet at 0.
const MEASURED_HEAD_TOP := 1.7698
const MEASURED_FEET_Y := -0.0130
const WALK_STRIDE := 1.3239 ## Foot fore-aft range 0.6619 ×2 — distance per walk cycle.
const WALK_SECONDS := 1.3333 ## Rig|Walk length — natural pace 0.993 m/s.
const SPRINT_STRIDE := 2.1333
const SPRINT_SECONDS := 0.6667 ## Rig|Sprint natural pace 3.2 m/s (the panic clip).

## Per-part flat materials (the T-124 bake's palette; every tintable part
## carries a StandardMaterial3D for the per-class override duplication).
const MAT_SHIRT := Color(0.86, 0.30, 0.28) ## Tourist.SHIRT_PALETTE[0] literal.
const MAT_SKIN := Color(0.87, 0.68, 0.55) ## The shared skin family (T-007).
const MAT_DENIM := Color(0.25, 0.28, 0.33) ## Neutral denim — no team hue (T-121).

## The rigid parts' main bones — the frames their meshes are authored in.
const RIGID_MAIN_BONES := {
	"head": "DEF-head",
	"arm_l": "DEF-upper_arm.L",
	"arm_r": "DEF-upper_arm.R",
}

var _src_skin: Skin ## The mannequin's original Skin, captured before teardown.


func _post_import(scene: Node) -> Object:
	var skel := _find_skeleton(scene)
	var ap := scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var mannequin := _find_skinned(scene)
	if skel == null or ap == null or mannequin == null:
		push_error("people rig import: skeleton/animation/mannequin missing")
		return scene
	_src_skin = mannequin.skin
	var accum := _accum_xform(scene, skel)
	var bind_global := _bind_globals(skel, mannequin)

	var per_part := _partition_and_emit(skel, mannequin, accum, bind_global)
	_bake_seated(scene, skel, ap, per_part, accum, bind_global)
	_prune_clips(ap)
	_stamp_meta(scene)
	mannequin.get_parent().remove_child(mannequin)
	mannequin.free()
	scene.name = "PeopleRig"
	return scene


## --- discovery ---------------------------------------------------------------


func _find_skeleton(scene: Node) -> Skeleton3D:
	for n: Node in scene.find_children("*", "Skeleton3D", true, false):
		return n as Skeleton3D
	return null


func _find_skinned(scene: Node) -> MeshInstance3D:
	for n: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.skin != null and mi.skin.get_bind_count() > 0:
			return mi
	return null


## The scene-root→skeleton transform accumulated by hand — global_transform
## is meaningless during import (the scene is not in a tree yet).
func _accum_xform(root: Node, node: Node) -> Transform3D:
	var chain: Array[Node] = []
	var cur: Node = node
	while cur != null and cur != root:
		chain.push_front(cur)
		cur = cur.get_parent()
	var xf := Transform3D.IDENTITY
	if cur == root:
		xf = (root as Node3D).transform
	for n: Node in chain:
		xf = xf * (n as Node3D).transform
	return xf


## Per-bone bind poses of the mannequin's skin (bind = inverse bind).
func _bind_globals(skel: Skeleton3D, mannequin: MeshInstance3D) -> Dictionary:
	var binds := {}
	var skin := mannequin.skin
	for bind_i in skin.get_bind_count():
		var bone := skin.get_bind_bone(bind_i)
		if bone < 0 and skin.get_bind_name(bind_i) != "":
			bone = skel.find_bone(skin.get_bind_name(bind_i))
		if bone >= 0:
			binds[bone] = skin.get_bind_pose(bind_i)
	return binds


## --- part split ---------------------------------------------------------------


## The T-124 bake's dominant-bone partition, arms split by suffix.
func _part_of(bone_name: String) -> String:
	if bone_name in HEAD_BONES:
		return "head"
	if bone_name in BODY_BONES:
		return "body"
	if bone_name in LEGS_BONES:
		return "legs"
	if bone_name.ends_with(".L"):
		return "arm_l"
	if bone_name.ends_with(".R"):
		return "arm_r"
	return "body"


## Partitions both surfaces per-vertex by dominant bone and emits the game
## nodes. Skinned parts (Body/Legs/ArmL) keep the full bind skin and go under
## the Skeleton3D. Rigid parts (head/arms) are re-authored in their main
## bone's BIND frame (scaled to meters) under BoneAttachment3D mounts.
func _partition_and_emit(skel: Skeleton3D, mannequin: MeshInstance3D,
		accum: Transform3D, bind_global: Dictionary) -> Dictionary:
	var scale := absf(accum.basis.get_scale().x) ## The import's ×100.
	var per_part := {} ## part -> Array (per source surface) of build Dictionaries.
	for s in mannequin.mesh.get_surface_count():
		var arrays := mannequin.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var dom: Array[String] = []
		dom.resize(verts.size())
		for v in verts.size():
			var best_w := -1.0
			var best_b := 0
			for k in 4:
				var w := weights[v * 4 + k]
				if w > best_w:
					best_w = w
					best_b = bones[v * 4 + k]
			dom[v] = _part_of(skel.get_bone_name(best_b))
		## Triangle → part by 2-of-3 majority (the bake's rule).
		for t in range(0, indices.size(), 3):
			var a := indices[t]
			var b := indices[t + 1]
			var c := indices[t + 2]
			var part: String = dom[a]
			if dom[b] == dom[c] and dom[b] != dom[a]:
				part = dom[b]
			if not per_part.has(part):
				per_part[part] = []
			var build: Dictionary = _surface_build(per_part, part, s, arrays)
			var remap: Dictionary = build["remap"]
			var new_indices: PackedInt32Array = build["indices"]
			for idx: int in [a, b, c]:
				if not remap.has(idx):
					remap[idx] = (build["verts"] as PackedVector3Array).size()
					_append_vertex(build, arrays, idx)
			new_indices.append(remap[a])
			new_indices.append(remap[b])
			new_indices.append(remap[c])
			build["indices"] = new_indices

	## Skinned, always-visible parts (T-267: merged to 1 surface + decimated).
	_emit_skinned(skel, per_part, "body", "Body", MAT_SHIRT, scale)
	_emit_skinned(skel, per_part, "legs", "Legs", MAT_DENIM, scale)
	_emit_skinned(skel, per_part, "arm_l", "ArmL", MAT_SKIN, scale)
	## Rigid mount parts: head always shown (the Cap/Hair mount); arms hidden
	## — the tourist shows them, the elder leaves them off (far arm = ArmL).
	_emit_rigid(skel, per_part, accum, bind_global, scale,
			"head", "HeadRigid", "HeadMount", true)
	_emit_rigid(skel, per_part, accum, bind_global, scale,
			"arm_l", "ArmLRigid", "ArmLMount", false)
	_emit_rigid(skel, per_part, accum, bind_global, scale,
			"arm_r", "ArmRRigid", "ArmRMount", false)
	return per_part


func _surface_build(per_part: Dictionary, part: String, surface: int,
		arrays: Array) -> Dictionary:
	var list: Array = per_part[part]
	while list.size() <= surface:
		list.append({
			"verts": PackedVector3Array(), "normals": PackedVector3Array(),
			"uv": PackedVector2Array(),
			"bones": PackedInt32Array(), "weights": PackedFloat32Array(),
			"indices": PackedInt32Array(), "remap": {},
		})
	return list[surface]


## Appends one vertex to a part build (read-modify-write: packed arrays in
## Dictionaries copy on assignment). EVERY part's vertices copy the arrays
## verbatim — the mannequin's bind skin assumes that space, and the skinned
## parts (body/legs/arm_l) ride it directly. The rigid parts' bake into their
## main bone's bind frame happens at EMISSION time (`_emit_rigid`), never
## here: `arm_l` feeds BOTH the skinned ArmL and the rigid ArmLRigid, and a
## bake at partition time corrupted the skinned arm with meter-space
## vertices — it rendered ×100 as ~85 m slabs (T-139).
func _append_vertex(build: Dictionary, arrays: Array, idx: int) -> void:
	var verts: PackedVector3Array = build["verts"]
	verts.append(arrays[Mesh.ARRAY_VERTEX][idx])
	build["verts"] = verts
	var normals: PackedVector3Array = build["normals"]
	normals.append(arrays[Mesh.ARRAY_NORMAL][idx])
	build["normals"] = normals
	var uv_src: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	if uv_src != null:
		var uv: PackedVector2Array = build["uv"]
		uv.append(uv_src[idx])
		build["uv"] = uv
	var bones: PackedInt32Array = build["bones"]
	var weights: PackedFloat32Array = build["weights"]
	for k in 4:
		bones.append(arrays[Mesh.ARRAY_BONES][idx * 4 + k])
		weights.append(arrays[Mesh.ARRAY_WEIGHTS][idx * 4 + k])
	build["bones"] = bones
	build["weights"] = weights


func _build_mesh(build: Dictionary, with_skin: bool) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = build["verts"]
	arrays[Mesh.ARRAY_NORMAL] = build["normals"]
	var uv: PackedVector2Array = build["uv"]
	if uv.size() == (build["verts"] as PackedVector3Array).size():
		arrays[Mesh.ARRAY_TEX_UV] = uv
	if with_skin:
		arrays[Mesh.ARRAY_BONES] = build["bones"]
		arrays[Mesh.ARRAY_WEIGHTS] = build["weights"]
	arrays[Mesh.ARRAY_INDEX] = build["indices"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _flat_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	return mat


## (T-267) Vertex-grid clustering decimation cell sizes (metres): reduces the
## ~14,400-tri Quaternius mannequin to ~2,000–3,000 tris/person while preserving
## exact AABB extremes (sole/thigh seat contact, head-top hair cap mount) and
## bone-seam integrity.
const DECIMATE_BODY_CELL_M := 0.036
const DECIMATE_HEAD_CELL_M := 0.026


## Emits one skinned part: merges body panels + doll joints into ONE surface
## (halving per-human draw calls) and applies bone-aware vertex-grid clustering
## decimation (T-267).
func _emit_skinned(skel: Skeleton3D, per_part: Dictionary, key: String,
		node_name: String, color: Color, scale: float) -> void:
	var list: Array = per_part[key]
	var mesh := _decimate_skinned(list, scale, DECIMATE_BODY_CELL_M, node_name)
	var mat := _flat_mat(color)
	for s in mesh.get_surface_count():
		mesh.surface_set_material(s, mat)
	mesh.set_meta("source_pack", SOURCE_PACK)
	mesh.set_meta("source_file", SOURCE_FILE)
	mesh.set_meta("license", LICENSE)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.skin = _src_skin.duplicate() ## Full 53-bind skin; parts use bone indices.
	mi.skeleton = NodePath("..")
	skel.add_child(mi)
	mi.owner = skel.owner


## Merges all surfaces of a skinned part into one surface and clusters nearby
## vertices sharing the same dominant bone, preserving exact skinning weights
## and AABB extremes.
func _decimate_skinned(list: Array, scale: float, cell_m: float,
		label: String) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	var has_uv := true
	for build: Dictionary in list:
		var base := verts.size()
		var bv: PackedVector3Array = build["verts"]
		var bn: PackedVector3Array = build["normals"]
		var buv: PackedVector2Array = build["uv"]
		if buv.size() != bv.size():
			has_uv = false
		verts.append_array(bv)
		normals.append_array(bn)
		if has_uv:
			uvs.append_array(buv)
		bones.append_array(build["bones"])
		weights.append_array(build["weights"])
		for idx: int in build["indices"]:
			indices.append(base + idx)
	var orig_tris := indices.size() / 3
	var cell := cell_m / maxf(scale, 0.0001)
	var cell_map: Dictionary = {} ## key -> int cluster id
	var clusters: Array[Dictionary] = []
	var v_to_c := PackedInt32Array()
	v_to_c.resize(verts.size())
	for i in verts.size():
		var best_b := bones[i * 4]
		var best_w := weights[i * 4]
		for k in range(1, 4):
			var w := weights[i * 4 + k]
			if w > best_w:
				best_w = w
				best_b = bones[i * 4 + k]
		var v := verts[i]
		var key := "%d:%d:%d:%d" % [best_b,
				floori(v.x / cell), floori(v.y / cell), floori(v.z / cell)]
		var cid: int = cell_map.get(key, -1)
		if cid < 0:
			cid = clusters.size()
			cell_map[key] = cid
			clusters.append({
				"pos": v, "norm": normals[i], "uv": uvs[i] if has_uv else Vector2.ZERO,
				"count": 1, "members": [i],
			})
		else:
			var cl: Dictionary = clusters[cid]
			cl["pos"] = (cl["pos"] as Vector3) + v
			cl["norm"] = (cl["norm"] as Vector3) + normals[i]
			if has_uv:
				cl["uv"] = (cl["uv"] as Vector2) + uvs[i]
			cl["count"] = int(cl["count"]) + 1
			(cl["members"] as Array).append(i)
		v_to_c[i] = cid
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	var out_uv := PackedVector2Array()
	var out_b := PackedInt32Array()
	var out_w := PackedFloat32Array()
	out_v.resize(clusters.size())
	out_n.resize(clusters.size())
	if has_uv:
		out_uv.resize(clusters.size())
	out_b.resize(clusters.size() * 4)
	out_w.resize(clusters.size() * 4)
	for cid in clusters.size():
		var cl: Dictionary = clusters[cid]
		var inv := 1.0 / float(cl["count"])
		var mean_p: Vector3 = (cl["pos"] as Vector3) * inv
		out_v[cid] = mean_p
		var mean_n: Vector3 = (cl["norm"] as Vector3)
		out_n[cid] = mean_n.normalized() if mean_n.length_squared() > 1e-8 else Vector3.UP
		if has_uv:
			out_uv[cid] = (cl["uv"] as Vector2) * inv
		## Inherit normalized bone weights from the member closest to the centroid.
		var rep: int = (cl["members"] as Array)[0]
		var best_d := INF
		for m: int in cl["members"]:
			var d := verts[m].distance_squared_to(mean_p)
			if d < best_d:
				best_d = d
				rep = m
		for k in 4:
			out_b[cid * 4 + k] = bones[rep * 4 + k]
			out_w[cid * 4 + k] = weights[rep * 4 + k]
	var out_idx := PackedInt32Array()
	var seen_tris: Dictionary = {}
	for t in range(0, indices.size(), 3):
		var a := v_to_c[indices[t]]
		var b := v_to_c[indices[t + 1]]
		var c := v_to_c[indices[t + 2]]
		if a == b or b == c or a == c:
			continue
		var tk := Vector3i(a, b, c)
		if seen_tris.has(tk):
			continue
		seen_tris[tk] = true
		out_idx.append(a)
		out_idx.append(b)
		out_idx.append(c)
	print("DECIMATE %s: %d -> %d tris" % [label, orig_tris, out_idx.size() / 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out_v
	arrays[Mesh.ARRAY_NORMAL] = out_n
	if has_uv:
		arrays[Mesh.ARRAY_TEX_UV] = out_uv
	arrays[Mesh.ARRAY_BONES] = out_b
	arrays[Mesh.ARRAY_WEIGHTS] = out_w
	arrays[Mesh.ARRAY_INDEX] = out_idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Decimates a static meter-space mesh by vertex-grid clustering while snapping
## extreme-axis cells back to the original AABB min/max (preserving exact sole,
## thigh, and head-top bounds to 0 mm).
func _decimate_static(verts: PackedVector3Array, normals: PackedVector3Array,
		indices: PackedInt32Array, cell_m: float, label: String) -> ArrayMesh:
	var orig_tris := indices.size() / 3
	if verts.is_empty() or indices.is_empty():
		var empty := ArrayMesh.new()
		return empty
	var orig_lo := verts[0]
	var orig_hi := verts[0]
	for v in verts:
		orig_lo = orig_lo.min(v)
		orig_hi = orig_hi.max(v)
	var cell_map: Dictionary = {}
	var sum_p: Array[Vector3] = []
	var sum_n: Array[Vector3] = []
	var counts: PackedInt32Array = PackedInt32Array()
	var lo_mask: Array[Vector3i] = []
	var hi_mask: Array[Vector3i] = []
	var v_to_c := PackedInt32Array()
	v_to_c.resize(verts.size())
	const EPS := 0.0015
	for i in verts.size():
		var v := verts[i]
		var key := Vector3i(floori(v.x / cell_m), floori(v.y / cell_m), floori(v.z / cell_m))
		var cid: int = cell_map.get(key, -1)
		if cid < 0:
			cid = sum_p.size()
			cell_map[key] = cid
			sum_p.append(v)
			sum_n.append(normals[i])
			counts.append(1)
			lo_mask.append(Vector3i.ZERO)
			hi_mask.append(Vector3i.ZERO)
		else:
			sum_p[cid] += v
			sum_n[cid] += normals[i]
			counts[cid] += 1
		if v.x <= orig_lo.x + EPS: lo_mask[cid].x = 1
		if v.y <= orig_lo.y + EPS: lo_mask[cid].y = 1
		if v.z <= orig_lo.z + EPS: lo_mask[cid].z = 1
		if v.x >= orig_hi.x - EPS: hi_mask[cid].x = 1
		if v.y >= orig_hi.y - EPS: hi_mask[cid].y = 1
		if v.z >= orig_hi.z - EPS: hi_mask[cid].z = 1
		v_to_c[i] = cid
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	out_v.resize(sum_p.size())
	out_n.resize(sum_p.size())
	for cid in sum_p.size():
		var p := sum_p[cid] / float(counts[cid])
		if lo_mask[cid].x == 1 and hi_mask[cid].x == 0: p.x = orig_lo.x
		elif hi_mask[cid].x == 1 and lo_mask[cid].x == 0: p.x = orig_hi.x
		if lo_mask[cid].y == 1 and hi_mask[cid].y == 0: p.y = orig_lo.y
		elif hi_mask[cid].y == 1 and lo_mask[cid].y == 0: p.y = orig_hi.y
		if lo_mask[cid].z == 1 and hi_mask[cid].z == 0: p.z = orig_lo.z
		elif hi_mask[cid].z == 1 and lo_mask[cid].z == 0: p.z = orig_hi.z
		out_v[cid] = p
		var n := sum_n[cid]
		out_n[cid] = n.normalized() if n.length_squared() > 1e-8 else Vector3.UP
	var out_idx := PackedInt32Array()
	var seen_tris: Dictionary = {}
	for t in range(0, indices.size(), 3):
		var a := v_to_c[indices[t]]
		var b := v_to_c[indices[t + 1]]
		var c := v_to_c[indices[t + 2]]
		if a == b or b == c or a == c:
			continue
		var tk := Vector3i(a, b, c)
		if seen_tris.has(tk):
			continue
		seen_tris[tk] = true
		out_idx.append(a)
		out_idx.append(b)
		out_idx.append(c)
	print("DECIMATE %s: %d -> %d tris" % [label, orig_tris, out_idx.size() / 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out_v
	arrays[Mesh.ARRAY_NORMAL] = out_n
	arrays[Mesh.ARRAY_INDEX] = out_idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Emits one rigid mount part: the head/arm meshes are baked at the BIND pose
## in their main bone's frame (meters), hung under
## BoneAttachment3D → Frame (1/×100 scale) so they ride the live bone.
func _emit_rigid(skel: Skeleton3D, per_part: Dictionary, accum: Transform3D,
		bind_global: Dictionary, scale: float, key: String, mesh_name: String,
		mount_name: String, visible: bool) -> void:
	var list: Array = per_part[key]
	## Merge all surfaces into one (verts/normals/indices — flat color, no
	## UVs/skin needed on rigid parts), baking each verbatim partition vertex
	## into the main bone's BIND frame (meters — the frame the mount's
	## 0.01-scale Frame expects): at bind every vertex renders at its
	## authored spot, so the frame transform is exactly the main bone's bind
	## pose (`P_bind(main)` from the skin), scaled to meters. The bake lives
	## HERE, not at partition time: `arm_l` also feeds the skinned ArmL,
	## whose bind skin assumes mannequin space (the T-139 ×100 lesson).
	var main_bone: String = RIGID_MAIN_BONES[key]
	var main_bp: Transform3D = bind_global[skel.find_bone(main_bone)]
	var n_xf: Basis = main_bp.basis.inverse().transposed()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for build: Dictionary in list:
		var base := verts.size()
		var bverts: PackedVector3Array = build["verts"]
		for i in bverts.size():
			verts.append(main_bp * bverts[i] * scale)
		var bnormals: PackedVector3Array = build["normals"]
		for j in bnormals.size():
			normals.append((n_xf * bnormals[j]).normalized())
		for idx: int in build["indices"]:
			indices.append(base + idx)
	var cell_m := DECIMATE_HEAD_CELL_M if key == "head" else DECIMATE_BODY_CELL_M
	var mesh := _decimate_static(verts, normals, indices, cell_m, mesh_name)
	var mat := _flat_mat(MAT_SKIN)
	mesh.surface_set_material(0, mat)
	mesh.set_meta("source_pack", SOURCE_PACK)
	mesh.set_meta("source_file", SOURCE_FILE)
	mesh.set_meta("license", LICENSE)

	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = mesh
	mi.visible = visible
	var attach := BoneAttachment3D.new()
	attach.name = mount_name
	attach.bone_name = main_bone
	skel.add_child(attach)
	attach.owner = skel.owner
	var frame := Node3D.new()
	frame.name = "Frame"
	frame.scale = Vector3.ONE / scale ## Meters frame under the ×100 skeleton.
	attach.add_child(frame)
	frame.owner = skel.owner
	frame.add_child(mi)
	mi.owner = skel.owner

	if key == "arm_r":
		var hand_idx := skel.find_bone("DEF-hand.R")
		var hand_local: Vector3 = (bind_global[skel.find_bone(main_bone)]
				* bind_global[hand_idx].inverse()).origin * scale
		var slot := Node3D.new()
		slot.name = "HandR"
		slot.position = hand_local
		mesh.set_meta("hand_local", hand_local)
		## Under the MESH node (not the Frame): the slot must ride the
		## script-driven raise with the arm.
		mi.add_child(slot)
		slot.owner = skel.owner
	if key == "head":
		var top := AABB(verts[0], Vector3.ZERO)
		for v: Vector3 in verts:
			top = top.expand(v)
		var top_center := Vector3(0.0, top.end.y, 0.0)
		var slot := Node3D.new()
		slot.name = "HeadTop"
		slot.position = top_center
		mesh.set_meta("head_top_local", top_center)
		mi.add_child(slot)
		slot.owner = skel.owner


## --- clips + metadata ---------------------------------------------------------


## The ban audit, enforced where it counts: everything outside the whitelist
## is removed from the library BEFORE the scene is saved — the banned clips
## exist nowhere in the packed game.
## --- the café crowd's seated bake (T-142) ------------------------------------


## Computes the posed bone globals (skeleton space) for one sampled moment
## of `clip_name` — BY HAND, out of local track values. The import context
## has no tree: `AnimationPlayer.advance()` never processes and Skeleton3D's
## pose caches never flush (measured 2026-11-02 — posed writes left
## `get_bone_global_pose` at rest), so the chain is computed directly: local
## poses default to the bone rest, the clip's absolute tracks overwrite
## them, and globals chain parent→child. The retired T-124 bake avoided all
## this by running in a live SceneTree; the import cannot.
func _posed_globals(skel: Skeleton3D, ap: AnimationPlayer, clip_name: String,
		time: float) -> Array[Transform3D]:
	var count := skel.get_bone_count()
	var local_pos: Array[Vector3] = []
	var local_rot: Array[Quaternion] = []
	var local_scl: Array[Vector3] = []
	local_pos.resize(count)
	local_rot.resize(count)
	local_scl.resize(count)
	for b in count:
		var rest := skel.get_bone_rest(b)
		local_pos[b] = rest.origin
		local_rot[b] = rest.basis.get_rotation_quaternion()
		local_scl[b] = rest.basis.get_scale()
	var a := ap.get_animation(clip_name)
	var applied := 0
	for t in a.get_track_count():
		var path := a.track_get_path(t)
		if path.get_subname_count() < 1:
			continue
		var bone := skel.find_bone(path.get_subname(path.get_subname_count() - 1))
		if bone < 0:
			continue
		applied += 1
		match a.track_get_type(t):
			Animation.TYPE_POSITION_3D:
				local_pos[bone] = a.position_track_interpolate(t, time)
			Animation.TYPE_ROTATION_3D:
				local_rot[bone] = a.rotation_track_interpolate(t, time)
			Animation.TYPE_SCALE_3D:
				local_scl[bone] = a.scale_track_interpolate(t, time)
	print("BAKE pose %s: %d/%d tracks applied" % [clip_name, applied,
			a.get_track_count()])
	var globals: Array[Transform3D] = []
	globals.resize(count)
	var chains: Array[Transform3D] = []
	chains.resize(count)
	var done: Array[bool] = []
	done.resize(count)
	for b in count:
		_globals_for(skel, b, local_pos, local_rot, local_scl, chains, done)
	return chains


## Memoized parent→child pose chaining (bone indices do not promise
## parent-before-child order).
func _globals_for(skel: Skeleton3D, b: int, local_pos: Array[Vector3],
		local_rot: Array[Quaternion], local_scl: Array[Vector3],
		chains: Array[Transform3D], done: Array[bool]) -> Transform3D:
	if b < 0:
		return Transform3D.IDENTITY
	if done[b]:
		return chains[b]
	var local := Transform3D(Basis(local_rot[b]) * Basis.from_scale(local_scl[b]),
			local_pos[b])
	var out := _globals_for(skel, skel.get_bone_parent(b), local_pos, local_rot,
			local_scl, chains, done) * local
	chains[b] = out
	done[b] = true
	return out


## Skins the shirt parts (body + both arms), the legs and the head through
## the `Rig|Sitting_Idle` pose into THREE static meshes, emitted as HIDDEN
## children (`SitBake/SitBody|SitLegs|SitHead`) of the imported scene in the
## rig-root space at the adult scale — the CafeSpawner harvests them for its
## MultiMesh batch (the T-094 law: batched scenery, no live rigs; sitters
## never move, so the pose is baked once here and never at runtime). The
## vertex math is the standard skinning chain through the POSED globals —
## `posed(b) × bind⁻¹(b)` per weight — then out through the root-chain
## transform (`accum`, the ×100 import scale) and the adult factor. The
## names deliberately avoid the live parts' (a `Body` sibling would poison
## the rig's `_find_part("Body")` lookups).
func _bake_seated(scene: Node, skel: Skeleton3D, ap: AnimationPlayer,
		per_part: Dictionary, accum: Transform3D, bind_global: Dictionary) -> void:
	if not ap.has_animation(SIT_CLIP):
		push_error("people rig import: sit clip missing — the café bake is skipped")
		return
	var posed_bones := _posed_globals(skel, ap, SIT_CLIP, 1.0 / 30.0)
	var posed := {}
	for b in posed_bones.size():
		posed[b] = posed_bones[b]
	var shirt := StandardMaterial3D.new()
	shirt.vertex_color_use_as_albedo = true ## The MultiMesh per-instance tint channel (the box crowd's mechanism).
	shirt.roughness = 0.9
	var bake_root := Node3D.new()
	bake_root.name = "SitBake"
	bake_root.visible = false ## Scenery for the spawner's MultiMeshes — never rendered by the live rigs.
	scene.add_child(bake_root)
	bake_root.owner = scene
	_emit_bake_node(bake_root, "SitBody",
			_bake_mesh([per_part["body"], per_part["arm_l"], per_part["arm_r"]],
					posed, bind_global, accum, DECIMATE_BODY_CELL_M, "SitBody"), shirt)
	_emit_bake_node(bake_root, "SitLegs",
			_bake_mesh([per_part["legs"]], posed, bind_global, accum,
					DECIMATE_BODY_CELL_M, "SitLegs"),
			_flat_mat(MAT_DENIM))
	_emit_bake_node(bake_root, "SitHead",
			_bake_mesh([per_part["head"]], posed, bind_global, accum,
					DECIMATE_HEAD_CELL_M, "SitHead"),
			_flat_mat(MAT_SKIN))


## Skins one set of partition builds through the posed skeleton into one
## static ArrayMesh (all surfaces merged, mannequin units → root metres ×
## the adult factor, then decimated per T-267).
func _bake_mesh(part_lists: Array, posed: Dictionary, bind_global: Dictionary,
		accum: Transform3D, cell_m: float, label: String) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var accum_rot := accum.basis.get_rotation_quaternion()
	for list: Array in part_lists:
		for build: Dictionary in list:
			var base := verts.size()
			var bverts: PackedVector3Array = build["verts"]
			var bnormals: PackedVector3Array = build["normals"]
			var bbones: PackedInt32Array = build["bones"]
			var bweights: PackedFloat32Array = build["weights"]
			for i in bverts.size():
				var v := Vector3.ZERO
				var n := Vector3.ZERO
				for k in 4:
					var w: float = bweights[i * 4 + k]
					if w > 0.0:
						var b: int = bbones[i * 4 + k]
						var m: Transform3D = posed[b] * bind_global[b]
						v += (m * bverts[i]) * w
						n += (m.basis * bnormals[i]) * w
				verts.append((accum * v) * ADULT_SCALE)
				normals.append((accum_rot * n).normalized())
			for idx: int in build["indices"]:
				indices.append(base + idx)
	return _decimate_static(verts, normals, indices, cell_m, label)


## One hidden MeshInstance3D under SitBake carrying the baked mesh, its
## material and the stamped metadata the café scenario reads.
func _emit_bake_node(bake_root: Node3D, node_name: String, mesh: ArrayMesh,
		mat: StandardMaterial3D) -> void:
	for s in mesh.get_surface_count():
		mesh.surface_set_material(s, mat)
	mesh.set_meta("source_pack", SOURCE_PACK)
	mesh.set_meta("source_file", SOURCE_FILE)
	mesh.set_meta("license", LICENSE)
	mesh.set_meta("pose_clip", SIT_CLIP)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	bake_root.add_child(mi)
	mi.owner = bake_root.owner


func _prune_clips(ap: AnimationPlayer) -> void:
	for lib_name in ap.get_animation_library_list():
		var lib := ap.get_animation_library(lib_name)
		for clip_name in lib.get_animation_list():
			if not (clip_name in CLIP_WHITELIST):
				lib.remove_animation(clip_name)


func _stamp_meta(scene: Node) -> void:
	scene.set_meta("source_pack", SOURCE_PACK)
	scene.set_meta("source_file", SOURCE_FILE)
	scene.set_meta("license", LICENSE)
	scene.set_meta("clip_whitelist", CLIP_WHITELIST)
	scene.set_meta("measured_head_top", MEASURED_HEAD_TOP)
	scene.set_meta("measured_feet_y", MEASURED_FEET_Y)
	scene.set_meta("walk_stride", WALK_STRIDE)
	scene.set_meta("walk_seconds", WALK_SECONDS)
	scene.set_meta("sprint_stride", SPRINT_STRIDE)
	scene.set_meta("sprint_seconds", SPRINT_SECONDS)
