class_name MeshKit
extends RefCounted
## (T-298) Bakes primitive meshes into one ArrayMesh surface with per-vertex
## colour. The ambient rigs used to draw every body part as its own
## `MeshInstance3D` with its own mesh and its own material — 22 draw calls for
## two swans, 48 for eight butterflies, 30 materials between them. A part
## baked here draws in one call, and every instance of that part shares the
## one mesh and the one material.

## One surface from `parts`, each `{mesh: Mesh, xf: Transform3D, color: Color}`:
## the primitive's first surface, placed by its transform and painted with its
## colour. A part authored in sRGB (the rigs' hex constants) arrives as a
## material's `albedo_color` would and is stored LINEAR, which is what vertex
## colours are read as; `roughness` is the one material's (it cannot vary per
## vertex). Normals turn with the inverse-transpose of the part's basis — how
## a scaled body shades its own normals.
static func bake(parts: Array, roughness: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: int = 0
	for part: Dictionary in parts:
		var arrays: Array = (part["mesh"] as Mesh).surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var xf: Transform3D = part["xf"]
		var normal_basis: Basis = xf.basis.inverse().transposed()
		var color: Color = (part["color"] as Color).srgb_to_linear()
		for i: int in verts.size():
			tool.set_normal((normal_basis * normals[i]).normalized())
			tool.set_color(color)
			tool.add_vertex(xf * verts[i])
		if indices.is_empty():
			for i: int in verts.size():
				tool.add_index(base + i)
		else:
			for k: int in indices.size():
				tool.add_index(base + indices[k])
		base += verts.size()
	tool.set_material(material(roughness))
	return tool.commit()


## The lit material every baked surface draws with: the baked colour IS the
## albedo. One per roughness, shared by everything baked with it.
static func material(roughness: float) -> StandardMaterial3D:
	if _materials.has(roughness):
		return _materials[roughness]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = roughness
	_materials[roughness] = mat
	return mat


static var _materials: Dictionary = {}
