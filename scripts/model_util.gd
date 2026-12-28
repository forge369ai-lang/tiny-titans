## Small helpers for the glTF models ChatGPT makes (Y up, +Z forward, metres).
class_name ModelUtil

static var _cache := {}

static func load_scene(path: String) -> PackedScene:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]

static func instance(path: String) -> Node3D:
	return load_scene(path).instantiate()

static func find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := find_anim(c)
		if a:
			return a
	return null

## Bounding box of every mesh under `root`, in root's own space (works before the node is in the tree).
static func aabb_of(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack := [[root, Transform3D.IDENTITY]]
	while stack.size() > 0:
		var it = stack.pop_back()
		var n: Node = it[0]
		var t: Transform3D = it[1]
		if n is MeshInstance3D and n.mesh:
			var xf := t
			# skinned meshes are drawn through their bones, which can scale them (Loki's are 0.31x)
			var mi := n as MeshInstance3D
			if mi.skin and mi.skin.get_bind_count() > 0 and mi.get_parent() is Skeleton3D:
				var sk := mi.get_parent() as Skeleton3D
				var bi := mi.skin.get_bind_bone(0)
				if bi < 0:
					bi = sk.find_bone(mi.skin.get_bind_name(0))
				if bi >= 0:
					xf = t * mi.transform.affine_inverse() * sk.get_bone_global_rest(bi) * mi.skin.get_bind_pose(0)
			var b: AABB = xf * n.mesh.get_aabb()
			if first:
				out = b
				first = false
			else:
				out = out.merge(b)
		for c in n.get_children():
			if c is Node3D:
				stack.append([c, t * (c as Node3D).transform])
			else:
				stack.append([c, t])
	return out

## Every mesh part with its transform relative to root, for MultiMesh scattering.
static func mesh_parts(root: Node3D) -> Array:
	var parts := []
	var stack := [[root, Transform3D.IDENTITY]]
	while stack.size() > 0:
		var it = stack.pop_back()
		var n: Node = it[0]
		var t: Transform3D = it[1]
		if n is MeshInstance3D and n.mesh:
			var mi := n as MeshInstance3D
			# carry any per-node material overrides onto a copy of the mesh
			var m: Mesh = mi.mesh
			var has_override := false
			for s in m.get_surface_count():
				if mi.get_surface_override_material(s):
					has_override = true
			if has_override:
				m = m.duplicate()
				for s in m.get_surface_count():
					var mat := mi.get_surface_override_material(s)
					if mat:
						m.surface_set_material(s, mat)
			parts.append([m, t])
		for c in n.get_children():
			if c is Node3D:
				stack.append([c, t * (c as Node3D).transform])
	return parts

static func loop_anims(ap: AnimationPlayer, names: Array) -> void:
	if not ap:
		return
	for nm in names:
		if ap.has_animation(nm):
			ap.get_animation(nm).loop_mode = Animation.LOOP_LINEAR

static var _shared_mats := {}

## Whole model squashed into one mesh with one material, for nature packs that share a single palette texture.
## One surface means one draw call per batch instead of one per material.
static func merged_mesh(root: Node3D) -> Mesh:
	var parts := mesh_parts(root)
	var st := SurfaceTool.new()
	var mat: Material = null
	for p in parts:
		var m: Mesh = p[0]
		for si in m.get_surface_count():
			if mat == null:
				mat = m.surface_get_material(si)
			st.append_from(m, si, p[1])
	var out := st.commit()
	if mat is BaseMaterial3D:
		var key: Variant = mat.albedo_texture
		if not _shared_mats.has(key):
			var sm: BaseMaterial3D = mat.duplicate()
			sm.cull_mode = BaseMaterial3D.CULL_BACK if false else sm.cull_mode
			_shared_mats[key] = sm
		mat = _shared_mats[key]
	if out.get_surface_count() > 0:
		out.surface_set_material(0, mat)
	return out
